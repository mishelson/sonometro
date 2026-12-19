import logging
import sys
from pathlib import Path

LOG = logging.getLogger("sonometro")

RUN_KEY = r"Software\Microsoft\Windows\CurrentVersion\Run"
VALUE_NAME = "Sonometro"


def autostart_command(
    frozen: bool | None = None,
    executable: str | None = None,
    script: Path | None = None,
) -> str:
    """Return the Windows Run command that launches Sonometro in tray autostart mode."""
    is_frozen = getattr(sys, "frozen", False) if frozen is None else frozen
    exe_path = Path(sys.executable if executable is None else executable).resolve()
    if is_frozen:
        return f'"{exe_path}" --autostart'
    pythonw = exe_path.with_name("pythonw.exe")
    runner = pythonw if pythonw.exists() else exe_path
    script_path = (
        Path(__file__).resolve().with_name("sonometro.py")
        if script is None
        else Path(script).resolve()
    )
    return f'"{runner}" "{script_path}" --autostart'


def get_autostart_command() -> str | None:
    if sys.platform != "win32":
        return None
    import winreg

    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN_KEY, 0, winreg.KEY_READ) as key:
            value, _ = winreg.QueryValueEx(key, VALUE_NAME)
            return str(value) if value else None
    except FileNotFoundError:
        return None


def is_autostart_enabled() -> bool:
    return bool(get_autostart_command())


def set_autostart(enabled: bool, command: str | None = None) -> None:
    if sys.platform != "win32":
        raise RuntimeError("El inicio automatico requiere Windows.")
    import winreg

    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN_KEY, 0, winreg.KEY_SET_VALUE) as key:
        if enabled:
            winreg.SetValueEx(key, VALUE_NAME, 0, winreg.REG_SZ, command or autostart_command())
        else:
            try:
                winreg.DeleteValue(key, VALUE_NAME)
            except FileNotFoundError:
                pass


def sync_autostart() -> bool:
    """Ensure an existing autostart entry still points to the current executable path."""
    current = get_autostart_command()
    if not current:
        return False
    expected = autostart_command()
    if current != expected:
        try:
            set_autostart(True, expected)
        except OSError as exc:
            LOG.warning("No se pudo actualizar la ruta de inicio automatico: %s", exc)
    return True
