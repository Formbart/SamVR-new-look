# SamVR - korning av lokal installation (egen Node + egen PostgreSQL, ingen Docker).
# Anvandning: samvr.ps1 setup | start | stop
param([Parameter(Position=0)][ValidateSet('setup','start','stop')][string]$Action = 'start', [switch]$Hidden)
$ErrorActionPreference = 'Stop'
$app    = Split-Path -Parent $PSScriptRoot
$pgBin  = Join-Path $app 'pgsql\bin'
$pgData = Join-Path $app 'data\pg'
$pgPort = 5433
$flag   = Join-Path $app 'data\setup-klar.txt'
$pnpm   = Join-Path $app 'tools\pnpm.cmd'
$env:DATABASE_PORT = [string]$pgPort
$env:npm_config_store_dir = Join-Path $app 'data\pnpm-store'
$env:PATH = (Join-Path $app 'node') + ';' + $pgBin + ';' + $env:PATH
Set-Location $app

$statusFile = Join-Path $app 'data\setup-status.txt'
$resultFile = Join-Path $app 'data\setup-resultat.txt'
$logFile    = Join-Path $app 'data\installation.log'
function Status($txt) { Write-Host $txt; if ($Hidden) { try { Set-Content -Path $statusFile -Value $txt -Encoding ASCII } catch {} } }
function Fail($msg) {
  Write-Host ''; Write-Host ('FEL: ' + $msg) -ForegroundColor Red
  if ($Hidden) { try { Set-Content -Path $resultFile -Value ('FEL: ' + $msg) -Encoding ASCII } catch {}; exit 1 }
  Read-Host 'Tryck Enter for att stanga'; exit 1
}
function EnvValue($name) {
  $m = Select-String -Path (Join-Path $app '.env') -Pattern ('^' + $name + '="?([^"]*)"?\s*$') | Select-Object -First 1
  if ($m) { $m.Matches[0].Groups[1].Value } else { $null }
}
function PgRunning { & (Join-Path $pgBin 'pg_ctl.exe') -D $pgData status *> $null; return ($LASTEXITCODE -eq 0) }
function StartPg {
  if (PgRunning) { return }
  & (Join-Path $pgBin 'pg_ctl.exe') -D $pgData -o "-p $pgPort -c listen_addresses=127.0.0.1" -l (Join-Path $app 'data\pg.log') -w start
  if ($LASTEXITCODE -ne 0) { Fail 'Kunde inte starta databasen. Se data\pg.log' }
}
function VcRuntimeOk {
  foreach ($d in 'vcruntime140.dll','vcruntime140_1.dll','msvcp140.dll') { if (-not (Test-Path (Join-Path $env:windir ('System32\' + $d)))) { return $false } }
  return $true
}
function EnsureVcRuntime {
  if (VcRuntimeOk) { Write-Host 'Visual C++ finns redan - bra.'; return }
  Write-Host 'Datorn saknar "Microsoft Visual C++ Redistributable" som SamVR behover. Hamtar och installerar det nu ...' -ForegroundColor Yellow
  Write-Host 'Windows kan fraga om tillstand (klicka Ja).'
  $f = Join-Path $env:TEMP 'vc_redist.x64.exe'
  try {
    Invoke-WebRequest 'https://aka.ms/vs/17/release/vc_redist.x64.exe' -OutFile $f -UseBasicParsing
    $p = Start-Process -FilePath $f -ArgumentList '/install','/quiet','/norestart' -Verb RunAs -Wait -PassThru
    Write-Host ('Visual C++ klart (kod ' + $p.ExitCode + ').')
  } catch {
    Write-Host ('Kunde inte installera Visual C++ automatiskt: ' + $_.Exception.Message) -ForegroundColor Red
  }
  if (-not (VcRuntimeOk)) {
    Fail ('Visual C++ saknas fortfarande. Gor sa har: 1) Ladda ned och kor https://aka.ms/vs/17/release/vc_redist.x64.exe  2) Starta om datorn  3) Kor SamVR-Setup.exe igen.')
  }
}

# mediasoup behover en fardig "worker". Vi hamtar den sjalva sa att installationen inte
# beror pa mediasoups eget installationssteg (som kan misslyckas pa vissa datorer).
$mediasoupVersion = '3.15.2'
$workerDir = Join-Path $app 'data\mediasoup-worker'
function FindWorkerExe { Get-ChildItem -Path $workerDir -Filter 'mediasoup-worker.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1 }
function UseWorker { $w = FindWorkerExe; if ($w) { $env:MEDIASOUP_WORKER_BIN = $w.FullName; return $true }; return $false }
function EnsureWorker {
  if (UseWorker) { return }
  try {
    New-Item -ItemType Directory -Force -Path $workerDir | Out-Null
    $tgz = Join-Path $env:TEMP ('mediasoup-worker-' + $mediasoupVersion + '.tgz')
    $url = 'https://github.com/versatica/mediasoup/releases/download/' + $mediasoupVersion + '/mediasoup-worker-' + $mediasoupVersion + '-win32-x64.tgz'
    Write-Host ('Hamtar mediasoup-worker: ' + $url)
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $url -OutFile $tgz -UseBasicParsing
    & tar.exe -xzf $tgz -C $workerDir
    Remove-Item $tgz -Force -ErrorAction SilentlyContinue
    if (UseWorker) { Write-Host ('mediasoup-worker klar: ' + $env:MEDIASOUP_WORKER_BIN) } else { Write-Host 'Varning: hittade ingen mediasoup-worker.exe efter uppackning.' }
  } catch { Write-Host ('Varning: kunde inte hamta mediasoup-worker (' + $_.Exception.Message + '). Fortsatter anda.') }
}

function Listening($port) { [bool](Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) }

[void](UseWorker)

if ($Action -eq 'setup') {
  Write-Host '=== SamVR: forsta installationen (kan ta flera minuter, internet behovs) ===' -ForegroundColor Cyan
  New-Item -ItemType Directory -Force -Path (Join-Path $app 'data') | Out-Null
  try { Start-Transcript -Path $logFile -Append -Force | Out-Null } catch {}

  Status 'Steg 1 av 5: Skapar installningar ...'
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $app 'lokalt-paket\skapa-env.ps1') -DbPort $pgPort
  if ($LASTEXITCODE -ne 0) { Fail 'Kunde inte skapa .env' }

  Status 'Steg 1 av 5: Kontrollerar att Windows har det som behovs ...'
  EnsureVcRuntime

  Status 'Steg 2 av 5: Hamtar och installerar programpaket (det har tar langst tid, ca 5-15 minuter) ...'
  EnsureWorker
  $ok = $false
  for ($try = 1; $try -le 4 -and -not $ok; $try++) {
    if ($try -gt 1) { Write-Host ('Forsok ' + $try + ' av 4 (filer kan vara last av antivirus) ...'); Start-Sleep -Seconds 5 }
    # --ignore-scripts: mediasoups eget installationsskript kraschar pa vissa datorer (saknar node-fetch).
    # Vi kor de skript som behovs separat nedan och anvander den fardiga workern vi hamtat sjalva.
    if ($try -eq 1) { & $pnpm install --ignore-scripts } else { & $pnpm install --ignore-scripts --force }
    $ok = ($LASTEXITCODE -eq 0)
  }
  if (-not $ok) { Fail 'pnpm install misslyckades. Kontrollera 1) att internet fungerar, 2) att antivirus inte blockerar mappen C:\SamVR, 3) att du har minst 3 GB ledigt pa disken, och 4) att Visual C++ ar installerat (https://aka.ms/vs/17/release/vc_redist.x64.exe). Starta sedan om datorn och kor SamVR-Setup.exe igen.' }

  Write-Host 'Kor installationsskript for de paket som behover det (esbuild, vue-demi, bcrypt) ...'
  & $pnpm rebuild esbuild vue-demi bcrypt
  if ($LASTEXITCODE -ne 0) { Fail 'Kunde inte slutfora installationen av programpaketen (pnpm rebuild). Starta om datorn och kor SamVR-Setup.exe igen. Fortsatter det, skicka C:\SamVR\data\installation.log till den som driftar SamVR.' }

  Status 'Steg 3 av 5: Skapar databasen ...'
  $dbPass = EnvValue 'DATABASE_PASSWORD'; $dbName = EnvValue 'DATABASE_NAME'
  if (-not $dbPass -or -not $dbName) { Fail 'Hittar inte databasuppgifter i .env' }
  if (-not (Test-Path (Join-Path $pgData 'PG_VERSION'))) {
    $pw = Join-Path $env:TEMP ('samvr-pw-' + [guid]::NewGuid().ToString('N') + '.txt')
    [IO.File]::WriteAllText($pw, $dbPass)
    & (Join-Path $pgBin 'initdb.exe') -D $pgData -U postgres -A scram-sha-256 --pwfile=$pw -E UTF8 --no-locale
    $code = $LASTEXITCODE
    Remove-Item $pw -Force -ErrorAction SilentlyContinue
    if ($code -ne 0) { Fail 'initdb misslyckades' }
  }
  StartPg
  $env:PGPASSWORD = $dbPass
  & (Join-Path $pgBin 'createdb.exe') -h 127.0.0.1 -p $pgPort -U postgres $dbName 2>$null
  $env:PGPASSWORD = $null

  Status 'Steg 4 av 5: Skapar tabeller ...'
  Push-Location (Join-Path $app 'backend\database')
  & $pnpm run migrate
  if ($LASTEXITCODE -ne 0) { Pop-Location; Fail 'Databasmigreringen misslyckades' }
  Status 'Steg 5 av 5: Skapar admin-konto ...'
  & $pnpm run seed
  if ($LASTEXITCODE -ne 0) { Pop-Location; Fail 'Skapande av admin-konto misslyckades' }
  Pop-Location

  Set-Content -Path $flag -Value (Get-Date -Format s)
  Write-Host ''
  Write-Host 'Klart! Starta SamVR fran Start-menyn eller skrivbordsikonen.' -ForegroundColor Green
  $o = [char]0x00F6; $a = [char]0x00E4; $G = [char]0x00C4
  $user = $o + 'verchefen'
  $login = Join-Path $app 'INLOGGNING.txt'
  $txt = @('SamVR - inloggning', '', 'Adress:   http://localhost:5173', ('Admin:    ' + $user), ('Losenord: ' + (EnvValue 'ADMIN_PASSWORD')), '', ('Prova utan konto: v' + $a + 'lj Bes' + $o + 'k som g' + $a + 'st p' + $a + ' startsidan.'), 'Losenordet star ocksa i filen .env i installationsmappen.', 'Starta SamVR fran Start-menyn (Starta SamVR), stoppa med Stoppa SamVR.')
  Set-Content -Path $login -Value $txt -Encoding UTF8
  Write-Host ('Inloggningsuppgifter sparade i: ' + $login)
  Start-Process notepad.exe -ArgumentList ('"' + $login + '"')
  & (Join-Path $pgBin 'pg_ctl.exe') -D $pgData -m fast stop *> $null
  if ($Hidden) { try { Set-Content -Path $resultFile -Value 'OK' -Encoding ASCII } catch {}; try { Stop-Transcript | Out-Null } catch {}; exit 0 }
  Read-Host 'Tryck Enter for att fortsatta'
  exit 0
}

if ($Action -eq 'start') {
  if (-not (Test-Path $flag)) { & $PSCommandPath setup; if (-not (Test-Path $flag)) { exit 1 } }
  Write-Host 'Startar databasen ...'
  StartPg
  $services = @(
    @{ Title = 'SamVR auth';        Port = 3333; Dir = 'backend\auth' },
    @{ Title = 'SamVR fileserver';  Port = 9002; Dir = 'backend\fileserver' },
    @{ Title = 'SamVR mediaserver'; Port = 9001; Dir = 'backend\mediaserver' },
    @{ Title = 'SamVR app';         Port = 5173; Dir = 'app' }
  )
  foreach ($s in $services) {
    if (Listening $s.Port) { Write-Host ($s.Title + ' kors redan'); continue }
    $cmd = 'title ' + $s.Title + ' && "' + $pnpm + '" run dev'
    Start-Process -FilePath 'cmd.exe' -ArgumentList '/k', $cmd -WorkingDirectory (Join-Path $app $s.Dir) -WindowStyle Minimized
  }
  Write-Host 'Vantar tills appen svarar (hogst ca 2 minuter) ...'
  for ($i = 0; $i -lt 60 -and -not (Listening 5173); $i++) { Start-Sleep -Seconds 2 }
  Start-Sleep -Seconds 5
  Start-Process 'http://localhost:5173/'
  Write-Host 'SamVR ar igang. Stang med "Stoppa SamVR" i Start-menyn.'
  Start-Sleep -Seconds 4
  exit 0
}

if ($Action -eq 'stop') {
  foreach ($port in 5173, 3333, 9001, 9002) {
    Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue |
      ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }
  }
  Get-Process cmd -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like 'SamVR *' } |
    ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
  if (Test-Path (Join-Path $pgData 'PG_VERSION')) {
    & (Join-Path $pgBin 'pg_ctl.exe') -D $pgData -m fast stop *> $null
  }
  Write-Host 'SamVR stoppat.'
  Start-Sleep -Seconds 2
  exit 0
}
