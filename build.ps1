$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$python = Join-Path $projectRoot ".venv\Scripts\python.exe"

if (-not (Test-Path $python)) {
    throw "No existe .venv. Sigue primero los pasos de instalacion del README.md."
}

Push-Location $projectRoot
try {
    & $python -m pip install -r .\requirements-build.txt
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudieron instalar las dependencias de compilacion."
    }

    $buildDir = Join-Path $projectRoot "build"
    $iconPath = Join-Path $buildDir "sonometro.ico"
    New-Item -ItemType Directory -Force -Path $buildDir | Out-Null

    & $python -c "from sonometro_core import COLORS; from sonometro_tray import icon_image; icon_image(COLORS[0], False, size=256).save(r'$iconPath', sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (256, 256)])"
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo generar el icono del ejecutable."
    }

    & $python -m PyInstaller --noconfirm --clean --onefile --windowed --name Sonometro --icon $iconPath .\sonometro.py
    if ($LASTEXITCODE -ne 0) {
        throw "PyInstaller no pudo generar el ejecutable."
    }
}
finally {
    Pop-Location
}
