# Beendet einen Server, der mit run_server.ps1 läuft: Er speichert zuerst und wird nicht neu gestartet.
#   .\server\stop_server.ps1 [-SaveDir "D:\scoutgame_server"]
param([string]$SaveDir = (Join-Path $env:APPDATA "Scoutgame Server"), [int]$WaitSeconds = 60)

$running = Join-Path $SaveDir "running.txt"
if (-not (Test-Path $running)) { Write-Output "Mit $SaveDir läuft kein Server."; exit 0 }
$stop = Join-Path $SaveDir "stop.txt"
$end = (Get-Date).AddSeconds($WaitSeconds)
# Ein Server, der gerade startet, räumt ein altes stop.txt weg. Darum das Zeichen wiederholen, bis er aufgehört hat.
while ((Test-Path $running) -and (Get-Date) -lt $end) {
	if (-not (Test-Path $stop)) { Set-Content -Path $stop -Value "stop" -Encoding ASCII -ErrorAction SilentlyContinue }
	Start-Sleep -Milliseconds 500
}
Remove-Item $stop -ErrorAction SilentlyContinue  # sonst gälte es für den nächsten Start
if (Test-Path $running) { Write-Output "Der Server hat nicht geantwortet. Läuft er noch?"; exit 1 }
Write-Output "Server gespeichert und beendet."
