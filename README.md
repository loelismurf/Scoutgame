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
| 1 – Konzept und Planung | Game Design Document, Architektur, Plan | **in Arbeit / zur Prüfung** |
| 2 – Spielbarer Prototyp | Kleine Welt, Charakter, Quests, Inventar, Crafting | geplant |
| 3 – Vertical Slice | Dorf, Wald, Pfadiheim, erste Koop-Mission, Abteilungen | geplant |
| 4 – Alpha (PC) | Stabiler Multiplayer, Persistenz, Abteilungen, Bauen | geplant |
| 5 – Ausbau | Feedback, Performance, neue Gebiete, weitere Plattformen | geplant |

Momentan enthält das Repository **nur Dokumentation**. Das Godot-Projekt (`project.godot`) wird zu Beginn
von Phase 2 angelegt.

## Wo finde ich was?

| Thema | Datei |
|---|---|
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
| Externer Code-Editor (optional) | Visual Studio Code + Erweiterung «godot-tools» | MIT |
| 3D-Modelle und Animationen | [Blender](https://www.blender.org) | GPL (erzeugte Dateien gehören dir) |
| Versionskontrolle | [Git](https://git-scm.com) | GPL |
| Bildbearbeitung (optional) | Krita / GIMP / Inkscape | GPL |
| Audio (optional) | Audacity | GPL |
| Lagerplanung (Server-Dienst, ab Phase 3) | Eigener Fork von [eCamp v3](https://github.com/ecamp/ecamp3) | AGPL-3.0 (Fork muss Open Source bleiben) |
| eCamp lokal betreiben | Docker (Lizenzbedingungen von Docker Desktop vorher prüfen) | – |

Die genaue Godot-Version wird zu Beginn von Phase 2 festgelegt und hier eingetragen.
Engine-Updates werden nur bewusst und mit eigenem Commit durchgeführt.

## Installation und Start (ab Phase 2)

1. Godot 4.x (Standard-Version) von <https://godotengine.org/download> herunterladen und entpacken.
   Godot braucht keine Installation – die `.exe` kann direkt gestartet werden.
2. Repository klonen oder herunterladen:
   ```powershell
   git clone <REPOSITORY-URL> Scoutgame
   ```
3. Godot starten → «Importieren» → die Datei `project.godot` in diesem Ordner auswählen.
4. Im Editor mit **F5** das Spiel starten.

Multiplayer lokal testen: im Godot-Editor unter *Debug → Mehrere Instanzen ausführen* zwei oder mehr Instanzen
starten. Details folgen in `documentation/multiplayer/`, sobald das Netzwerksystem existiert.

## Grundprinzipien des Projekts

- **Vollständig offen bearbeitbar:** Alle Inhalte liegen als normale Dateien vor (GDScript, Godot-Szenen
  `.tscn`, Ressourcen `.tres`, Blender `.blend`, `.glb`, `.png`, `.ogg`). Das Projekt funktioniert ohne KI.
- **Datengetrieben, aber nachvollziehbar:** Spielwerte (Belohnungen, Preise, Kosten) stehen in Datenressourcen
  unter `data/`, die Spiellogik bleibt im Code unter `scripts/`.
- **Modular:** Jedes Spielsystem hat eigene Ordner, eigene Dateien und eine dokumentierte Schnittstelle.
- **Mittelklasse-PC als Ziel:** Detailliert-stilisierter Look mit Forward+; Performance-Budgets gelten
  trotzdem von Anfang an (Entscheidungen E-013, E-014).
- **Kein Pay-to-win, kein Login-Zwang, kindgerechte Sicherheit.**

## Lizenz

Noch nicht festgelegt. Bis zur Festlegung gilt: Alle Rechte beim Projektinhaber.
Eine Empfehlung zur Lizenzwahl findet sich im [Risiken-Kapitel](documentation/konzept/11-risiken.md).
