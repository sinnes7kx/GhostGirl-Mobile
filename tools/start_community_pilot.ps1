# Local pilot only. Stop with Ctrl+C; no public network binding.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$state = Join-Path $root '.local'
New-Item -ItemType Directory -Force -Path $state | Out-Null
$env:DAILY_DB = Join-Path $state 'community.sqlite3'
$env:DAILY_BIND = '127.0.0.1'
$env:PORT = '8080'
$env:GHOST_BOARD_ENABLED = '1'
Write-Host 'Community Echoes: http://127.0.0.1:8080'
Write-Host 'Persistent local database:' $env:DAILY_DB
Write-Host 'Stop the service with Ctrl+C.'
& python (Join-Path $root 'server/daily.py')
exit $LASTEXITCODE
