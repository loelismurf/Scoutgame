# Gemeinsamer Teil von build_server.ps1 und build_docker.ps1: eine Export-Vorlage aus export_presets.cfg bauen und prüfen, ob es geklappt hat.
function Invoke-GodotExport([string]$Godot, [string]$Root, [string]$Preset, [string]$Program) {
	$pack = [IO.Path]::ChangeExtension($Program, ".pck")
	Remove-Item $Program, $pack -ErrorAction SilentlyContinue  # sonst fiele ein misslungener Export nicht auf
	# Godots Zwischenspeicher bemerkt nur geänderte Daten, nicht geänderte Skripte. Ein alter Stand darin käme sonst unbemerkt mit.
	Remove-Item (Join-Path $Root ".godot\exported") -Recurse -Force -ErrorAction SilentlyContinue
	$log = Join-Path $env:TEMP ("scoutgame_export_{0}.txt" -f ($Preset -replace "\W", "_"))
	$export = Start-Process $Godot -ArgumentList @("--headless", "--path", ('"{0}"' -f $Root), "--export-release", ('"{0}"' -f $Preset), ('"{0}"' -f $Program)) `
		-NoNewWindow -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
	$null = $export.Handle  # sonst fehlt später der Rückgabewert
	$export.WaitForExit()
	if ($export.ExitCode -ne 0 -or -not (Test-Path $Program) -or -not (Test-Path $pack)) {
		Get-Content "$log.err" -Tail 20 | Write-Host
		throw "Der Export «$Preset» ist misslungen. Protokoll: $log"
	}
}
