#ifndef MyAppVersion
  #define MyAppVersion "1.0.0"
#endif
#ifndef MyAppSourceDir
  #define MyAppSourceDir "..\build\installer-dist\Sonometro"
#endif
#ifndef MyAppIcon
  #define MyAppIcon "..\build\sonometro.ico"
#endif
#ifndef MyOutputDir
  #define MyOutputDir "..\dist"
#endif

[Setup]
AppId={{8E9A7A42-6D31-4E53-9F7E-2E31D94A1C6B}}
AppName=Sonometro
AppVersion={#MyAppVersion}
AppPublisher=Sonometro
DefaultDirName={autopf}\Sonometro
DefaultGroupName=Sonometro
PrivilegesRequired=lowest
OutputDir={#MyOutputDir}
OutputBaseFilename=Sonometro-Setup-{#MyAppVersion}
SetupIconFile={#MyAppIcon}
UninstallDisplayIcon={app}\Sonometro.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "Crear un icono en el escritorio"; GroupDescription: "Iconos adicionales:"; Flags: unchecked
Name: "autostart"; Description: "Iniciar Sonometro automaticamente con Windows"; GroupDescription: "Inicio de Windows:"; Flags: checkedonce

[Files]
Source: "{#MyAppSourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Sonometro"; Filename: "{app}\Sonometro.exe"
Name: "{autodesktop}\Sonometro"; Filename: "{app}\Sonometro.exe"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "Sonometro"; ValueData: """{app}\Sonometro.exe"" --autostart"; Flags: uninsdeletevalue; Tasks: autostart
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "Sonometro"; Flags: uninsdeletevalue

[Run]
Filename: "{app}\Sonometro.exe"; Description: "Iniciar Sonometro"; Flags: nowait postinstall skipifsilent
