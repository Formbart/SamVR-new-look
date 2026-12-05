param([int]$DbPort = 5432)
# Skapar .env fran example.env med slumpade hemligheter for lokal korning.
$root = Split-Path -Parent $PSScriptRoot
$example = Join-Path $root 'example.env'
$target = Join-Path $root '.env'
if (Test-Path $target) { Write-Host '.env finns redan - behaller den.'; exit 0 }

function New-Secret([int]$len = 32) {
  $chars = (48..57) + (65..90) + (97..122) | ForEach-Object { [char]$_ }
  -join (1..$len | ForEach-Object { $chars | Get-Random })
}
$values = @{
  'EXPOSED_LOCAL'     = 'true'
  'EXPOSED_SERVER_URL' = 'localhost'
  'LISTEN_IP'         = '127.0.0.1'
  'INTERNAL_IP'       = '127.0.0.1'
  'DATABASE_PASSWORD' = New-Secret 24
  'SESSION_KEY'       = New-Secret 40
  'JWT_SECRET'        = New-Secret 40
  'ADMIN_PASSWORD'    = New-Secret 16
}
if ($DbPort -ne 5432) { $values['DATABASE_URL'] = 'postgresql://postgres:${DATABASE_PASSWORD}@localhost:' + $DbPort + '/${DATABASE_NAME}?schema=public' }
$lines = Get-Content $example | ForEach-Object {
  $line = $_
  foreach ($k in $values.Keys) {
    if ($line -match ('^\s*' + [regex]::Escape($k) + '\s*=')) { $line = $k + '="' + $values[$k] + '"' }
  }
  $line
}
Set-Content -Path $target -Value $lines -Encoding UTF8
Write-Host ''
Write-Host 'Skapade .env med slumpade losenord.'
Write-Host ('Admin-anvandarnamn: ' + [char]0x00F6 + 'verchefen   Losenord: ' + $values['ADMIN_PASSWORD'])
Write-Host 'Losenordet star ocksa i filen .env pa raden ADMIN_PASSWORD.'
