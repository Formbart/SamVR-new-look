; Inno Setup 6 - bygger SamVR-Setup.exe (se bygg-installer.bat)
[Setup]
AppId={{6B1E7C52-3D0A-4F6B-9A57-5A4D2F0C8E11}
AppName=SamVR
AppVersion=1.2.2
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
WizardImageFile=wizard-bild.bmp
WizardSmallImageFile=wizard-liten.bmp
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
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" start"; WorkingDir: "{app}"; Description: "Starta SamVR nu"; Flags: postinstall nowait skipifsilent; Check: SetupSucceeded

[UninstallRun]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\installer-runtime\samvr.ps1"" stop"; Flags: runhidden waituntilterminated; RunOnceId: "StopSamVR"

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
var
  SetupDone: Boolean;

function SetupSucceeded: Boolean;
begin
  Result := SetupDone;
end;

procedure RunSetupWithProgress;
var
  Page: TOutputMarqueeProgressWizardPage;
  ResultCode, Waited: Integer;
  Txt: AnsiString;
  Params, Stat, LastStat, Res, DataDir: String;
  Finished: Boolean;
begin
  DataDir := ExpandConstant('{app}\data');
  ForceDirectories(DataDir);
  DeleteFile(DataDir + '\setup-resultat.txt');
  DeleteFile(DataDir + '\setup-status.txt');
  Page := CreateOutputMarqueeProgressPage('Installerar SamVR', 'Det tar några minuter och kräver internet. Stäng inte fönstret.');
  Page.SetText('Förbereder ...', '');
  Page.Show;
  try
    Params := '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + ExpandConstant('{app}\installer-runtime\samvr.ps1') + '" setup -Hidden';
    if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'), Params, ExpandConstant('{app}'), SW_HIDE, ewNoWait, ResultCode) then
    begin
      MsgBox('Kunde inte starta installationen. Starta om datorn och försök igen.', mbError, MB_OK);
      Exit;
    end;
    Finished := False;
    Waited := 0;
    LastStat := '';
    while (not Finished) and (Waited < 3600000) do
    begin
      Sleep(300);
      Waited := Waited + 300;
      Page.Animate;
      if LoadStringFromFile(DataDir + '\setup-status.txt', Txt) then
      begin
        Stat := Trim(String(Txt));
        if (Stat <> '') and (Stat <> LastStat) then
        begin
          Page.SetText(Stat, '');
          LastStat := Stat;
        end;
      end;
      if FileExists(DataDir + '\setup-resultat.txt') then
        Finished := True;
    end;
    if Finished and LoadStringFromFile(DataDir + '\setup-resultat.txt', Txt) then
    begin
      Res := Trim(String(Txt));
      Sleep(500);
    end;
    if Copy(Res, 1, 2) = 'OK' then
      SetupDone := True
    else if Res <> '' then
      MsgBox('Installationen kunde inte slutföras.' + #13#10 + #13#10 + Res + #13#10 + #13#10 +
        'Starta om datorn och kör installationen igen. Fortsätter det att misslyckas, skicka filen ' + DataDir + '\installation.log till den som driftar SamVR.', mbError, MB_OK)
    else
      MsgBox('Installationen tog för lång tid eller avbröts. Starta om datorn och kör installationen igen. Detaljer finns i ' + DataDir + '\installation.log', mbError, MB_OK);
  finally
    Page.Hide;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    RunSetupWithProgress;
end;
