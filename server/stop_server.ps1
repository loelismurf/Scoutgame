# Beendet einen Server, der mit run_server.ps1 läuft: Er speichert zuerst und wird nicht neu gestartet.
#   .\server\stop_server.ps1 [-SaveDir "D:\scoutgame_server"]
param([string]$SaveDir = (Join-Path $env:APPDATA "Scoutgame Server"), [int]$WaitSeconds = 60)

$running = Join-Path $SaveDir "running.txt"
if (-not (Test-Path $running)) { Write-Output "Mit $SaveDir läuft kein Server."; exit 0 }
Set-Content -Path (Join-Path $SaveDir "stop.txt") -Value "stop" -Encoding ASCII
$end = (Get-Date).AddSeconds($WaitSeconds)
while ((Test-Path $running) -and (Get-Date) -lt $end) { Start-Sleep -Milliseconds 500 }
if (Test-Path $running) { Write-Output "Der Server hat nicht geantwortet. Läuft er noch?"; exit 1 }
Write-Output "Server gespeichert und beendet."
