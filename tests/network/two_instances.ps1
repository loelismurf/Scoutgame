# Netzwerk-Test mit zwei Programmen auf diesem Rechner (Block B, Woche 6).
#
#   .\tests\network\two_instances.ps1          ohne Fenster: prüft, ob sich Host und Client sehen
#   .\tests\network\two_instances.ps1 -Gui     zwei Spielfenster zum Ausprobieren (Host «Fuchs», Gast «Dachs»)
#
# Der Host speichert in einen eigenen Testordner (user://test_saves/net_host), nie in den echten Spielstand.
param(
	[switch]$Gui,
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe",
	[int]$Port = 24690
)

$project = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$hostArgs = @("--path", $project, "--", "--host=$Port", "--name=Fuchs", "--save-dir=user://test_saves/net_host")
$clientArgs = @("--path", $project, "--", "--join=127.0.0.1:$Port", "--name=Dachs")

if ($Gui) {
	Start-Process $Godot -ArgumentList (@("--position", "40,60", "--resolution", "900x560") + $hostArgs)
	Start-Sleep -Seconds 3
	Start-Process $Godot -ArgumentList (@("--position", "960,60", "--resolution", "900x560") + $clientArgs)
	return
}

$temp = Join-Path $env:TEMP "scoutgame_nettest"
New-Item -ItemType Directory -Force $temp | Out-Null
$hostLog = Join-Path $temp "host.txt"
$clientLog = Join-Path $temp "client.txt"
$common = @("--headless", "--max-fps", "60")
$hostProcess = Start-Process $Godot -ArgumentList ($common + @("--quit-after", "480") + $hostArgs) `
	-RedirectStandardOutput $hostLog -NoNewWindow -PassThru
Start-Sleep -Seconds 2
$clientProcess = Start-Process $Godot -ArgumentList ($common + @("--quit-after", "300") + $clientArgs) `
	-RedirectStandardOutput $clientLog -NoNewWindow -PassThru
$clientProcess.WaitForExit()
$hostProcess.WaitForExit()

$hostText = Get-Content $hostLog -Raw -Encoding UTF8
$clientText = Get-Content $clientLog -Raw -Encoding UTF8
$checks = [ordered]@{
	"Client ist beigetreten"   = $clientText -match "Beigetreten als «Dachs»"
	"Client sieht den Host"    = $clientText -match "«Dachs» sieht «Fuchs»"
	"Server sieht den Client"  = $hostText -match "Server sieht «Dachs»"
	"Server meldet Abschied"   = $hostText -match "Dachs ist gegangen"
}
$allOk = $true
foreach ($check in $checks.GetEnumerator()) {
	$mark = if ($check.Value) { "OK  " } else { "FEHLT"; $allOk = $false }
	Write-Output "$mark $($check.Key)"
}
if ($allOk) { Write-Output "NETZWERK-TEST BESTANDEN" } else { Write-Output "NETZWERK-TEST FEHLGESCHLAGEN – Protokolle in $temp"; exit 1 }
