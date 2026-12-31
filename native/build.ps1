# Baut den Rechenkern neu: native/src/*.cpp → native/bin/scoutcore.windows.x86_64.dll. Dauert wenige Sekunden.
#
#   .\native\build.ps1
#
# Für Linux (Server auf dem NAS) danach auch native/linux.Dockerfile bauen.
# Braucht die C++-Werkzeuge von Visual Studio (Arbeitslast «Desktopentwicklung mit C++»). Godot und das Spiel müssen geschlossen
# sein, sonst ist die alte Datei gesperrt.
$ErrorActionPreference = "Stop"
$where = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (-not (Test-Path $where)) { throw "Visual Studio mit C++-Werkzeugen fehlt." }
$studio = & $where -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $studio) { throw "In Visual Studio fehlt die Arbeitslast «Desktopentwicklung mit C++»." }

$source = Join-Path $PSScriptRoot "src"
$target = Join-Path $PSScriptRoot "bin\scoutcore.windows.x86_64.dll"
$temp = Join-Path $env:TEMP "scoutcore_build"
New-Item -ItemType Directory -Force $temp, (Split-Path $target) | Out-Null

# /fp:precise: Kommazahlen genau wie in GDScript, sonst passen die beiden Rechnungen nicht mehr zusammen.
# /MT: Die Datei braucht nichts, was auf einem anderen Windows fehlen könnte.
$options = "/nologo /LD /O2 /MT /EHsc /std:c++17 /fp:precise /W3 /utf-8 /DNDEBUG"
$command = "`"$studio\VC\Auxiliary\Build\vcvars64.bat`" >nul 2>nul && cl $options `"$source\land.cpp`" `"$source\godot_bridge.cpp`" /Fo`"$temp\\`" /link /NOLOGO /Brepro /IMPLIB:`"$temp\scoutcore.lib`" /OUT:`"$target`""
$script = Join-Path $temp "build.cmd"
Set-Content $script "@echo off`r`n$command" -Encoding Default
& cmd /c $script
if ($LASTEXITCODE -ne 0) { throw "Der Bau ist fehlgeschlagen." }
Write-Output ("Fertig: {0} ({1} KB)" -f $target, [math]::Round((Get-Item $target).Length / 1KB))
