# PC-Version bauen (Scoutgame.exe)

Das Spiel als Ordner für Windows (64 Bit). Es braucht weder Godot noch dieses Projekt und lässt sich so weitergeben.

## Bauen

```powershell
.\tools\export\build_game.ps1
```

Das dauert gut zwei Minuten und ergibt den Ordner `builds\pc` (rund 1,4 GB, fast alles Bilder und Ton). Mit `-Out "D:\Spiel"` landet er anderswo. `builds/` kommt nicht ins Repository.

Während des Bauens ist ein Fenster von Godot offen, bitte nicht schliessen. Nur mit Fenster hat Godot einen Grafiktreiber, und den braucht es, um die Shader
im Voraus zu übersetzen ([Shader Baker](../architecture/grafikprofile.md#shader-werden-vor-dem-spiel-vorbereitet-e-101)).

In einer frischen Arbeitskopie das Projekt vorher einmal im Editor öffnen oder mit `--import` starten.

## Erster Start auf einem neuen PC

Beim ersten Laden der Welt kann das Spiel einmal lange stillstehen, gemessen wurden 14 bis 23 Sekunden. Danach sind die Shader im Benutzerordner und beim
Grafiktreiber gespeichert, und es geht schnell. Die Verbindung zum Server bleibt dabei bestehen ([So läuft das Laden](../multiplayer/netzwerk.md#geduld-beim-laden-e-178)).

## Weitergeben

Der **ganze Ordner** gehört zusammen, die exe allein startet nicht:

| Datei | Inhalt |
|---|---|
| `Scoutgame.exe` | das Programm, mit Doppelklick starten |
| `Scoutgame.pck` | alle Daten des Spiels |
| `scoutcore.windows.x86_64.dll` | der [Rechenkern](../../native/README.md) |
| `THIRD_PARTY_LICENSES.md` | Lizenzen, gehören beim Weitergeben dazu |

- **Warnung von Windows:** Die exe ist nicht signiert. Auf einem fremden PC meldet sich darum vermutlich SmartScreen («Der Computer wurde durch Windows geschützt»):
  *Weitere Informationen → Trotzdem ausführen*. Ein Zertifikat kostet jedes Jahr Geld.
- **Spielstand und Einstellungen** liegen im selben Benutzerordner wie beim Start aus Godot. Auf diesem PC spielt die exe also mit deinem Spielstand weiter.
- **Testwelt:** Die gibt es hier nicht, nur beim Start aus Godot (`TestWorld.is_available`).
- **Zum Server:** Spiel und Server am besten aus demselben Stand bauen ([Regeln](../multiplayer/netzwerk.md)).

Einstellungen des Exports: `export_presets.cfg`, Vorlage «Windows».
