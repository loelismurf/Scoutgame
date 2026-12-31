# Lasttest (Block D, Meilenstein M6): ein reiner Server ohne Fenster und 8–12 Bots auf diesem Rechner.
#
#   .\tests\network\load_test.ps1                 12 Bots, 60 Sekunden
#   .\tests\network\load_test.ps1 -Bots 8 -Seconds 120
#   .\tests\network\load_test.ps1 -ServerExe builds\server\ScoutgameServer.console.exe      dasselbe gegen die Server-exe
#   .\tests\network\load_test.ps1 -Container scoutgame-spiel-1 -Port 24680                  gegen einen laufenden Server in Docker
#       (in seiner .env muss «SPIEL_OPTIONEN=--open --stats» stehen; die Bots hinterlassen dort Konten, also nur mit einem Testordner)
#
# Die Bots (tests/network/load_bot.gd) laufen herum, sammeln, chatten, winken und laden sich in Gruppen ein.
# Der Server schreibt alle 5 s eine Zeile «STATS: …» (scripts/debug/server_stats.gd). Geprüft wird:
# alle Bots beigetreten und fertig, keine Verbindung verloren, keine Skriptfehler, der Server hatte alle
# gleichzeitig und blieb flüssig (durchschnittliche Rechenzeit pro Bild unter -MaxAverageMs).
# Der Server speichert in einen eigenen Testordner (user://test_saves/load_host), nie in den echten Spielstand.
param(
	[int]$Bots = 12,
	[int]$Seconds = 60,
	[double]$MaxAverageMs = 16.0,
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe",
	[string]$ServerExe = "",
	[string]$Container = "",
	[int]$Port = 24691
)

$project = '"{0}"' -f (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path  # Anführungszeichen: Der Ordner kann Leerzeichen enthalten
$temp = Join-Path $env:TEMP "scoutgame_lasttest"
New-Item -ItemType Directory -Force $temp | Out-Null
Get-ChildItem $temp -Filter "*.txt" | Remove-Item -Force
$common = @("--headless", "--max-fps", "60", "--path", $project)

$serverLog = Join-Path $temp "server.txt"
# Sicherheitsnetz: ohne Fenster läuft Godot schneller als 60 Bilder/s; normal beendet das Skript den Server.
$serverFrames = ($Seconds + 120 + 2 * $Bots) * 300
$serverProgram = if ($ServerExe) { (Resolve-Path $ServerExe).Path } else { $Godot }
$serverCommon = if ($ServerExe) { @("--headless") } else { $common }
$since = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
if (-not $Container) {
	$server = Start-Process $serverProgram -ArgumentList ($serverCommon + @("--quit-after", "$serverFrames", "--",
		"--server=$Port", "--open", "--no-ecamp", "--stats", "--save-dir=user://test_saves/load_host")) `
		-RedirectStandardOutput $serverLog -RedirectStandardError (Join-Path $temp "server_err.txt") -NoNewWindow -PassThru
	Start-Sleep -Seconds 4
}

$botProcesses = @()
for ($i = 1; $i -le $Bots; $i++) {
	$log = Join-Path $temp "bot$i.txt"
	$botProcesses += Start-Process $Godot -ArgumentList ($common + @("res://tests/network/load_bot.tscn", "--",
		"--join=127.0.0.1:$Port", "--bot=$i", "--seconds=$Seconds")) `
		-RedirectStandardOutput $log -RedirectStandardError (Join-Path $temp "bot${i}_err.txt") -NoNewWindow -PassThru
	Start-Sleep -Milliseconds 700
}
# Hängt ein Bot, endet der Test trotzdem («Alle Bots fertig» schlägt dann fehl).
$deadline = (Get-Date).AddSeconds($Seconds + 90)
foreach ($bot in $botProcesses) {
	if (-not $bot.WaitForExit([Math]::Max(0, [int]($deadline - (Get-Date)).TotalMilliseconds))) { taskkill /PID $bot.Id /T /F | Out-Null }
}
Start-Sleep -Seconds 6  # letzte STATS-Zeile abwarten
if ($Container) {
	# Höchster Bedarf des ganzen Containers seit seinem Start, samt zwischengespeicherten Dateien.
	$ram = [double]((& docker exec $Container cat /sys/fs/cgroup/memory.peak) | Select-Object -First 1) / 1MB
	cmd /c "docker logs --since $since $Container > `"$serverLog`" 2> `"$(Join-Path $temp "server_err.txt")`""
} else {
	# Das Konsolenprogramm startet das eigentliche als Unterprogramm; dessen höchster Bedarf an Arbeitsspeicher zählt.
	$inner = Get-CimInstance Win32_Process -Filter "ParentProcessId=$($server.Id)" | Where-Object { $_.Name -notlike "conhost*" } | Select-Object -First 1
	$ram = if ($inner) { (Get-Process -Id $inner.ProcessId).PeakWorkingSet64 / 1MB } else { 0 }
	if (-not $server.HasExited) { taskkill /PID $server.Id /T /F | Out-Null }  # nur den eigenen Testserver
}

$serverText = Get-Content $serverLog -Raw -Encoding UTF8
$stats = [regex]::Matches($serverText, "STATS: t=(\d+) spieler=(\d+) spitze_spieler=(\d+) bilder_s=(\d+) rechenzeit_ms=([\d.]+) spitze_ms=([\d.]+) speicher_mb=(\d+)")
$peakPlayers = 0; $worstAverage = 0.0; $worstPeak = 0.0; $joinAverage = 0.0; $fullWindows = 0
foreach ($line in $stats) {
	$peakPlayers = [Math]::Max($peakPlayers, [int]$line.Groups[3].Value)
	if ([int]$line.Groups[2].Value -eq 0) { continue }  # noch niemand da: Der Server lädt gerade die Welt
	if ([int]$line.Groups[2].Value -lt $Bots) {
		$joinAverage = [Math]::Max($joinAverage, [double]::Parse($line.Groups[5].Value, [Globalization.CultureInfo]::InvariantCulture))
		continue
	}
	$fullWindows++
	if ($fullWindows -eq 1) {
		# Im ersten vollen Abschnitt treten die letzten Bots noch bei (Welt und Rucksack werden verschickt).
		$joinAverage = [Math]::Max($joinAverage, [double]::Parse($line.Groups[5].Value, [Globalization.CultureInfo]::InvariantCulture))
	} else {
		$worstAverage = [Math]::Max($worstAverage, [double]::Parse($line.Groups[5].Value, [Globalization.CultureInfo]::InvariantCulture))
		$worstPeak = [Math]::Max($worstPeak, [double]::Parse($line.Groups[6].Value, [Globalization.CultureInfo]::InvariantCulture))
	}
}

$finished = 0; $requests = 0; $accepted = 0; $refused = 0; $chat = 0; $scriptErrors = 0; $lost = 0
for ($i = 1; $i -le $Bots; $i++) {
	$text = Get-Content (Join-Path $temp "bot$i.txt") -Raw -Encoding UTF8
	$err = Get-Content (Join-Path $temp "bot${i}_err.txt") -Raw -Encoding UTF8
	$m = [regex]::Match($text, "FERTIG anfragen=(\d+) ok=(\d+) abgelehnt=(\d+) chat_empfangen=(\d+)")
	if ($m.Success) {
		$finished++; $requests += [int]$m.Groups[1].Value; $accepted += [int]$m.Groups[2].Value
		$refused += [int]$m.Groups[3].Value; $chat += [int]$m.Groups[4].Value
	}
	if ($text -match "VERBINDUNG VERLOREN") { $lost++ }
	$scriptErrors += ([regex]::Matches("$text`n$err", "SCRIPT ERROR")).Count
}
$serverErrors = ([regex]::Matches($serverText + (Get-Content (Join-Path $temp "server_err.txt") -Raw -Encoding UTF8), "SCRIPT ERROR")).Count

Write-Output ("Server: Spitze {0} Spieler; Rechenzeit pro Bild mit allen Spielern: Durchschnitt bis {1:N2} ms, Einzelspitze {2:N1} ms; beim Beitreten bis {3:N2} ms; Arbeitsspeicher höchstens {4:N0} MB" -f $peakPlayers, $worstAverage, $worstPeak, $joinAverage, $ram)
Write-Output ("Bots: {0}/{1} fertig, {2} Aktionen ({3} angenommen, {4} abgelehnt), {5} Chatnachrichten empfangen" -f $finished, $Bots, $requests, $accepted, $refused, $chat)
$checks = [ordered]@{
	"Alle Bots fertig"               = $finished -eq $Bots
	"Keine Verbindung verloren"      = $lost -eq 0
	"Server hatte alle gleichzeitig" = $peakPlayers -ge $Bots
	"Server flüssig"                 = $fullWindows -ge 2 -and $worstAverage -lt $MaxAverageMs
	"Keine Skriptfehler (Bots)"      = $scriptErrors -eq 0
	"Keine Skriptfehler (Server)"    = $serverErrors -eq 0
	"Chat kommt an"                  = $chat -gt 0
}
$allOk = $true
foreach ($check in $checks.GetEnumerator()) {
	$mark = if ($check.Value) { "OK  " } else { "FEHLT"; $allOk = $false }
	Write-Output "$mark $($check.Key)"
}
if ($allOk) { Write-Output "LASTTEST BESTANDEN" } else { Write-Output "LASTTEST FEHLGESCHLAGEN – Protokolle in $temp"; exit 1 }
