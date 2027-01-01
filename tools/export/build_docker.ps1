# Baut den Ordner fürs NAS: Spielserver, eCamp und Datenbank als Docker-Abbilder samt Startdateien.
#
#   .\tools\export\build_docker.ps1                 alles nach builds\nas (erstes Mal, oder wenn sich eCamp oder die Brücke geändert hat)
#   .\tools\export\build_docker.ps1 -OnlyGame       nur den Spielserver neu (nach jeder Änderung am Spiel)
#   .\tools\export\build_docker.ps1 -Out "E:\nas"
#
# Docker Desktop muss laufen. Das NAS braucht ein x86-Prozessor (Intel/AMD); für ARM fehlt eine eigene Fassung.
# Die Datei .env mit den Geheimnissen entsteht nur einmal und wird nie überschrieben: Mit neuen Geheimnissen käme eCamp nicht mehr an
# seine alten Daten. Anleitung: documentation/multiplayer/nas.md
param(
	[string]$Out = "",
	[switch]$OnlyGame,
	[string]$Godot = "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe",
	# Klon von eCamp. Nur nötig, wenn das Abbild «scoutgame-ecamp-api:devel» auf diesem Computer noch fehlt.
	[string]$EcampSource = ""
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$nas = Join-Path $root "server\nas"
if (-not $Out) { $Out = Join-Path $root "builds\nas" }
$images = Join-Path $Out "abbilder"
New-Item -ItemType Directory -Force $images | Out-Null
$Out = (Resolve-Path $Out).Path
$images = (Resolve-Path $images).Path
$ecampApi = "scoutgame-ecamp-api:devel"
$started = Get-Date

function Invoke-Docker {
	& docker @args
	if ($LASTEXITCODE -ne 0) { throw "docker $($args[0]) ist misslungen." }
}

# Ein Abbild in eine Datei schreiben. Zusammengepackt ist sie etwa ein Drittel so gross; «docker load» liest sie direkt.
function Save-Images([string]$Name, [string[]]$Tags) {
	$tar = Join-Path $images "$Name.tar"
	Invoke-Docker save -o $tar @Tags
	$from = [IO.File]::OpenRead($tar)
	$to = New-Object IO.Compression.GZipStream ([IO.File]::Create("$tar.gz")), ([IO.Compression.CompressionLevel]::Fastest)
	try { $from.CopyTo($to, 4MB) } finally { $to.Dispose(); $from.Dispose() }
	Remove-Item $tar
}

# Dateien für Linux: Zeilenenden LF, ohne BOM.
function Write-LinuxFile([string]$Path, [string]$Text) {
	[IO.File]::WriteAllText($Path, $Text.Replace("`r`n", "`n"), (New-Object Text.UTF8Encoding $false))
}

& docker info --format "{{.ServerVersion}}" | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Docker läuft nicht. Bitte Docker Desktop starten." }

# 1. Spielserver
Write-Host "Baue den Spielserver für Linux …"
$work = Join-Path ([IO.Path]::GetTempPath()) "scoutgame_docker"
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
$program = Join-Path $work "spiel\programm"
New-Item -ItemType Directory -Force $program | Out-Null
. (Join-Path $PSScriptRoot "godot_export.ps1")
Invoke-GodotExport $Godot $root "Server Linux" (Join-Path $program "ScoutgameServer")
Copy-Item (Join-Path $root "THIRD_PARTY_LICENSES.md") $program
# Steht beim Start im Protokoll. So sieht man, ob auf dem NAS schon die neue Fassung läuft. «+» = mit Änderungen, die noch nicht committet sind.
$commit = (& git -C $root describe --always --dirty=+ --exclude=*) -join ""
Write-LinuxFile (Join-Path $program "gebaut.txt") ("{0} aus {1}`n" -f (Get-Date -Format "yyyy-MM-dd HH:mm"), $commit)
Write-LinuxFile (Join-Path $work "spiel\start.sh") (Get-Content (Join-Path $nas "image\start.sh") -Raw -Encoding UTF8)
Invoke-Docker build -q -t scoutgame-server:latest -f (Join-Path $nas "image\spiel.Dockerfile") (Join-Path $work "spiel")
Save-Images "spiel" @("scoutgame-server:latest")

# 2. eCamp und Datenbank
if (-not $OnlyGame) {
	Write-Host "Baue eCamp mit der Brücke …"
	if (-not (& docker images -q $ecampApi)) {
		if (-not $EcampSource) { throw "Das Abbild $ecampApi fehlt. Bitte mit -EcampSource den Ordner des eCamp-Klons angeben." }
		Invoke-Docker build -t $ecampApi --target frankenphp_prod (Join-Path $EcampSource "api")
	}
	$ecamp = Join-Path $work "ecamp"
	New-Item -ItemType Directory -Force (Join-Path $ecamp "ecamp"), (Join-Path $ecamp "camp-bridge") | Out-Null
	foreach ($file in "ecamp\setup.sh", "camp-bridge\bridge.php") {
		Write-LinuxFile (Join-Path $ecamp $file) (Get-Content (Join-Path $root "server\$file") -Raw -Encoding UTF8)
	}
	Invoke-Docker build -q -t scoutgame-ecamp:latest --build-arg "ECAMP_API=$ecampApi" -f (Join-Path $nas "image\ecamp.Dockerfile") $ecamp
	if (-not (& docker images -q postgres:18-alpine)) { Invoke-Docker pull postgres:18-alpine }
	Save-Images "ecamp" @("scoutgame-ecamp:latest", "postgres:18-alpine")
}
Remove-Item $work -Recurse -Force

# 3. Startdateien und einmalig die Geheimnisse
foreach ($file in "docker-compose.yml", "starten.sh", "LIESMICH.txt") {
	Write-LinuxFile (Join-Path $Out $file) (Get-Content (Join-Path $nas "ordner\$file") -Raw -Encoding UTF8)
}
$settings = Join-Path $Out ".env"
if (-not (Test-Path $settings)) {
	$random = [Security.Cryptography.RandomNumberGenerator]::Create()
	$lines = foreach ($line in Get-Content (Join-Path $nas "ordner\env.vorlage") -Encoding UTF8) {
		$bytes = New-Object byte[] 24
		$random.GetBytes($bytes)
		$line.Replace("bitte-aendern", (($bytes | ForEach-Object { $_.ToString("x2") }) -join ""))
	}
	Write-LinuxFile $settings (($lines -join "`n") + "`n")
	Write-Host "Neue Datei .env mit eigenen Geheimnissen angelegt."
}

Get-ChildItem $images | ForEach-Object { Write-Host ("  {0}: {1:n0} MB" -f $_.Name, ($_.Length / 1MB)) }
Write-Host ("Fertig nach {0:n0} s: {1}. Wie es aufs NAS kommt, steht in LIESMICH.txt." -f ((Get-Date) - $started).TotalSeconds, $Out)
