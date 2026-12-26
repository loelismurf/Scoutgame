# Dauerbetrieb mit echten Programmen: Server abschiessen → startet neu; Kopie aufs zweite Gerät; sauber beenden;
# belegter Port → gibt nach wenigen Versuchen auf statt endlos weiterzumachen. Rund eine Minute, alles in %TEMP%.
param([string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe", [int]$Port = 24720)

$server = (Resolve-Path (Join-Path $PSScriptRoot "..\..\server")).Path
$temp = Join-Path $env:TEMP ("scoutgame_dauer_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
New-Item -ItemType Directory -Force $temp | Out-Null
$oldAppData = $env:APPDATA
$env:APPDATA = $temp
$save = Join-Path $temp "mein server"; $copy = Join-Path $temp "zweites geraet"
$diary = Join-Path $save "logs\dauerbetrieb.txt"
function Read-Diary { if (Test-Path $diary) { "" + (Get-Content $diary -Raw -Encoding UTF8) } else { "" } }
function Wait-Until([scriptblock]$Condition, [int]$Seconds) {
	$end = (Get-Date).AddSeconds($Seconds)
	while ((Get-Date) -lt $end) { if (& $Condition) { return $true }; Start-Sleep -Milliseconds 200 }
	return $false
}
function Start-Watcher([string]$Dir, [string]$Log, [string[]]$More) {
	Start-Process powershell -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $temp $Log) -ArgumentList (@("-NoProfile",
		"-ExecutionPolicy", "Bypass", "-File", "`"$server\run_server.ps1`"", "-Godot", "`"$Godot`"", "-Port", $Port, "-NoEcamp",
		"-SaveDir", "`"$Dir`"") + $More)
}
$checks = [ordered]@{}
$watcher = $null; $second = $null
try {
	$watcher = Start-Watcher $save "watcher.txt" @("-BackupCopy", "`"$copy`"")
	$null = $watcher.Handle
	$checks["Server läuft"] = Wait-Until { Test-Path (Join-Path $save "running.txt") } 40
	$checks["Zweite Kopie liegt da"] = Wait-Until { Test-Path (Join-Path $copy "aktuell\world.json") } 20
	# Zweiter Server auf demselben Port: soll aufgeben.
	$second = Start-Watcher (Join-Path $temp "belegt") "second.txt" @("-MaxQuickCrashes", "2")
	$null = $second.Handle
	$checks["Belegter Port: gibt auf"] = $second.WaitForExit(40000) -and $second.ExitCode -eq 1
	# Nur das Kind dieses Tests abschiessen.
	$child = Get-CimInstance Win32_Process -Filter "ParentProcessId=$($watcher.Id)" | Where-Object { $_.Name -like "Godot*" } | Select-Object -First 1
	Remove-Item (Join-Path $save "running.txt")
	# Jemand hat das Tagebuch gerade offen (gesperrt): Der Wächter muss trotzdem neu starten.
	$reader = [System.IO.File]::Open($diary, "Open", "Read", "None")
	taskkill /PID $child.ProcessId /T /F | Out-Null
	Start-Sleep -Milliseconds 5500
	$reader.Close()
	$checks["Nach dem Absturz neu gestartet"] = (Wait-Until { ([regex]::Matches((Read-Diary), "Server gestartet")).Count -eq 2 } 30) `
		-and (Wait-Until { Test-Path (Join-Path $save "running.txt") } 40)
	& "$server\stop_server.ps1" -SaveDir $save | Out-Null
	$checks["Sauber beendet"] = $watcher.WaitForExit(20000) -and $watcher.ExitCode -eq 0 -and (Read-Diary) -match "sauber beendet"
}
catch { Write-Output "ABBRUCH: $_" }
finally {
	foreach ($process in $watcher, $second) { if ($null -ne $process -and -not $process.HasExited) { taskkill /PID $process.Id /T /F | Out-Null } }
	$env:APPDATA = $oldAppData
}
$allOk = $checks.Count -eq 5
foreach ($check in $checks.GetEnumerator()) {
	$mark = if ($check.Value) { "OK  " } else { "FEHLT"; $allOk = $false }
	Write-Output "$mark $($check.Key)"
}
if ($allOk) { Write-Output "DAUERBETRIEB-TEST BESTANDEN" } else { Write-Output "DAUERBETRIEB-TEST FEHLGESCHLAGEN – Protokolle in $temp"; exit 1 }
