#define AppName "Boneco do Abismo Ultimate 2.0"
#define AppVersion "2.0.0"
#define AppPublisher "Thiago Reyeres"
#define AppURL "https://github.com/Pablo672-sys/Live-do-Abismo-Thiago-Reyeres2"

[Setup]
AppId={{8E2A6E93-6E18-4E44-98D1-AB15F2C8A2B1}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}/issues
DefaultDirName={localappdata}\Programs\BonecoDoAbismo
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=BonecoDoAbismo-Ultimate-2.0.0-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
ArchitecturesInstallIn64BitMode=x64
UninstallDisplayIcon={app}\docs\icon.svg
SetupLogging=yes
CloseApplications= no

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na area de trabalho"; GroupDescription: "Atalhos:"; Flags: unchecked

[Files]
Source: "..\*"; DestDir: "{app}"; Excludes: ".git\*,.venv\*,venv\*,node_modules\*,runs\*,logs\*,private\*,dist\*,__pycache__\*,*.pyc"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Boneco do Abismo"; Filename: "{app}\Windows_instalar\INICIAR.bat"; WorkingDir: "{app}"
Name: "{group}\Instalar dependencias"; Filename: "{app}\Windows_instalar\INSTALAR.bat"; WorkingDir: "{app}"
Name: "{group}\Desinstalar Boneco do Abismo"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Boneco do Abismo"; Filename: "{app}\Windows_instalar\INICIAR.bat"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\Windows_instalar\INSTALAR.bat"; Description: "Preparar dependencias e iniciar o Boneco"; Flags: postinstall shellexec waituntilterminated
