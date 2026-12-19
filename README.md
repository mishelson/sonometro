# Sonometro: tu voz, en equilibrio

Indicador visual local para Windows: cuando superas tu volumen habitual,
aparece un contorno verde fino en los bordes de la pantalla; si sigues
subiendo, pasa a amarillo, naranja y rojo con un resplandor difuminado que
crece hacia dentro,
como un efecto de dano en un videojuego. Si gritas de golpe, el rojo
aparece al instante como alarma.
Con silencio o voz normal, los bordes permanecen ocultos.

## Instalar y ejecutar

Requiere Python 3.10 o posterior y Windows de 64 bits recomendado.
Validado con Python 3.13; PyAudio necesita una rueda compatible con tu
version de Python o una instalacion de PortAudio para compilar.

En PowerShell, desde esta carpeta:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r .\requirements.txt
.\.venv\Scripts\python.exe .\sonometro.py
```

No necesitas activar el entorno. Si Windows bloquea el microfono, habilita
el acceso para aplicaciones de escritorio en Configuracion > Privacidad
y seguridad > Microfono.

## Crear un ejecutable o instalador de Windows

Con el entorno virtual instalado, ejecuta desde PowerShell:

```powershell
# Solo ejecutable portable (dist\Sonometro.exe)
.\build.ps1

# Ejecutable portable + instalador (requiere Inno Setup 6)
.\build.ps1 -Installer

# Artefactos de release versionados (portable + instalador)
.\build.ps1 -Release
```

El instalador se genera con [installer/sonometro.iss](installer/sonometro.iss)
en `dist\Sonometro-Setup-<version>.exe`, instala por usuario en
`%LOCALAPPDATA%\Programs\Sonometro` (**sin permisos de administrador**),
incluye desinstalador, opcion de acceso directo en el escritorio y opcion de
inicio automatico con Windows. Si no tienes Inno Setup 6:

```powershell
winget install JRSoftware.InnoSetup
```

El ejecutable portable (con icono generado en `build\sonometro.ico` y
metadatos de version) se crea en `dist\Sonometro.exe`. Los ajustes y la
calibracion se guardan en `%APPDATA%\Sonometro\sonometro_config.json`; la
aplicacion evita abrir mas de una instancia simultanea en Windows.

## Publicar versiones (GitHub Releases)

La version unica vive en `VERSION` dentro de `sonometro_core.py`. Para
publicar una nueva version:

1. Actualiza `VERSION` en `sonometro_core.py` y haz commit en `main`.
2. Crea y sube un tag con el mismo numero:

```powershell
git tag v1.0.0
git push origin v1.0.0
```

El workflow `.github/workflows/release.yml` en GitHub Actions ejecuta las
pruebas, compila `Sonometro-Setup-<version>.exe` y
`Sonometro-portable-<version>.exe`, genera `SHA256SUMS.txt` y publica el
Release automaticamente.

## Usar

1. Selecciona el microfono. El nombre incluye su API e indice para distinguir
   entradas repetidas. Preferimos la entrada de WASAPI si esta disponible y
   admitimos captura estereo si el dispositivo no ofrece mono.
2. Pulsa **Iniciar**. Sin calibracion veras dBFS, pero no se activaran alertas.
3. Pulsa **Calibrar mi voz**: silencio durante 3 segundos, preparacion de
   2 segundos y habla normal durante 6 segundos. Mantente a tu distancia
   habitual. Si hay saturacion o mucho ruido, se solicitara repetir.
4. Ajusta la tolerancia: menos tolerancia avisa antes. Con tolerancia 0,
   el borde aparece en verde a +3 dB respecto a tu voz normal y avanza de
   forma continua por amarillo y naranja hasta el rojo a +12 dB; la
   tolerancia desplaza todo el rango. El rojo gradual siempre llega antes
   del umbral de grito, para que veas toda la escala. Hay suavizado,
   histeresis y persistencia para evitar destellos por picos aislados.
5. Ajusta el umbral de **Grito** (por defecto +15 dB sobre tu voz normal).
   Si lo superas aunque sea un instante (unas 0.12 s sostenidas), el rojo
   aparece de inmediato a plena intensidad y se mantiene 1.5 s, sin
   importar la tolerancia. Un golpe o click aislado no basta para activarlo.
6. Ajusta intensidad y profundidad. **Vista previa** muestra el efecto
   durante 5 segundos sin necesitar captura ni calibracion, incluso con
   las alertas desactivadas. No bloquea clics ni toma el foco.
7. **Pausar** libera el microfono. Con **Pausar...** puedes elegir una pausa
   temporal de **15 min**, **30 min** o **1 hora** con cuenta regresiva y
   reanudacion automatica; tambien puedes pulsar **Reanudar** en cualquier
   momento.
8. Marca **Iniciar automaticamente con Windows (en la bandeja)** para que se
   registre en `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` con
   `--autostart` (sin permisos de administrador). Al iniciar sesion con una
   calibracion guardada, arranca oculto en la bandeja y empieza a monitorear.
9. La **X** de la ventana la oculta en la bandeja del sistema (junto al
   reloj) y el monitoreo continua. El icono cambia de color segun tu nivel
   y muestra barras de pausa cuando esta detenido. Doble clic lo vuelve a
   mostrar; con clic derecho tienes **Mostrar ventana**, **Pausar** (libera
   el microfono) / **Reanudar**, **Pausar temporalmente** y **Salir**, que
   cierra la aplicacion por completo.

El medidor usa verde para el nivel normal, y texto ademas del color.
La linea blanca marca la referencia personal, la discontinua verde el inicio
de la alerta gradual y la discontinua roja el umbral de grito. La escala del
medidor es de -80 a 0 dBFS; las lecturas mas bajas siguen apareciendo en el texto.

Los ajustes se guardan en `sonometro_config.json` junto al programa.
La seleccion anterior de `microphone_config.txt` se interpreta como
indice real de dispositivo, no posicion en la lista; no se elimina.
Si una identidad guardada es ambigua o desaparece, vuelve a seleccionar
y calibrar. Cambiar de microfono invalida la calibracion y referencia SPL.
Un archivo de configuracion invalido se notifica; al guardar se reemplaza
por los ajustes nuevos validados.

## Decibelios: que significa cada cifra

- **dBFS:** nivel digital RMS respecto al maximo que admite el microfono.
  0 dBFS es el limite; numeros negativos son normales. El silencio se
  representa con un piso de -100 dBFS, sin errores numericos.
- **Voz normal:** referencia aprendida de tu voz y del ruido de fondo.
  No existe un valor universal de dBFS equivalente a hablar normal.
- **dB SPL estimados:** solo se muestran tras pulsar **Referencia dB SPL**
  e introducir una lectura real de un sonometro externo junto al microfono
  mientras hablas estable. El programa toma una lectura digital reciente
  al confirmar y calcula un desfase. No introduzcas una cifra generica.
  Escribe `borrar` en ese dialogo para quitar la referencia.

La aproximacion con un solo punto no sustituye un sonometro calibrado:
ponderacion del instrumento, respuesta del microfono, ganancia automatica,
cancelacion de ruido, frecuencia y distancia pueden alterar el resultado.
Recalibra al cambiar ganancia, posicion o procesamiento de audio; la app
no puede detectar automaticamente todos esos cambios. No es una herramienta
certificada de salud, seguridad o diagnostico.

El programa mide **todo el sonido captado**, no reconoce exclusivamente
tu voz. Musica, otras personas y ruido pueden activar los bordes.

## Privacidad y limites

El audio se procesa en memoria, localmente. No se guarda, transcribe ni
envia. Solo se conservan ajustes y referencias numericas. El microfono
permanece abierto exclusivamente al iniciar el monitoreo.

El efecto se dibuja en el monitor principal con una unica ventana nativa
transparente por pixel. En verde es solo un contorno fino; desde amarillo
se convierte en un degradado suave que crece hacia dentro con el mismo
ancho en lados y esquinas, y en rojo late suavemente. No toma el foco y deja
pasar clics. No admite varios monitores ni garantiza
superposicion sobre juegos en pantalla completa exclusiva o escritorios
protegidos de Windows. Puedes desactivar los bordes y conservar el medidor.

Errores de captura, permisos o desconexion se muestran en la ventana y
en la consola. Si un controlador bloquea la parada, se impide iniciar otra
captura y se avisa en lugar de cerrar el flujo desde un hilo incorrecto.

## Verificar

```powershell
.\.venv\Scripts\python.exe -m unittest -v
```

Las pruebas usan audio sintetico y dobles de captura: no abren tu microfono.
Cubren RMS, silencio, extremos int16, incremento de +6.02 dB al duplicar
amplitud, calibracion, limites, histeresis, deteccion de grito, ajustes y
liberacion de recursos.
En Windows tambien abren una interfaz de prueba con dispositivos simulados
y comprueban geometria, degradado sin escalones, ocultamiento, estabilidad
del foco y paso de clics
de los bordes. Estas pruebas muestran el efecto brevemente en tu pantalla.

Para comprobar tu equipo: usa Vista previa mientras haces clic en otra
aplicacion; calibra y alterna voz normal/elevada; detiene e inicia de nuevo;
desconecta el microfono durante captura; comprueba el efecto despues de
cambiar resolucion o escala. Una cifra SPL solo se valida con instrumento.
