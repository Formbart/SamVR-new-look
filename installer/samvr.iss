; Inno Setup 6 - bygger SamVR-Setup.exe (se bygg-installer.bat)
[Setup]
AppId={{6B1E7C52-3D0A-4F6B-9A57-5A4D2F0C8E11}
AppName=SamVR
AppVersion=1.2
AppPublisher=SamVR
DefaultDirName={sd}\SamVR
DefaultGroupName=SamVR
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=output
OutputBaseFilename=SamVR-Setup
Compression=lzma2/fast
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
UninstallDisplayName=SamVR
InfoBeforeFile=info-fore-installation.txt
ExtraDiskSpaceRequired=3000000000

[Tasks]
Name: "desktopicon"; Description: "Skapa ikon pa skrivbordet"; GroupDescription: "Genvagar:"

[Files]
Source: "staging\app\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{autoprograms}\SamVR\Starta SamVR"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" start"; WorkingDir: "{app}"
Name: "{autoprograms}\SamVR\Stoppa SamVR"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" stop"; WorkingDir: "{app}"
Name: "{autoprograms}\SamVR\Inloggningsuppgifter"; Filename: "{app}\INLOGGNING.txt"
Name: "{autodesktop}\Starta SamVR"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" start"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" setup"; WorkingDir: "{app}"; StatusMsg: "Installerar paket och databas (tar nagra minuter, internet behovs) ..."; Flags: waituntilterminated
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" start"; WorkingDir: "{app}"; Description: "Starta SamVR nu"; Flags: postinstall nowait skipifsilent

[UninstallRun]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" stop"; Flags: runhidden waituntilterminated; RunOnceId: "StopSamVR"

[UninstallDelete]
Type: filesandordirs; Name: "{app}"
