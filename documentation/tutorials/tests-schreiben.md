# Tests schreiben und ausführen

Im Projekt gibt es zwei Arten von automatischen Tests:

| Art | Ort | Wofür |
|---|---|---|
| **Rauchtest** | `tests/smoke_test.tscn` | Startet die echte Hauptszene und spielt ein paar Sekunden «wie ein Mensch»: Läuft alles zusammen? |
| **Unit-Tests (GUT)** | `tests/unit/test_*.gd` | Prüfen einzelne Bausteine genau: Inventar-Regeln, Quest-Ziele, Datenwerte … |

Faustregel: Jede neue Spiellogik (z. B. «Kann ich 5 Holz entnehmen, wenn ich nur 3 habe?») bekommt einen
Unit-Test. Der Rauchtest wird nur erweitert, wenn ein neues System sichtbar ins Spiel kommt.

## Ausführen

Im Editor: Unten das Panel **GUT** öffnen → *Run All*.

In PowerShell (im Projektordner), alles auf einmal:

```powershell
.\tests\run_all.ps1
```

**Einzelne Tests:** Zuerst den Benutzerordner umstellen, sonst schreibt der Test in deinen echten Spielstand. Das gilt nur für dieses PowerShell-Fenster:

```powershell
$env:APPDATA = "$env:TEMP\scoutgame_test"
```
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/unit/test_inventory.gd -gexit
```

GUT nie von Hand mehrfach gleichzeitig starten: Die Programme schreiben sonst in dasselbe `user://profile.json`.

## Einen neuen Test schreiben

1. Neue Datei in `tests/unit/`, Name beginnt mit `test_`, z. B. `test_inventory.gd`.
2. Die Datei beginnt mit `extends GutTest`.
3. Jede Funktion, die mit `test_` beginnt, ist ein Test.
4. Darin mit `assert_…` prüfen, was stimmen muss.

```gdscript
extends GutTest

func test_sprint_is_faster_than_walk() -> void:
	var config := load("res://data/balancing/player.tres") as PlayerConfig
	assert_gt(config.sprint_speed, config.walk_speed, "Rennen ist schneller als Gehen")
```

## Nützliche Bausteine

| Baustein | Wirkung |
|---|---|
| `assert_eq(a, b)` / `assert_ne(a, b)` | gleich / ungleich |
| `assert_gt`, `assert_lt`, `assert_between` | grösser, kleiner, dazwischen |
| `assert_null`, `assert_not_null`, `assert_true` | Prüfungen auf null / wahr |
| `before_each()` | läuft vor jedem Test (Testaufbau) |
| `add_child_autofree(node)` | Node in den Baum hängen; wird nach dem Test automatisch gelöscht |
| `await wait_physics_frames(3)` | ein paar Physik-Bilder warten (z. B. bis Areas sich erkennen) |
| `watch_signals(obj)` + `assert_signal_emitted(obj, "name")` | prüfen, ob ein Signal gesendet wurde |

Beispiele im Projekt: `tests/unit/test_interaction.gd` (Mini-Welt mit Physik), `tests/unit/test_balancing_data.gd`
(Datenprüfung). Vollständige Anleitung zu GUT: <https://gut.readthedocs.io>
