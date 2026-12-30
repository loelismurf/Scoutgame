# Baut die Server-exe: ein eigenes Programm, das nur den Spielserver startet und keine Grafik enthält.
#
#   .\tools\export\build_server.ps1                 nach builds\server
#   .\tools\export\build_server.ps1 -Out "D:\Spiel\Server"
#
# Der ganze Ordner gehört zusammen und lässt sich so weitergeben (z. B. als Ordner «Server» neben dem Spiel). Auf dem anderen Computer
# braucht es weder Godot noch dieses Projekt. Was weggelassen wird, steht in export_presets.cfg (Vorlage «Server»).
# Server und Spiel müssen vom selben Stand sein: nach jeder Änderung am Spiel auch den Server neu bauen.
param(
	[string]$Out = "",
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if (-not $Out) { $Out = Join-Path $root "builds\server" }
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$exe = Join-Path $Out "ScoutgameServer.exe"
Remove-Item $exe, (Join-Path $Out "ScoutgameServer.pck") -ErrorAction SilentlyContinue  # sonst fiele ein misslungener Export nicht auf

$started = Get-Date
$log = Join-Path $env:TEMP "scoutgame_server_export.txt"
Write-Host "Baue die Server-exe. Das dauert ein paar Minuten …"
$export = Start-Process $Godot -ArgumentList @("--headless", "--path", ('"{0}"' -f $root), "--export-release", "Server", ('"{0}"' -f $exe)) `
	-NoNewWindow -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $export.Handle  # sonst fehlt später der Rückgabewert
$export.WaitForExit()
if ($export.ExitCode -ne 0 -or -not (Test-Path $exe) -or -not (Test-Path (Join-Path $Out "ScoutgameServer.pck"))) {
	Get-Content "$log.err" -Tail 20
	throw "Der Export ist misslungen. Protokoll: $log"
}

# Start- und Stopp-Skript, Dienste für den Lagerplaner. Die Datei .env bleibt hier: Darin stehen Geheimnisse dieses Computers.
$server = Join-Path $Out "server"
New-Item -ItemType Directory -Force $server | Out-Null
Get-ChildItem (Join-Path $root "server") -Force | Where-Object { $_.Name -ne ".env" } | Copy-Item -Destination $server -Recurse -Force
Copy-Item (Join-Path $PSScriptRoot "server_folder\*") $Out -Force
Copy-Item (Join-Path $root "THIRD_PARTY_LICENSES.md") $Out -Force

$size = (Get-ChildItem $Out -Recurse -File | Measure-Object Length -Sum).Sum / 1MB
Write-Host ("Fertig nach {0:n0} s: {1} ({2:n0} MB)" -f ((Get-Date) - $started).TotalSeconds, $Out, $size)
