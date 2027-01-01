# Baut die Server-exe: ein eigenes Programm, das nur den Spielserver startet und keine Grafik enthält.
#
#   .\tools\export\build_server.ps1                 nach builds\server
#   .\tools\export\build_server.ps1 -Out "D:\Spiel\Server"
#
# Der ganze Ordner gehört zusammen und lässt sich so weitergeben (z. B. als Ordner «Server» neben dem Spiel). Auf dem anderen Computer
# braucht es weder Godot noch dieses Projekt. Was weggelassen wird, steht in export_presets.cfg (Vorlage «Server»).
# Was im Spiel neu ist, gibt es erst, wenn auch der Server neu gebaut ist (documentation/multiplayer/netzwerk.md).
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

$started = Get-Date
Write-Host "Baue die Server-exe. Das dauert ein paar Minuten …"
. (Join-Path $PSScriptRoot "godot_export.ps1")
Invoke-GodotExport $Godot $root "Server" $exe

# Start- und Stopp-Skript, Dienste für den Lagerplaner. Die Datei .env bleibt hier: Darin stehen Geheimnisse dieses Computers.
$server = Join-Path $Out "server"
New-Item -ItemType Directory -Force $server | Out-Null
Get-ChildItem (Join-Path $root "server") -Force | Where-Object { $_.Name -notin ".env", "nas" } | Copy-Item -Destination $server -Recurse -Force
Copy-Item (Join-Path $PSScriptRoot "server_folder\*") $Out -Force
Copy-Item (Join-Path $root "THIRD_PARTY_LICENSES.md") $Out -Force

$size = (Get-ChildItem $Out -Recurse -File | Measure-Object Length -Sum).Sum / 1MB
Write-Host ("Fertig nach {0:n0} s: {1} ({2:n0} MB)" -f ((Get-Date) - $started).TotalSeconds, $Out, $size)
