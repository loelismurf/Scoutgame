# Baut Modelle mit Blender: führt die Skripte tools/blender/<bereich>/make_<name>.py aus.
# Läuft mit dem normalen Python (nicht in Blender) und startet Blender ohne Fenster.
#
#   python tools/blender/build_models.py                  alle Modelle
#   python tools/blender/build_models.py tree birch       nur Skripte, deren Name «tree» oder «birch» enthält
#   python tools/blender/build_models.py --import ...     danach Godot die neuen .glb importieren lassen
#
# Pfade zu Blender und Godot: Umgebungsvariablen SCOUTGAME_BLENDER und SCOUTGAME_GODOT, sonst die Standardpfade
# unten. Anleitung: documentation/grafik/modelle-erstellen.md

import os
import subprocess
import sys
from pathlib import Path

TOOLS_DIR: Path = Path(__file__).resolve().parent
REPO_ROOT: Path = TOOLS_DIR.parents[1]
DEFAULT_BLENDER: str = r"D:\Programme\Blender\blender.exe"
DEFAULT_GODOT: str = r"D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe"


def main(arguments: list[str]) -> int:
    run_import = "--import" in arguments
    filters = [a for a in arguments if not a.startswith("--")]
    scripts = sorted(p for p in TOOLS_DIR.glob("*/make_*.py") if p.parent.name != "lib")
    if filters:
        scripts = [p for p in scripts if any(f in p.stem for f in filters)]
    if not scripts:
        print("Keine passenden Skripte gefunden.")
        return 1

    blender = os.environ.get("SCOUTGAME_BLENDER", DEFAULT_BLENDER)
    failed: list[str] = []
    for script in scripts:
        name = script.relative_to(TOOLS_DIR).as_posix()
        print(f"--- {name}")
        result = subprocess.run(
            [blender, "--background", "--factory-startup", "--python-exit-code", "1", "--python", str(script)],
            capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        for line in result.stdout.splitlines():
            if line.startswith("[model_export]") or "Error" in line or "Traceback" in line:
                print("   " + line)
        if result.returncode != 0:
            print(result.stderr[-2000:])
            failed.append(name)

    print(f"\n{len(scripts) - len(failed)} von {len(scripts)} Modellen gebaut.")
    if failed:
        print("Fehler in: " + ", ".join(failed))
        return 1
    if run_import:
        return import_into_godot()
    return 0


def import_into_godot() -> int:
    """Lässt Godot neue und geänderte Dateien importieren (wie beim Öffnen des Editors)."""
    godot = os.environ.get("SCOUTGAME_GODOT", DEFAULT_GODOT)
    print("--- Godot importiert die Modelle …")
    result = subprocess.run([godot, "--headless", "--path", str(REPO_ROOT), "--import"],
                            capture_output=True, text=True, encoding="utf-8", errors="replace")
    errors = [line for line in (result.stdout + result.stderr).splitlines() if "ERROR" in line]
    for line in errors:
        print("   " + line)
    return 1 if result.returncode != 0 or errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
