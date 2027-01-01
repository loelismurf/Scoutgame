# Baut das Spiel für den PC: ein Ordner mit Scoutgame.exe, der ohne Godot und ohne dieses Projekt läuft.
#
#   .\tools\export\build_game.ps1                 nach builds\pc
#   .\tools\export\build_game.ps1 -Out "D:\Spiel"
#
# Der ganze Ordner gehört zusammen: Die exe allein startet nicht. Während des Bauens ist kurz ein Fenster von Godot offen. Es übersetzt
# die Shader im Voraus, damit das Spiel beim ersten Start nicht stockt (documentation/architecture/grafikprofile.md).
param(
	[string]$Out = "",
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if (-not $Out) { $Out = Join-Path $root "builds\pc" }
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path

$started = Get-Date
Write-Host "Baue das Spiel für Windows. Das dauert ein paar Minuten …"
. (Join-Path $PSScriptRoot "godot_export.ps1")
Invoke-GodotExport $Godot $root "Windows" (Join-Path $Out "Scoutgame.exe") -WithWindow
Copy-Item (Join-Path $root "THIRD_PARTY_LICENSES.md") $Out -Force

$size = (Get-ChildItem $Out -Recurse -File | Measure-Object Length -Sum).Sum / 1MB
Write-Host ("Fertig nach {0:n0} s: {1} ({2:n0} MB)" -f ((Get-Date) - $started).TotalSeconds, $Out, $size)
