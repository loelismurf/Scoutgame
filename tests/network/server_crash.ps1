# Härtetest für die Daten auf dem Server, mit echten Programmen:
#   1. reiner Server + Mitspieler, der etwas sammelt
#   2. Server mitten im Spiel abschiessen (kein sauberes Beenden)
# Danach zwei Teile, die gleichzeitig laufen (zusammen rund eine Minute):
#   absturz  Weltdatei und Kontendatei beschädigen, Server neu starten: Der Mitspieler kommt mit demselben Konto
#            herein und hat seine Fasern noch. Dann Sicherung zurückspielen: nicht bei laufendem Server, sonst schon.
#   umzug    Server mit anderem Ordner und anderer Adresse (Port) starten: Der Mitspieler behält sein Konto.
#
#   .\tests\network\server_crash.ps1                 beide Teile
#   .\tests\network\server_crash.ps1 -Part umzug     nur einer
#
# Alles liegt in einem eigenen Ordner unter %TEMP% (auch user://), nie im echten Spielstand.
param(
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe",
	[int]$Port = 24695,
	[ValidateSet("beide", "absturz", "umzug")][string]$Part = "beide"
)

if ($Part -eq "beide") {
	$script = $PSCommandPath
	$jobs = @(@("absturz", $Port), @("umzug", ($Port + 10))) | ForEach-Object {
		Start-Job -ArgumentList $script, $Godot, $_[1], $_[0] -ScriptBlock {
			param($script, $godot, $port, $part)
			powershell -NoProfile -ExecutionPolicy Bypass -File $script -Godot $godot -Port $port -Part $part
		}
	}
	$output = $jobs | Wait-Job | Receive-Job
	$jobs | Remove-Job
	$output
	$passed = @($output | Where-Object { $_ -match "^TEIL .* BESTANDEN$" }).Count
	if ($passed -eq 2) { Write-Output "ABSTURZ-TEST BESTANDEN"; exit 0 }
	Write-Output "ABSTURZ-TEST FEHLGESCHLAGEN"
	exit 1
}

$ErrorActionPreference = "Stop"
$expectedChecks = if ($Part -eq "umzug") { 3 } else { 8 }
$project = '"{0}"' -f (Resolve-Path (Join-Path $PSScriptRoot "..\.."))
$temp = Join-Path $env:TEMP ("scoutgame_crash_" + $Part + "_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
New-Item -ItemType Directory -Force $temp | Out-Null
$oldAppData = $env:APPDATA
$env:APPDATA = $temp
$save = (Join-Path $temp "save").Replace("\", "/")
$common = @("--headless", "--max-fps", "60", "--path", $project)

function Start-GameServer([string]$Log) {
	Start-Process $Godot -ArgumentList ($common + @("--", "--server=$Port", "--open", "--no-ecamp", "--save-dir=$save")) `
		-RedirectStandardOutput $Log -RedirectStandardError "$Log.err" -NoNewWindow -PassThru
}
function Start-Probe([string]$Log) {
	Start-Process $Godot -ArgumentList ($common + @("res://tests/network/client_probe.tscn", "--", "--join=127.0.0.1:$Port")) `
		-RedirectStandardOutput $Log -RedirectStandardError "$Log.err" -NoNewWindow -PassThru
}
function Read-Log([string]$Log) { if (Test-Path $Log) { "" + (Get-Content $Log -Raw -Encoding UTF8) } else { "" } }
function Wait-Text([string]$Log, [string]$Pattern, [int]$Seconds) {
	$end = (Get-Date).AddSeconds($Seconds)
	while ((Get-Date) -lt $end) {
		if ((Read-Log $Log) -match $Pattern) { return $true }
		Start-Sleep -Milliseconds 100
	}
	return $false
}
# Nur das selbst gestartete Programm samt Unterprogramm (die console.exe startet das eigentliche Godot).
function Stop-Hard($Process) { if (-not $Process.HasExited) { taskkill /PID $Process.Id /T /F | Out-Null } }
function Invoke-SaveCommand([string]$Command, [string]$Log) {
	$run = Start-Process $Godot -ArgumentList ($common + @("--", $Command, "--save-dir=$save")) `
		-RedirectStandardOutput $Log -RedirectStandardError "$Log.err" -NoNewWindow -PassThru
	$null = $run.Handle
	$run.WaitForExit()
	return $run.ExitCode
}

$checks = [ordered]@{}
$server = $null; $probe = $null
try {
	$server = Start-GameServer "$temp\server1.txt"
	$null = Wait-Text "$temp\server1.txt" "Server läuft" 40
	$probe = Start-Probe "$temp\probe1.txt"
	$checks["Mitspieler hat gesammelt"] = Wait-Text "$temp\probe1.txt" "Ehrlich gesammelt" 60
	Stop-Hard $server
	Stop-Hard $probe
	$fibers = if ((Read-Log "$temp\probe1.txt") -match "Fasern \d+ → (\d+)") { $Matches[1] } else { "?" }

	if ($Part -eq "umzug") {
		Stop-Hard $server
		$Port += 1  # gleiche Wirkung wie eine neue IP-Adresse: Für das Profil ist es eine andere Adresse
		Start-Sleep -Milliseconds 500
		$moved = (Join-Path $temp "umgezogen").Replace("\", "/")
		Move-Item $save $moved
		$save = $moved
		$server = Start-GameServer "$temp\server_moved.txt"
		$null = Wait-Text "$temp\server_moved.txt" "Server läuft" 40
		$probe = Start-Probe "$temp\probe_moved.txt"
		$null = Wait-Text "$temp\probe_moved.txt" "Ehrlich gesammelt" 60
		$checks["Nach dem Umzug noch alles da ($fibers)"] = (Read-Log "$temp\probe_moved.txt") -match "Fasern $fibers →"
		Stop-Hard $probe
		$accounts = (Get-Content (Join-Path $save "accounts.json") -Raw -Encoding UTF8 | ConvertFrom-Json).accounts
		$checks["Nach dem Umzug dasselbe Konto"] = @($accounts.PSObject.Properties).Count -eq 1
	}
	else {
		foreach ($name in "world.json", "accounts.json") {
			$file = Join-Path $save $name
			$bytes = [IO.File]::ReadAllBytes($file)
			[IO.File]::WriteAllBytes($file, $bytes[0..([int]($bytes.Length / 2))])
		}

		$server = Start-GameServer "$temp\server2.txt"
		$null = Wait-Text "$temp\server2.txt" "Server läuft" 40
		$checks["Weltdatei gerettet"] = Wait-Text "$temp\server2.txt" "world.json gerettet" 40
		$checks["Kontendatei gerettet"] = (Read-Log "$temp\server2.txt") -match "accounts.json gerettet"
		$probe = Start-Probe "$temp\probe2.txt"
		$null = Wait-Text "$temp\probe2.txt" "Ehrlich gesammelt" 60
		$checks["Fasern sind noch da ($fibers)"] = (Read-Log "$temp\probe2.txt") -match "Fasern $fibers →"
		Stop-Hard $probe
		$accounts = (Get-Content (Join-Path $save "accounts.json") -Raw -Encoding UTF8 | ConvertFrom-Json).accounts
		$checks["Kein zweites Konto"] = @($accounts.PSObject.Properties).Count -eq 1

		$day = (Get-ChildItem (Join-Path $save "backups") -Directory | Select-Object -Last 1).Name
		$checks["Zurückspielen bei laufendem Server verweigert"] = (Invoke-SaveCommand "--restore=$day" "$temp\restore1.txt") -eq 1
		Stop-Hard $server
		Remove-Item (Join-Path $save "running.txt")  # statt zwei Minuten zu warten
		$checks["Sicherung zurückgespielt"] = (Invoke-SaveCommand "--restore=$day" "$temp\restore2.txt") -eq 0
		$server = Start-GameServer "$temp\server3.txt"
		$null = Wait-Text "$temp\server3.txt" "Server läuft" 40
		$probe = Start-Probe "$temp\probe3.txt"
		$checks["Beitreten nach dem Zurückspielen"] = Wait-Text "$temp\probe3.txt" "Ehrlich gesammelt" 60
	}
}
catch { Write-Output "ABBRUCH: $_" }
finally {
	foreach ($process in $server, $probe) { if ($null -ne $process) { Stop-Hard $process } }
	$env:APPDATA = $oldAppData
}

$allOk = $checks.Count -eq $expectedChecks  # weniger: Der Test ist unterwegs abgebrochen
foreach ($check in $checks.GetEnumerator()) {
	$mark = if ($check.Value) { "OK  " } else { "FEHLT"; $allOk = $false }
	Write-Output "$mark $($check.Key)"
}
if ($allOk) { Write-Output "TEIL $Part BESTANDEN" } else { Write-Output "TEIL $Part FEHLGESCHLAGEN – Protokolle in $temp"; exit 1 }
