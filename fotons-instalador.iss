; Instalador do Fotons para Windows: instala para todos os usuarios do computador.
#ifndef MyVersion
#define MyVersion "1.0.0"
#endif

[Setup]
AppId={{7C3E9A52-4B1D-4F6A-9E0B-5A6D1C2F8E31}
AppName=Fotons Studios
AppVersion={#MyVersion}
AppPublisher=Fotons Studios
DefaultDirName={autopf}\Fotons Studios
DefaultGroupName=Fotons Studios
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=.
OutputBaseFilename=fotons-windows-instalador
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile=windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\fotons_app.exe
CloseApplications=yes

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Dirs]
; libera a pasta para o app se atualizar sozinho sem pedir administrador
Name: "{app}"; Permissions: users-modify

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{commonprograms}\Fotons Studios"; Filename: "{app}\fotons_app.exe"
Name: "{commondesktop}\Fotons Studios"; Filename: "{app}\fotons_app.exe"

[Run]
Filename: "{app}\fotons_app.exe"; Description: "Abrir o Fotons"; Flags: nowait postinstall skipifsilent runasoriginaluser
