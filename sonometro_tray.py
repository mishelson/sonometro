import functools
import threading
from queue import Empty, Queue

import pystray
from PIL import Image, ImageDraw


PAUSED_COLOR = "#7d8794"
PAUSE_DURATIONS = (
    ("15 minutos", 900),
    ("30 minutos", 1800),
    ("1 hora", 3600),
)


@functools.lru_cache(maxsize=16)
def icon_image(color: str, paused: bool, size: int = 64) -> Image.Image:
    s = size / 64.0
    def px(value: float) -> int:
        return round(value * s)
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    pad = max(1, px(2))
    draw.rounded_rectangle(
        (pad, pad, size - 1 - pad, size - 1 - pad),
        radius=max(1, px(14)),
        fill="#131c28",
        outline=color,
        width=max(1, px(8)),
    )
    if paused:
        draw.rectangle((px(22), px(20), px(28), px(44)), fill=color)
        draw.rectangle((px(36), px(20), px(42), px(44)), fill=color)
    else:
        draw.ellipse((px(24), px(24), px(40), px(40)), fill=color)
    return image


class Tray:
    """Notification-area icon. Menu clicks arrive on pystray's thread and are queued for Tk."""

    def __init__(self) -> None:
        self.commands: Queue[str] = Queue()
        self.paused = True
        self.can_toggle = False
        self.can_pause_timed = False
        self.appearance: tuple[str, bool] | None = None
        self.title = "Sonometro"
        def make_pause_action(seconds: int):
            def action(icon, item) -> None:
                self.commands.put(f"pause:{seconds}")
            return action

        pause_submenu = pystray.Menu(
            *(
                pystray.MenuItem(label, make_pause_action(seconds))
                for label, seconds in PAUSE_DURATIONS
            )
        )
        menu = pystray.Menu(
            pystray.MenuItem("Mostrar ventana", lambda icon, item: self.commands.put("show"), default=True),
            pystray.MenuItem(lambda item: "Reanudar" if self.paused else "Pausar (libera el microfono)",
                             lambda icon, item: self.commands.put("toggle"),
                             enabled=lambda item: self.can_toggle),
            pystray.MenuItem("Pausar temporalmente", pause_submenu,
                             enabled=lambda item: self.can_pause_timed),
            pystray.Menu.SEPARATOR,
            pystray.MenuItem("Salir", lambda icon, item: self.commands.put("quit")),
        )
        self.icon: pystray.Icon | None = None
        ready = threading.Event()
        failure: list[BaseException] = []

        # The Win32 backend binds the icon window to the thread that creates it, so build and run it there.
        def run() -> None:
            try:
                self.icon = pystray.Icon("sonometro", icon_image(PAUSED_COLOR, True), self.title, menu)
                self.icon.run(setup=lambda icon: (setattr(icon, "visible", True), ready.set()))
            except BaseException as exc:
                failure.append(exc)
            finally:
                ready.set()

        self.thread = threading.Thread(target=run, name="sonometro-tray", daemon=True)
        self.thread.start()
        if not ready.wait(5):
            raise RuntimeError("El icono de la bandeja no respondio.")
        if failure:
            raise failure[0]

    def next_command(self) -> str | None:
        try:
            return self.commands.get_nowait()
        except Empty:
            return None

    def update(
        self,
        color: str,
        paused: bool,
        can_toggle: bool,
        title: str,
        can_pause_timed: bool | None = None,
    ) -> None:
        if self.icon is None:
            return
        if can_pause_timed is None:
            can_pause_timed = can_toggle
        menu_changed = (
            paused != self.paused
            or can_toggle != self.can_toggle
            or can_pause_timed != self.can_pause_timed
        )
        self.paused = paused
        self.can_toggle = can_toggle
        self.can_pause_timed = can_pause_timed
        if (color, paused) != self.appearance:
            self.appearance = (color, paused)
            self.icon.icon = icon_image(color, paused)
        if title != self.title:
            self.title = title
            self.icon.title = title[:127]
        if menu_changed:
            self.icon.update_menu()

    def notify(self, message: str) -> None:
        if self.icon is None:
            return
        try:
            self.icon.notify(message, "Sonometro")
        except (NotImplementedError, OSError):
            pass

    def stop(self) -> None:
        if self.icon is None:
            return
        self.icon.stop()
        self.thread.join(2)
