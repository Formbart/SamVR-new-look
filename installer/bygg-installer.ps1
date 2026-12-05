# Bygger SamVR-Setup.exe. Kor fran installer-mappen: bygg-installer.bat
# Kraver: Windows, internet, Inno Setup 6 (winget install JRSoftware.InnoSetup)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$here  = $PSScriptRoot
$repo  = Split-Path -Parent $here
$stage = Join-Path $here 'staging'
$dl    = Join-Path $here 'nedladdat'
$app   = Join-Path $stage 'app'
$pgUrl = 'https://get.enterprisedb.com/postgresql/postgresql-16.16-3-windows-x64-binaries.zip'
$pnpmVersion = '9.15.5'

New-Item -ItemType Directory -Force -Path $dl | Out-Null
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $app | Out-Null

Write-Host '[1/6] Kopierar projektet ...'
robocopy $repo $app /E /XD node_modules .git staging nedladdat output certs-quest data /XF .env *.log *.patch /NFL /NDL /NJH /NJS | Out-Null
if ($LASTEXITCODE -ge 8) { throw 'robocopy misslyckades' }

Write-Host '[2/6] Hamtar Node 24 ...'
$sums = (Invoke-WebRequest 'https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt' -UseBasicParsing).Content
$nodeZip = ([regex]::Match($sums, 'node-v24\.[0-9.]+-win-x64\.zip')).Value
if (-not $nodeZip) { throw 'Hittade ingen Node 24-zip' }
$nodeFile = Join-Path $dl $nodeZip
if (-not (Test-Path $nodeFile)) { Invoke-WebRequest ('https://nodejs.org/dist/latest-v24.x/' + $nodeZip) -OutFile $nodeFile }
Expand-Archive $nodeFile -DestinationPath $dl -Force
Move-Item (Join-Path $dl ($nodeZip -replace '\.zip$','')) (Join-Path $app 'node') -Force

Write-Host '[3/6] Hamtar PostgreSQL ...'
$pgFile = Join-Path $dl 'postgres.zip'
if (-not (Test-Path $pgFile)) { Invoke-WebRequest $pgUrl -OutFile $pgFile }
$pgTmp = Join-Path $dl 'pgtmp'
if (Test-Path $pgTmp) { Remove-Item $pgTmp -Recurse -Force }
Expand-Archive $pgFile -DestinationPath $pgTmp -Force
Move-Item (Join-Path $pgTmp 'pgsql') (Join-Path $app 'pgsql') -Force
foreach ($x in 'pgAdmin 4','StackBuilder','doc','symbols','include') { Remove-Item (Join-Path $app "pgsql\$x") -Recurse -Force -ErrorAction SilentlyContinue }

Write-Host '[4/6] Hamtar pnpm ...'
$pnpmTgz = Join-Path $dl ("pnpm-$pnpmVersion.tgz")
if (-not (Test-Path $pnpmTgz)) { Invoke-WebRequest "https://registry.npmjs.org/pnpm/-/pnpm-$pnpmVersion.tgz" -OutFile $pnpmTgz }
$pnpmTmp = Join-Path $dl 'pnpmtmp'
if (Test-Path $pnpmTmp) { Remove-Item $pnpmTmp -Recurse -Force }
New-Item -ItemType Directory -Force -Path $pnpmTmp | Out-Null
tar -xzf $pnpmTgz -C $pnpmTmp
Move-Item (Join-Path $pnpmTmp 'package') (Join-Path $app 'pnpm') -Force
New-Item -ItemType Directory -Force -Path (Join-Path $app 'tools') | Out-Null
Set-Content -Path (Join-Path $app 'tools\pnpm.cmd') -Encoding ASCII -Value '@"%~dp0..\node\node.exe" "%~dp0..\pnpm\bin\pnpm.cjs" %*'

Write-Host '[5/6] Lagger in korningsskript ...'
New-Item -ItemType Directory -Force -Path (Join-Path $app 'installer-runtime') | Out-Null
Copy-Item (Join-Path $here 'runtime\samvr.ps1') (Join-Path $app 'installer-runtime\samvr.ps1') -Force

Write-Host '[6/6] Bygger SamVR-Setup.exe ...'
$iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup 6 hittades inte. Installera: winget install JRSoftware.InnoSetup' }
& $iscc (Join-Path $here 'samvr.iss')
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup misslyckades' }
Write-Host ''
Write-Host ('Klart: ' + (Join-Path $here 'output\SamVR-Setup.exe')) -ForegroundColor Green
