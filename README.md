# Scoutgame – Abenteuer im Tannental (Arbeitstitel)

Ein kooperatives Open-World-Abenteuer, inspiriert von den Werten und der Kultur der Pfadibewegung.
Gemeinsam die Welt entdecken, anderen helfen, Fähigkeiten lernen, bauen, Lager durchführen und Teil
einer Gemeinschaft werden – alleine oder mit anderen.

> **Hinweis:** Dies ist ein unabhängiges Fan- und Hobbyprojekt. Es steht in keiner offiziellen Verbindung
> zur Pfadibewegung Schweiz (PBS), zu WOSM oder WAGGGS und täuscht keine Mitgliedschaft oder Zugehörigkeit vor.

---

## Aktueller Projektstand

| Phase | Inhalt | Status |
|---|---|---|
| 1 – Konzept und Planung | Game Design Document, Architektur, Plan | abgeschlossen |
| 2 – Spielbarer Prototyp | Kleine Welt, Charakter, Quests, Inventar, Crafting | programmiert, Test mit 5 Personen offen |
| 3 – Vertical Slice | Dorf, Wald, Pfadiheim, erste Koop-Mission, Abteilungen | programmiert, Spielspass-Test 2 offen |
| 4 – Alpha (PC) | Stabiler Multiplayer, Persistenz, Abteilungen, Bauen | **in Arbeit** – programmiert bis auf Zurückgestelltes, siehe [entwicklung.md](entwicklung.md) |
| 5 – Ausbau | Feedback, Performance, neue Gebiete, weitere Plattformen | geplant |

Spielbar ist die Welt **«Tannental»** (1 × 1 km, Zonen-Streaming): Pfadiheim Falkennest, Fuchsenwald mit
Hochsitz und Fuchsbau, Lagerwiese, Dorf Lindwil mit Bahnhof, Birkensee und Berge. Dazu Spielerfigur,
Third-Person-Kamera, benutzbare Objekte, Sammelpunkte, Rucksack, zwei Figuren mit drei Quests, Werkbank
(5 Rezepte) und Bauen (Sitzbank, Feuerstelle). Sechs Grafikprofile von «Sehr niedrig» bis «Max» (Esc →
Einstellungen → Grafik). Ziel ist ein realistisches Aussehen; Menschen, Häuser und Natur sind so weit, Tiere und Gegenstände folgen (E-117).
Details: [Welt und Zonen](documentation/architecture/welt-und-zonen.md) ·
[Bewegung, Kamera und Interaktion](documentation/gameplay/bewegung-kamera-interaktion.md) ·
[Sammeln, Quests, Crafting, Bauen](documentation/gameplay/sammeln-quests-crafting-bauen.md) ·
[Alltagssysteme](documentation/gameplay/alltagssysteme.md),
[Hauptgeschichte](documentation/gameplay/hauptgeschichte.md),
[Minispiele](documentation/gameplay/minispiele.md),
[Lager](documentation/gameplay/lager.md).

## Wo finde ich was?

| Thema | Datei |
|---|---|
| Entwicklungsstand als Checkliste (was ist fertig, was kommt als Nächstes) | [entwicklung.md](entwicklung.md) |
| Übersicht der gesamten Dokumentation | [documentation/README.md](documentation/README.md) |
| Gesamtkonzept (Game Design Document) | [documentation/konzept/](documentation/konzept/) |
| Technische Entscheidungen (Entscheidungslog) | [documentation/architecture/entscheidungen.md](documentation/architecture/entscheidungen.md) |
| Lagerplanung mit eCamp-Fork | [documentation/architecture/ecamp-integration.md](documentation/architecture/ecamp-integration.md) |
| Git-Anleitung: sichern und rückgängig machen | [documentation/tutorials/git-grundlagen.md](documentation/tutorials/git-grundlagen.md) |
| Lizenzen von Drittanbieter-Inhalten | [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) |

## Werkzeuge (alle kostenlos)

| Zweck | Werkzeug | Lizenz |
|---|---|---|
| Game Engine | [Godot 4.x](https://godotengine.org) (Standard-Version, **nicht** .NET) | MIT |
| Programmiersprache | GDScript (in Godot enthalten) | – |
| Rechenkern neu bauen (nur bei Änderungen in `native/src`) | Visual Studio mit C++-Werkzeugen, [Anleitung](native/README.md) | Community-Ausgabe kostenlos |
| Externer Code-Editor (optional) | Visual Studio Code + Erweiterung «godot-tools» | MIT |
| 3D-Modelle und Animationen | [Blender](https://www.blender.org) | GPL (erzeugte Dateien gehören dir) |
| Versionskontrolle | [Git](https://git-scm.com) | GPL |
| Bildbearbeitung (optional) | Krita / GIMP / Inkscape | GPL |
| Audio (optional) | Audacity | GPL |
| Lagerplanung (Server-Dienst, ab Phase 3) | Eigener Fork von [eCamp v3](https://github.com/ecamp/ecamp3) | AGPL-3.0 (Fork muss Open Source bleiben) |
| eCamp lokal betreiben | Docker (Lizenzbedingungen von Docker Desktop vorher prüfen) | – |

**Festgelegte Godot-Version: 4.8 stable** (Standard-Version, Renderer Forward+). Siehe Entscheidung E-013.
Engine-Updates werden nur bewusst und mit eigenem Commit durchgeführt.

## Installation und Start (ab Phase 2)

1. Godot 4.8 (Standard-Version) von <https://godotengine.org/download> herunterladen und entpacken.
   Godot braucht keine Installation – die `.exe` kann direkt gestartet werden.
2. Repository klonen oder herunterladen:
   ```powershell
   git clone <REPOSITORY-URL> Scoutgame
   ```
3. Godot starten → «Importieren» → die Datei `project.godot` in diesem Ordner auswählen.
4. Im Editor mit **F5** das Spiel starten. Es erscheint das Startmenü: «Abenteuer beginnen» (später
   «Weiterspielen») oder «Gemeinsam spielen». Die Hauptszene direkt (F6 in `scenes/main/main.tscn`) startet allein.

**Etwas direkt testen** (z. B. die Gitarre), ohne es freizuspielen: im Startmenü «Testwelt», dort F10. Der eigene Spielstand bleibt unberührt. Anleitung: [Testwelt](documentation/tutorials/testwelt.md).

**Steuerung:** WASD gehen · Maus Kamera · Mausrad Zoom · Shift rennen · Leertaste springen · E benutzen ·
Tab Rucksack · J Tagebuch · F1 alle Tasten · F11 Vollbild · B Baumenü (R drehen, Klick bauen, Rechtsklick abbrechen) · X eigenes Gebäude abbauen · Esc schliesst Fenster bzw. öffnet
das Pausenmenü; dort stehen unter «Steuerung» alle Tasten, und man kann sie ändern. Gamepad wird ebenfalls unterstützt. Details: [Sammeln, Quests, Crafting, Bauen](documentation/gameplay/sammeln-quests-crafting-bauen.md).

**Zum Ausprobieren:** Beim Förster Rüegg (Waldrand links) beginnt die erste von drei kleinen Quests.

**Spielstand:** wird automatisch gespeichert (alle 60 s, beim Beenden und sofort bei jeder Änderung am
Rucksack, an Quests oder Gebäuden) – in `%APPDATA%\Godot\app_userdata\Scoutgame – Abenteuer im Tannental\server_data\`.
Neu anfangen: Spiel schliessen, diesen Ordner löschen. Details: [Persistenzmodell](documentation/architecture/persistenz.md#8-umsetzung-stand-2026-12-19-block-b-woche-8-vorgezogen).

**Automatischer Test** (ohne Fenster, im Projektordner):
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . res://tests/smoke_test.tscn
```
Den Pfad zur Godot-Datei bei Bedarf anpassen. Am Ende muss `ALLE TESTS BESTANDEN` stehen.

**Nach dem Holen neuer Dateien** (Texturen, Modelle, z. B. nach `git pull` oder einem Merge) zuerst einmal
importieren – sonst melden die Tests «referenced non-existent resource», und der Rechenkern in C++ ([native/](native/README.md))
bleibt ausgeschaltet. Das Öffnen im Editor tut dasselbe.
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . --import
```

**Unit-Tests mit GUT** (Spiellogik, Datenprüfung und Durchspiel-Test, Ordner `tests/unit/` und `tests/integration/`):
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s addons/gut/gut_cmdln.gd
```
**Alles auf einmal** (GUT und Rauchtest, mehrere Teile gleichzeitig, eigener Benutzerordner, rund 3 Minuten):
```powershell
.\tests\run_all.ps1
```
Im Editor geht es auch über das Panel «GUT» unten. Anleitung: [Tests schreiben](documentation/tutorials/tests-schreiben.md).

**Zusammen spielen / Netzwerk testen:** Zwei Fenster auf einem Rechner öffnen (Host und Gast):
```powershell
.\tests\network\two_instances.ps1 -Gui
```
Ohne `-Gui` prüft das Skript automatisch, ob sich beide sehen. Heimnetz, Internet und reiner Server:
[Netzwerk](documentation/multiplayer/netzwerk.md).

**Lagerplaner (eCamp):** Ein Host oder reiner Server startet eCamp und die Spiel-Brücke selbst mit Docker
(`server/docker-compose.yml`, Einstellungen `data/balancing/ecamp.tres`). Einmalig eCamp ausserhalb des
Spielordners klonen und den Pfad als `ECAMP_SOURCE` in `server/.env` eintragen (Vorlage `server/.env.example`).
Ohne Docker läuft das Spiel mit den Lagervorlagen. Details: [eCamp-Integration](documentation/architecture/ecamp-integration.md#11-umsetzung-block-e-spielerisch-e-036).
API-Vertragstests (Dienste müssen laufen):
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/ecamp/
```

## Grundprinzipien des Projekts

- **Vollständig offen bearbeitbar:** Alle Inhalte liegen als normale Dateien vor (GDScript, Godot-Szenen
  `.tscn`, Ressourcen `.tres`, Blender `.blend`, `.glb`, `.png`, `.ogg`). Das Projekt funktioniert ohne KI.
- **Datengetrieben, aber nachvollziehbar:** Spielwerte (Belohnungen, Preise, Kosten) stehen in Datenressourcen
  unter `data/`, die Spiellogik bleibt im Code unter `scripts/`.
- **Modular:** Jedes Spielsystem hat eigene Ordner, eigene Dateien und eine dokumentierte Schnittstelle.
- **Gute Grafik zuerst, schwache PCs als Zweitziel** ([E-021](documentation/architecture/entscheidungen.md)): Das Spiel
  soll auf aktuellen PCs richtig gut aussehen; das Grafikprofil «Niedrig» hält es auf schwachen PCs spielbar.
- **Zielbild Kunststil:** realistisch in Richtung ARK, Ziel-Hardware Mittelklasse-PC (E-033, E-117).
- **Kein Pay-to-win, kein Login-Zwang, kindgerechte Sicherheit.**

## Lizenz

Noch nicht festgelegt. Bis zur Festlegung gilt: Alle Rechte beim Projektinhaber.
Eine Empfehlung zur Lizenzwahl findet sich im [Risiken-Kapitel](documentation/konzept/11-risiken.md).
