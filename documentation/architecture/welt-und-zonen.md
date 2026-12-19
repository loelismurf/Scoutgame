# Welt «Tannental» und Zonen-Streaming

Stand Block C. Die Spielwelt ist 1024 × 1024 m gross, in 4 × 4 Zonen à 256 m geteilt und wird
fast vollständig **aus Daten** erzeugt: `data/world/tannental.tres`. Entscheidung: [E-022](entscheidungen.md).

## Karte

```
                         Norden (−Z): Berge Grauhorn, Falkenstock, dahinter Horizont-Gipfel mit Schnee
     ┌──────────────────────────┬──────────────────────────┐
     │  Fuchsenwald (Tannen,    │   Bergwald · Tannbach    │
     │  Laubbäume, Farn)        │   Wanderweg Nord ↑       │
     │      Fuchsenhubel        │                          │
     │   Hochsitz (−203/−69)    │  Pfadiheim Falkennest    │
     │                          │  (0/−24) · Falkenhügel   │
     │   ← Waldweg ─────────────┼──● Wegkreuz/Start (0/6)  │
     │   Fuchsbau (−260/40)     │  Lagerwiese Birkenried   │
     │                          │  (Bauzone 16/12)         │
     │                     Lindwil (Dorfplatz 0/115)       │  Birkensee (210/95)
     │                          │  Dorfstrasse ↓           │
     │ ═════════════════ Bahnhof (0/199) · Bahnlinie z = 212 ════════════════ │
     └──────────────────────────┴──────────────────────────┘
                         Süden (+Z)            Osten = +X
```

Positionen in Metern (x/z). Die Figur startet am Wegkreuz (0/8).

## Aufbau

| Teil | Datei | Aufgabe |
|---|---|---|
| Welt-Szene | `scenes/world/tannental.tscn` | Licht, Himmel, Nebel, `Landscape` (WorldStreamer) und alle Spielobjekte |
| Weltdaten | `data/world/tannental.tres` (`WorldData`) | Grösse, Zonen, Gelände, Wege, Bewuchs, Materialien |
| Gelände-Bausteine | `scripts/data_types/terrain_*.gd`, `scatter_layer.gd` | Anstieg, Hügel/See, ebene Fläche, Weg/Bach, Streu-Schicht |
| Höhenrechnung | `scripts/world/terrain/terrain_sampler.gd` | Höhe, Bodenfarbe, Abstand zu Wegen – rein rechnerisch, auch im Thread |
| Zonen-Inhalt | `scripts/world/terrain/zone_builder.gd` | Boden-Dreiecke, Weg-Bänder, Bach, Standorte der Pflanzen |
| Laden/Entladen | `scripts/world/terrain/world_streamer.gd` | Zonen um die Spieler, Fernlandschaft, Seen |
| Mesh-Backen | `scripts/world/terrain/mesh_baker.gd` | Macht aus einer Pflanzen-Szene ein Mesh für MultiMesh |
| Welt-Wurzel | `scripts/world/game_world.gd` | Setzt Spielobjekte auf den Boden, Weltgrenze, holt eingesteckte Figuren nach oben |
| Gebäude je Zone | `scenes/world/tannental/zone_X_Z.tscn` | Pfadiheim, Lindwil, Bahnhof, Hochsitz, Fuchsbau – aus Bausatz-Teilen |
| Pflanzen | `scenes/world/nature/*.tscn`, `scenes/world/common/tree_pine.tscn` | Bäume, Büsche, Gras, Blumen, Farn, Steine |
| Startpunkt-Generator | `tools/world/make_world.py` | Hat Weltdaten, Pflanzen und Zonen-Szenen einmal erzeugt |

### Zwei Schichten

1. **Spielobjekte** (Figuren, Tafeln, Sammelstellen, Bauzone, Quest-Orte, Gebäude der Spieler) sind
   **immer geladen** und haben feste Pfade wie `World/GatherPoints/Totholz1`. Netzwerk, Speichern und Quests
   finden sie darüber. Nodes in der Gruppe `snap_to_ground` setzt `GameWorld` beim Start auf den Boden
   (Meta-Wert `ground_offset` hebt sie an, z. B. den Quest-Ort auf dem Falkenhügel). An ihrer Stelle wachsen
   keine Bäume.
2. **Landschaft** (Boden, Wege, Bach, Pflanzen, Häuser) lädt der `WorldStreamer` zonenweise:
   - Die Zone unter einem Spieler sofort (auch nach einem Sprung an einen fernen Ort).
   - Nachbarzonen im Hintergrund (`WorkerThreadPool`), höchstens eine fertige Zone pro Bild.
   - Entladen, wenn eine Zone mehr als `load_distance` + 64 m entfernt ist.
   - Auf dem Server (auch Solo) zählen alle Spieler – Bauen und Sammeln funktionieren überall.
   - Immer da: die grobe **Fernlandschaft** (32-m-Raster, auch 3 Zonen über den Rand hinaus mit Bergen)
     und die Seen.

### Gelände rechnen

Höhe an einem Punkt = Grundhöhe + Anstiege (`TerrainRamp`) + Hügel/Mulden (`TerrainHill`) − Bachrinnen +
Rauschen (`FastNoiseLite`, neben Wegen geglättet), danach **ebene Flächen** (`TerrainPad`) weich
eingeblendet. Ebene Flächen sind exakt flach – darauf stehen Häuser, die Bauzone und der Start.

Der Boden ist ein Raster mit 4 m Abstand, jedes Feld zwei flach schattierte Dreiecke (Low-Poly-Look).
`ZoneBuilder.surface_height()` liefert genau die Höhe dieser Dreiecke; `GameWorld.ground_position()` nutzt
sie für Spawn, Tests und das Hochholen eingesteckter Figuren.

Bodenfarbe pro Dreieck (Felder der Palette): Gras, Waldboden im Fuchsenwald, trockenes Gras ab 35 m, Fels
an steilen Stellen (ab 38°), Schnee ab 110 m, Sand am Wasser.

## Werte ändern

Alles in `data/world/tannental.tres` (im Godot-Inspector aufklappbar):

| Was | Wo | Hinweis |
|---|---|---|
| Hügel versetzen, höher machen, See | `hills` | `has_water` + `water_level` für einen See |
| Neuer ebener Platz (z. B. für ein Haus) | `pads` | `height` fest angeben, `falloff` = weicher Rand |
| Weg oder Bach | `paths` | Punkte der Reihe nach; `is_water` + `depth` für einen Bach |
| Wald dichter/lockerer | `scatter_layers` → `spacing`, `noise_threshold` | kleiner `spacing` = dichter; höherer Schwellwert = mehr Lichtungen |
| Pflanzenarten mischen | `scatter_layers` → `scenes` | jede Szene erlaubt, auch ein echtes Modell |
| Bodenfarben | Gruppe «Bodenfarben» | Feldnamen der Palette |
| Feinheit des Bodens | `grid_step` (4 m) | kleiner = mehr Dreiecke |

Nach einer Änderung das Spiel neu starten; der Test `tests/unit/test_world_terrain.gd` prüft u. a., dass
alle ebenen Flächen und die Bauzone flach sind.

Gebäude in einer Zone: `scenes/world/tannental/zone_X_Z.tscn` im Editor öffnen und Bausatz-Teile
verschieben oder hinzufügen. Die Lage ist in Welt-Koordinaten; Zone = `floor((x + 512) / 256)`.

**Generator:** `tools/world/make_world.py` hat den Startstand erzeugt und überschreibt die genannten Dateien.
Ab jetzt entweder im Editor oder im Generator arbeiten – nicht beides.

## Bessere Grafik später einbauen (E-021)

Die Welt ist so gebaut, dass detailliertere Grafik **ohne Code-Änderung** eingesetzt werden kann:

| Heute | Später | Wie |
|---|---|---|
| Bäume/Büsche aus Palette-Formen | Modelle aus Blender oder Asset-Paketen | `.glb`/Szene in `scatter_layers.scenes` eintragen – `MeshBaker` übernimmt eigene Materialien |
| Boden mit Vertex-Farben | Texturierter Boden (Gras, Erde, Fels gemischt) | eigenes Material in `terrain_material`; Vertex-Farben stehen weiter als Mischmaske zur Verfügung |
| Wasser als glatte Fläche | Wasser-Shader mit Wellen, Spiegelung | `water_material` austauschen |
| Häuser aus Bausatz-Teilen | Detailmodelle | Teil gleichen Namens und Pivots ersetzen (Produktionsstandards Abschnitt 3) |
| Gras als einfache Büschel | Dichtes Gras mit Wind-Shader | neue Szene in der Schicht «Gras», `spacing` kleiner; Dichte folgt dem Grafikprofil |

Teure Effekte (weiche Schatten, Umgebungsverdeckung, globale Beleuchtung, volumetrischer Nebel) schaltet das
Grafikprofil ein; die Welt selbst braucht dafür keine Änderung.

## Grenzen

- Kein Höhlen- oder Überhang-Gelände (Höhenfeld).
- Pflanzen haben eine Kollision nur am Stamm (Bäume); Büsche, Gras, Farn und Feldsteine sind begehbar.
- Wege sind Bänder knapp über dem Boden; an sehr steilen Stellen kann der Boden kurz hindurchschauen.
- Alte Spielstände aus dem Testgelände: Sammelstellen-Zeiten gehen verloren (anderer Pfad), die Figur wird
  bei Bedarf aus dem Boden geholt; Gebäude in der Bauzone bleiben (gleiche Stelle).
