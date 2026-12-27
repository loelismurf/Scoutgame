# Alle GUT-Tests, der Rauchtest und der Test zu «Spiel verlassen», in mehreren Programmen gleichzeitig (rund 3 Minuten).
#
#   .\tests\run_all.ps1            fünf Teile und der Rauchtest
#   .\tests\run_all.ps1 -Parts 3   weniger gleichzeitig (schwächerer Computer)
#
# Jeder Teil bekommt einen eigenen, leeren Benutzerordner (APPDATA). So stören sich die Teile nicht, und das echte Profil
# und die echten Spielstände in user:// bleiben unberührt. Netzwerk- und Absturz-Test: tests/network/.
param(
	[int]$Parts = 5,
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe"
)

$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$project = '"{0}"' -f $root
$temp = Join-Path $env:TEMP ("scoutgame_tests_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
New-Item -ItemType Directory -Force $temp | Out-Null

# Grosse Testdateien dauern meist am längsten: der Grösse nach reihum verteilen.
$files = Get-ChildItem (Join-Path $root "tests\unit\test_*.gd"), (Join-Path $root "tests\integration\test_*.gd") | Sort-Object Length -Descending
$groups = @{}
for ($i = 0; $i -lt $files.Count; $i++) {
	$groups[$i % $Parts] += @("res://tests/$($files[$i].Directory.Name)/$($files[$i].Name)")
}
$expected = ($files | Select-String -Pattern "^func test_").Count

function Start-Part([string]$Name, [string[]]$Arguments) {
	$appData = Join-Path $temp "appdata_$Name"
	New-Item -ItemType Directory -Force $appData | Out-Null
	$before = $env:APPDATA
	$env:APPDATA = $appData
	try {
		$process = Start-Process $Godot -ArgumentList (@("--headless", "--path", $project) + $Arguments) -NoNewWindow -PassThru `
			-RedirectStandardOutput (Join-Path $temp "$Name.txt") -RedirectStandardError (Join-Path $temp "$Name.err.txt")
		$null = $process.Handle  # sonst fehlt später der Rückgabewert
		return $process
	} finally { $env:APPDATA = $before }
}

$processes = @()
foreach ($index in 0..($Parts - 1)) {
	$processes += Start-Part "teil$index" @("-s", "addons/gut/gut_cmdln.gd", "-gconfig=", "-gtest=$($groups[$index] -join ',')", "-gexit")
}
$processes += Start-Part "rauchtest" @("res://tests/smoke_test.tscn")
$processes += Start-Part "verlassen" @("res://tests/leave_probe.tscn", "--", "--no-ecamp")
$processes | ForEach-Object { $_.WaitForExit() }

$passed = 0
$allOk = $true
foreach ($index in 0..($Parts - 1)) {
	$text = Get-Content (Join-Path $temp "teil$index.txt") -Raw -Encoding UTF8
	if ($text -match "Passing Tests\s+(\d+)") { $passed += [int]$Matches[1] }
	$text -split "`n" | Select-String -Pattern "\[Failed\]|SCRIPT ERROR|Parse Error" -Context 1, 3 | ForEach-Object { Write-Output "teil${index}: $_"; $allOk = $false }
}
$smoke = (Get-Content (Join-Path $temp "rauchtest.txt") -Raw -Encoding UTF8) -match "ALLE TESTS BESTANDEN"
Write-Output "GUT: $passed von $expected bestanden"
Write-Output ("Rauchtest: " + $(if ($smoke) { "bestanden" } else { "FEHLGESCHLAGEN" }))
$leave = (Get-Content (Join-Path $temp "verlassen.txt") -Raw -Encoding UTF8) -match "VERLASSEN-TEST BESTANDEN"
Write-Output ("Spiel verlassen: " + $(if ($leave) { "bestanden" } else { "FEHLGESCHLAGEN" }))
# Ein abgebrochener Teil meldet keine Fehler, darum zählt auch die Anzahl.
if ($allOk -and $smoke -and $leave -and $passed -eq $expected) {
	Write-Output "ALLES BESTANDEN"
	Remove-Item -Recurse -Force $temp
} else { Write-Output "NICHT BESTANDEN - Protokolle in $temp"; exit 1 }
