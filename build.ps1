param(
    [switch]$Installer,
    [switch]$Release
)

$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$python = Join-Path $projectRoot ".venv\Scripts\python.exe"

if (-not (Test-Path $python)) {
    throw "No existe .venv. Sigue primero los pasos de instalacion del README.md."
}

function Find-InnoSetupCompiler {
    $cmd = Get-Command iscc -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }
    $candidates = @(
        "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
        "C:\Program Files\Inno Setup 6\ISCC.exe",
        (Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe")
    )
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path $candidate)) {
            return $candidate
        }
    }
    return $null
}

Push-Location $projectRoot
try {
    & $python -m pip install -r .\requirements-build.txt
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudieron instalar las dependencias de compilacion."
    }

    $version = (& $python -c "from sonometro_core import VERSION; print(VERSION)").Trim()
    if ($LASTEXITCODE -ne 0 -or -not $version) {
        throw "No se pudo leer la version desde sonometro_core.py."
    }

    $buildDir = Join-Path $projectRoot "build"
    $distDir = Join-Path $projectRoot "dist"
    $iconPath = Join-Path $buildDir "sonometro.ico"
    $versionInfoPath = Join-Path $buildDir "version_info.txt"
    New-Item -ItemType Directory -Force -Path $buildDir, $distDir | Out-Null

    & $python -c "from sonometro_core import COLORS; from sonometro_tray import icon_image; icon_image(COLORS[0], False, size=256).save(r'$iconPath', sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (256, 256)])"
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo generar el icono del ejecutable."
    }

    $versionScript = @"
from pathlib import Path
from sonometro_core import VERSION

parts = [int(p) for p in VERSION.split('.')]
while len(parts) < 4:
    parts.append(0)
filevers = tuple(parts[:4])

content = f'''VSVersionInfo(
  ffi=FixedFileInfo(
    filevers={filevers},
    prodvers={filevers},
    mask=0x3f,
    flags=0x0,
    OS=0x40004,
    fileType=0x1,
    subtype=0x0,
    date=(0, 0)
  ),
  kids=[
    StringFileInfo([
      StringTable(
        '040A04B0',
        [
          StringStruct('CompanyName', 'Sonometro'),
          StringStruct('FileDescription', 'Sonometro - Tu voz, en equilibrio'),
          StringStruct('FileVersion', '{VERSION}'),
          StringStruct('InternalName', 'Sonometro'),
          StringStruct('OriginalFilename', 'Sonometro.exe'),
          StringStruct('ProductName', 'Sonometro'),
          StringStruct('ProductVersion', '{VERSION}'),
        ]
      )
    ]),
    VarFileInfo([VarStruct('Translation', [0x040A, 1200])])
  ]
)
'''
Path(r'$versionInfoPath').write_text(content, encoding='utf-8')
"@
    & $python -c $versionScript
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo generar version_info.txt."
    }

    Write-Host "Compilando Sonometro v$version (portable)..."
    & $python -m PyInstaller --noconfirm --clean --onefile --windowed --name Sonometro --icon $iconPath --version-file $versionInfoPath .\sonometro.py
    if ($LASTEXITCODE -ne 0) {
        throw "PyInstaller no pudo generar el ejecutable portable."
    }

    if ($Release) {
        $portableTarget = Join-Path $distDir "Sonometro-portable-$version.exe"
        Copy-Item -Force (Join-Path $distDir "Sonometro.exe") $portableTarget
        Write-Host "Portable versionado: $portableTarget"
    }

    if ($Installer -or $Release) {
        $iscc = Find-InnoSetupCompiler
        if (-not $iscc) {
            throw "No se encontro Inno Setup 6 (ISCC.exe). Instalalo con: winget install JRSoftware.InnoSetup"
        }

        $installerDistParent = Join-Path $buildDir "installer-dist"
        $installerSourceDir = Join-Path $installerDistParent "Sonometro"
        if (Test-Path $installerDistParent) {
            Remove-Item -Recurse -Force $installerDistParent
        }

        Write-Host "Compilando Sonometro v$version (onedir para instalador)..."
        & $python -m PyInstaller --noconfirm --clean --onedir --windowed --name Sonometro --icon $iconPath --version-file $versionInfoPath --distpath $installerDistParent .\sonometro.py
        if ($LASTEXITCODE -ne 0) {
            throw "PyInstaller no pudo generar el paquete del instalador."
        }

        $issPath = Join-Path $projectRoot "installer\sonometro.iss"
        Write-Host "Generando instalador con Inno Setup..."
        & $iscc "/DMyAppVersion=$version" "/DMyAppSourceDir=$installerSourceDir" "/DMyAppIcon=$iconPath" "/DMyOutputDir=$distDir" $issPath
        if ($LASTEXITCODE -ne 0) {
            throw "Inno Setup no pudo generar el instalador."
        }
        Write-Host "Instalador generado: $(Join-Path $distDir "Sonometro-Setup-$version.exe")"
    }
}
finally {
    Pop-Location
}
