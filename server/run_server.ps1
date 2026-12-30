# Reiner Spielserver im Dauerbetrieb: startet ihn, startet ihn nach einem Absturz neu und sichert die eCamp-Datenbank.
#
#   .\server\run_server.ps1                                      Port und Ordner wie üblich
#   .\server\run_server.ps1 -BackupCopy "E:\scoutgame"           zweite Kopie der Spielstände auf ein anderes Gerät
#   .\server\run_server.ps1 -SaveDir "D:\scoutgame_server"       eigener Speicherordner
#   .\server\run_server.ps1 -Open                                ohne Einladungscode
#
# Liegt daneben die Server-exe (tools/export/build_server.ps1), startet er sie, sonst das Projekt mit Godot.
# Beenden: .\server\stop_server.ps1 (mit demselben -SaveDir). Der Server speichert dann und wird nicht neu gestartet.
# Protokolle: Ordner logs im Speicherordner. Anleitung: documentation/multiplayer/dauerbetrieb.md
param(
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe",
	[int]$Port = 24680,
	[string]$SaveDir = (Join-Path $env:APPDATA "Scoutgame Server"),
	[string]$BackupCopy = "",
	[switch]$Open,
	[switch]$NoEcamp,
	# So oft darf der Server kurz nach dem Start hintereinander abstürzen, dann ist etwas grundsätzlich kaputt.
	[int]$MaxQuickCrashes = 5,
	[int]$QuickSeconds = 60,
	# Meldet sich der Server so lange nicht mehr (running.txt), hängt er und wird neu gestartet. Er meldet sich jede Minute.
	[int]$HangMinutes = 5,
	[int]$KeepEcampDumps = 7
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
New-Item -ItemType Directory -Force $SaveDir | Out-Null
$SaveDir = (Resolve-Path $SaveDir).Path
$logs = Join-Path $SaveDir "logs"
New-Item -ItemType Directory -Force $logs | Out-Null
$running = Join-Path $SaveDir "running.txt"
$serverExe = Join-Path $root "ScoutgameServer.console.exe"
$isExe = Test-Path $serverExe
if ($isExe) { $Godot = $serverExe }

function Write-Log([string]$Text) {
	$line = "{0} {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Text
	Write-Host $line
	# Liest gerade jemand das Tagebuch, scheitert das Schreiben: kurz warten. Notfalls fehlt eine Zeile, aber nie der Neustart.
	foreach ($attempt in 1..10) {
		try { Add-Content -Path (Join-Path $logs "dauerbetrieb.txt") -Value $line -Encoding UTF8; return }
		catch { Start-Sleep -Milliseconds 100 }
	}
}

# Lagerplaner: einmal pro Tag die Datenbank in eine Datei schreiben. Läuft eCamp nicht, passiert nichts.
function Backup-Ecamp {
	if ($NoEcamp -or -not (Test-Path (Join-Path $PSScriptRoot ".env"))) { return }
	$folder = Join-Path $SaveDir "ecamp"
	$file = Join-Path $folder ("ecamp_{0}.dump" -f (Get-Date -Format "yyyy-MM-dd"))
	if (Test-Path $file) { return }
	$compose = @("compose", "-f", (Join-Path $PSScriptRoot "docker-compose.yml"), "-p", "scoutgame")
	$before = $ErrorActionPreference
	$ErrorActionPreference = "Continue"
	try {
		if (-not (& docker @compose ps -q --status running ecamp-db)) { return }
		New-Item -ItemType Directory -Force $folder | Out-Null
		# Im Container schreiben und dann kopieren: Eine Umleitung in PowerShell würde die Datei beschädigen.
		& docker @compose exec -T ecamp-db pg_dump -U ecamp3 -d ecamp3 -F c -f /tmp/scoutgame.dump
		if ($LASTEXITCODE -eq 0) { & docker @compose cp ecamp-db:/tmp/scoutgame.dump "$file.tmp" }
		if ($LASTEXITCODE -ne 0) { Write-Log "eCamp-Sicherung fehlgeschlagen."; return }
		Move-Item -Force "$file.tmp" $file
		Get-ChildItem $folder -Filter "ecamp_*.dump" | Sort-Object Name -Descending | Select-Object -Skip $KeepEcampDumps | Remove-Item
		if ($BackupCopy) {
			$second = Join-Path $BackupCopy "ecamp"
			New-Item -ItemType Directory -Force $second | Out-Null
			Copy-Item $file $second -Force
			Get-ChildItem $second -Filter "ecamp_*.dump" | Sort-Object Name -Descending | Select-Object -Skip $KeepEcampDumps | Remove-Item
		}
		Write-Log "eCamp-Datenbank gesichert: $file"
	} catch { Write-Log "eCamp-Sicherung fehlgeschlagen: $_" }
	finally { $ErrorActionPreference = $before }
}

$arguments = @("--headless")
if (-not $isExe) { $arguments += @("--path", ('"{0}"' -f $root)) }
$arguments += @("--", "--server=$Port", ('"--save-dir={0}"' -f $SaveDir.Replace("\", "/")))
if ($BackupCopy) { $arguments += '"--backup-copy={0}"' -f $BackupCopy.Replace("\", "/") }
if ($Open) { $arguments += "--open" }
if ($NoEcamp) { $arguments += "--no-ecamp" }

$quickCrashes = 0
$process = $null
try {
	while ($true) {
		$log = Join-Path $logs ("server_{0}.txt" -f (Get-Date -Format "yyyy-MM-dd_HHmmss"))
		$started = Get-Date
		$process = Start-Process $Godot -ArgumentList $arguments -NoNewWindow -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
		$null = $process.Handle  # sonst fehlt später der Rückgabewert
		Write-Log "Server gestartet (Port $Port, Protokoll $log)."
		$hung = $false
		$codeShown = $false
		while (-not $process.WaitForExit(5000)) {
			if (-not $codeShown) {
				# Wer den Server von Hand startet, soll den Einladungscode nicht im Protokoll suchen müssen.
				$code = Get-Content $log -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -like "Einladungscode*" } | Select-Object -First 1
				if ($code) { Write-Host $code -ForegroundColor Green; $codeShown = $true }
			}
			Backup-Ecamp
			$sign = Get-Item $running -ErrorAction SilentlyContinue  # kann jederzeit verschwinden (Server beendet sich)
			$lastSign = if ($null -ne $sign) { $sign.LastWriteTime } else { $started }
			if ($lastSign -lt $started) { $lastSign = $started }
			if (((Get-Date) - $lastSign).TotalMinutes -gt $HangMinutes) {
				Write-Log "Der Server meldet sich nicht mehr und wird neu gestartet."
				$hung = $true
				taskkill /PID $process.Id /T /F | Out-Null  # nur der eigene Server samt Unterprogramm
				$process.WaitForExit()
			}
		}
		if ($process.ExitCode -eq 0 -and -not $hung) { Write-Log "Server sauber beendet."; exit 0 }
		$quickCrashes = if (((Get-Date) - $started).TotalSeconds -lt $QuickSeconds) { $quickCrashes + 1 } else { 0 }
		Write-Log "Server abgebrochen (Code $($process.ExitCode))."
		if ($quickCrashes -ge $MaxQuickCrashes) {
			Write-Log "$quickCrashes Abbrüche kurz nach dem Start. Ich versuche es nicht weiter, bitte das Protokoll ansehen."
			exit 1
		}
		Get-ChildItem $logs -Filter "server_*" | Sort-Object LastWriteTime -Descending | Select-Object -Skip 40 | Remove-Item -ErrorAction SilentlyContinue
		Start-Sleep -Seconds ([Math]::Min(2 * [Math]::Pow(2, $quickCrashes), 60))
	}
} finally {
	# Fenster mit Strg+C geschlossen: keinen Server ohne Aufsicht zurücklassen. Der Stand steht im Journal.
	if ($null -ne $process -and -not $process.HasExited) { taskkill /PID $process.Id /T /F | Out-Null }
}
