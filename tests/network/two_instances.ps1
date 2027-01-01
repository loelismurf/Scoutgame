# Netzwerk-Test mit zwei Programmen auf diesem Rechner (Block B, Wochen 6–7).
#
#   .\tests\network\two_instances.ps1          ohne Fenster: Host + Probe-Client (tests/network/client_probe.gd)
#                                              sehen sich, Client sammelt ehrlich, Schummeln wird abgewiesen
#   .\tests\network\two_instances.ps1 -Gui     zwei Spielfenster zum Ausprobieren (Host «Fuchs», Gast «Dachs»)
#
# Der Host speichert in einen eigenen Testordner (user://test_saves/net_host), nie in den echten Spielstand.
param(
	[switch]$Gui,
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe",
	[int]$Port = 24690
)

# Anführungszeichen: Der Projektpfad kann Leerzeichen enthalten, Start-Process setzt selbst keine.
$project = '"{0}"' -f (Resolve-Path (Join-Path $PSScriptRoot "..\.."))
$hostArgs = @("--path", $project, "--", "--host=$Port", "--invite-code=FUCHS234", "--name=Fuchs", "--save-dir=user://test_saves/net_host")
$clientArgs = @("--path", $project, "--", "--join=127.0.0.1:$Port", "--invite=fuch-s234", "--name=Dachs", "--password=nur fuer den Test", "--profile=netztest_gui")
$probeArgs = @("--path", $project, "res://tests/network/client_probe.tscn", "--", "--join=127.0.0.1:$Port")
# Der Host hat bei jedem Lauf einen neuen Spielstand, also braucht das neue Konto den Code.
$invite = @("--invite=fuch-s234", "--probe-profile=lauf")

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
# Eigener, bei jedem Lauf neuer Spielstand: sonst sind Brennnesseln und Steine vom letzten Lauf noch leer.
$saveDir = (Join-Path $temp ("save_" + (Get-Date -Format "yyyyMMdd_HHmmss"))).Replace("\", "/")
$hostArgs = $hostArgs -replace "^--save-dir=.*", "--save-dir=$saveDir"
$common = @("--headless", "--max-fps", "60")
# Der Test braucht keinen Lagerplaner: «--no-ecamp» verhindert, dass der Host Docker-Dienste (neu) startet.
$hostProcess = Start-Process $Godot -ArgumentList ($common + @("--quit-after", "4800") + $hostArgs + @("--no-ecamp")) `
	-RedirectStandardOutput $hostLog -NoNewWindow -PassThru
Start-Sleep -Seconds 2
$clientProcess = Start-Process $Godot -ArgumentList ($common + $probeArgs + $invite) `
	-RedirectStandardOutput $clientLog -NoNewWindow -PassThru
# Ein neueres Spiel als der Host: Es darf mitspielen, und was der Host nicht kennt, lehnt er ab.
$newerLog = Join-Path $temp "newer_version.txt"
$newerProcess = Start-Process $Godot -ArgumentList ($common + $probeArgs + @("--as-newer", "--invite=fuch-s234")) `
	-RedirectStandardOutput $newerLog -NoNewWindow -PassThru
# Gleichzeitig versucht es jemand mit einem älteren Spiel, dem etwas fehlt: Er muss sofort eine verständliche Meldung bekommen.
$oldLog = Join-Path $temp "old_version.txt"
$oldProcess = Start-Process $Godot -ArgumentList ($common + $probeArgs + @("--as-version=0.0.1")) `
	-RedirectStandardOutput $oldLog -NoNewWindow -PassThru
# Und jemand mit falschem Einladungscode.
$strangerLog = Join-Path $temp "stranger.txt"
$strangerProcess = Start-Process $Godot -ArgumentList ($common + $probeArgs + @("--invite=falsch22", "--probe-name=Igel", "--probe-profile=fremd")) `
	-RedirectStandardOutput $strangerLog -NoNewWindow -PassThru
$oldProcess.WaitForExit()
$strangerProcess.WaitForExit()
$newerProcess.WaitForExit()
# Dieselbe Person auf zwei Geräten (erst jetzt, sonst laden zu viele Programme gleichzeitig): Das zweite meldet sich an, während das erste noch spielt, und übernimmt.
$deviceLogs = @((Join-Path $temp "device1.txt"), (Join-Path $temp "device2.txt"))
$deviceArgs = @("--stay", "--invite=fuch-s234", "--probe-name=Hase")
$device1 = Start-Process $Godot -ArgumentList ($common + $probeArgs + $deviceArgs + @("--probe-profile=geraet1")) `
	-RedirectStandardOutput $deviceLogs[0] -NoNewWindow -PassThru
# Ein neuer PC, auf dem das Spiel gleich nach dem Hereinkommen 12 s stillsteht: Der Server muss warten, bis er fertig geladen hat.
$frozenLog = Join-Path $temp "frozen.txt"
$frozenProcess = Start-Process $Godot -ArgumentList ($common + $probeArgs + @("--freeze", "--invite=fuch-s234", "--probe-name=Schnecke", "--probe-profile=langsam")) `
	-RedirectStandardOutput $frozenLog -NoNewWindow -PassThru
$latest = (Get-Date).AddSeconds(25)
# [string]: Aus einer noch leeren Datei kommt sonst «nichts», und die Schleife wäre gleich zu Ende.
while ((Get-Date) -lt $latest -and [string](Get-Content $deviceLogs[0] -Raw -Encoding UTF8) -notmatch "Beigetreten als") { Start-Sleep -Milliseconds 300 }
Start-Sleep -Seconds 1
$device2 = Start-Process $Godot -ArgumentList ($common + $probeArgs + $deviceArgs + @("--probe-profile=geraet2")) `
	-RedirectStandardOutput $deviceLogs[1] -NoNewWindow -PassThru
$device1.WaitForExit()
$device2.WaitForExit()
$frozenProcess.WaitForExit()
$clientProcess.WaitForExit()
$hostProcess.WaitForExit()  # Host beendet sich nach ~80 s selbst (und speichert dabei)

$hostText = Get-Content $hostLog -Raw -Encoding UTF8
$clientText = Get-Content $clientLog -Raw -Encoding UTF8
$strangerText = Get-Content $strangerLog -Raw -Encoding UTF8
$oldText = Get-Content $oldLog -Raw -Encoding UTF8
$newerText = Get-Content $newerLog -Raw -Encoding UTF8
$frozenText = Get-Content $frozenLog -Raw -Encoding UTF8
$device1Text = Get-Content $deviceLogs[0] -Raw -Encoding UTF8
$device2Text = Get-Content $deviceLogs[1] -Raw -Encoding UTF8
$checks = [ordered]@{
	"Alte Version: Meldung"    = $oldText -match "PROBE: Getrennt – Der Server läuft mit Version .+, du hast 0\.0\.1"
	"Alte Version: kein Konto" = $oldText -notmatch "Beigetreten als"
	"Neuere Version: dabei"    = $newerText -match "Beigetreten als" -and $newerText -match "älteren Stand als dein Spiel"
	"Neuere Version: Unbekanntes abgelehnt" = $newerText -match "PROBE: Unbekanntes Rezept abgelehnt" -and $newerText -match "PROBE: FERTIG"
	"Protokoll: Unterschiede beim Gast"   = $newerText -match "nur hier \(1\): erfunden\.gd:_neu\[2\]" -and $oldText -match "nur beim Server \(1\): "
	"Protokoll: Unterschiede beim Server" = $hostText -match "nur beim Gast \(1\): erfunden\.gd:_neu\[2\]" -and $hostText -match "nur hier \(1\): "
	"Falscher Code: Meldung"   = $strangerText -match "PROBE: Getrennt – Dieser Einladungscode stimmt nicht"
	"Falscher Code: kein Konto" = $strangerText -notmatch "Beigetreten als"
	"Erstes Gerät ist drin"     = $device1Text -match "Beigetreten als «Hase»"
	"Zweites Gerät übernimmt"   = $device2Text -match "Beigetreten als «Hase»"
	"Erstes Gerät: Meldung"    = $device1Text -match "PROBE: Getrennt – Du spielst jetzt auf einem anderen Gerät weiter"
	"Nur ein Konto dafür"      = ([regex]::Matches($hostText, "Neues Konto «Hase»")).Count -eq 1
	"Langes Laden: nicht getrennt" = $frozenText -match "PROBE: Das Programm steht still" -and $frozenText -match "PROBE: FERTIG" -and $frozenText -notmatch "Getrennt"
	"Langes Laden: Server wartet"  = $hostText -match "Server sieht «Schnecke»"
	"Client ist beigetreten"   = $clientText -match "Beigetreten als «Dachs»"
	"Client sieht den Host"    = $clientText -match "«Dachs» sieht «Fuchs»"
	"Server sieht den Client"  = $hostText -match "Server sieht «Dachs»"
	"Aussehen beim Server"     = $hostText -match "Aussehen von «Dachs» erhalten \(Frisur dutt\)"
	"Aussehen des Hosts"       = $clientText -match "Aussehen von «Fuchs» erhalten"
	"Rucksack vom Server"      = $clientText -match "Client: Zustand vom Server erhalten"
	"Welt vom Server"          = $clientText -match "WorldSync: Welt vom Server erhalten"
	"Land vom Server"          = $clientText -match "PROBE: Land wie auf dem Server"
	"Ehrlich gesammelt"        = $clientText -match "PROBE: Ehrlich gesammelt – Fasern (\d+) → (?!\1\.)\d+"
	"Stein abgeklopft"         = $clientText -match "PROBE: Stein abgeklopft – Steine: 2"
	"Streich: jemand kommt"    = $clientText -match "PROBE: Jemand kommt heraus – «[^»]+», \d\.\d m"
	"Streich: erwischt"        = $clientText -match "PROBE: Beim Streich erwischt"
	"Schummeln abgewiesen"     = $clientText -match "PROBE: Schummeln abgewiesen"
	"Probe fertig"             = $clientText -match "PROBE: FERTIG"
	"Server meldet Abschied"   = $hostText -match "Dachs ist gegangen"
}
$allOk = $true
foreach ($check in $checks.GetEnumerator()) {
	$mark = if ($check.Value) { "OK  " } else { "FEHLT"; $allOk = $false }
	Write-Output "$mark $($check.Key)"
}
if ($allOk) { Write-Output "NETZWERK-TEST BESTANDEN" } else { Write-Output "NETZWERK-TEST FEHLGESCHLAGEN – Protokolle in $temp"; exit 1 }
