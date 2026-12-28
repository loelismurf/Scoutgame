# Umgebung in den Profilen Hoch, Ultra und Max

Entscheide: [E-100](../architecture/entscheidungen.md), E-113. Diese drei Profile zeigen die Natur viel feiner als «Mittel» und tiefer. Das ändert nur das Aussehen:
Standorte, Kollision, Fällen und Nachwachsen sind in allen Profilen gleich, damit alle dieselbe Welt haben.

![Vorher links, nachher rechts](ultra_ergebnis/vorher_nachher.jpg)
![Waldboden](ultra_ergebnis/waldboden.jpg)

![Hoch vorher und nachher](ultra_ergebnis/hoch_vorher_nachher.jpg)

## Was neu ist

| Was | Wo | Wert im Profil (`data/graphics/ultra.tres`) |
|---|---|---|
| Bäume, Büsche, Farn, Gras, Steine und Strünke aus Scans | `assets/models/scans/`, Zuordnung in `data/world/nature_scans.tres` | `scanned_nature` |
| Unterholz: junge Tannen, dichter Farn, Steine, Fallholz (ohne Kollision) | `extra_layers` in `data/world/nature_scans.tres` | `scanned_nature` |
| Sonne scheint durchs Laub | `foliage.gdshader`, `ground_cover.gdshader` | `leaf_glow` |
| Räumliche Wolken statt gemalter | `cloud_volume.gdshader`, `scripts/effects/cloud_volume.gd` | `cloud_steps` |
| Ufer, Bäume und Steg spiegeln sich im Wasser | `water.gdshader`, Funktion `mirror` | `water_mirror_steps` |
| Pfützen bei Regen | `puddles.gdshaderinc` | `wet_gloss` |
| Boden mit echter Tiefe vor der Kamera | `terrain.gdshaderinc`, Gruppe «Relief» | `ground_relief_steps` |
| Natürliche Farben: Wiese, Holz, Stein, Laub und Wasser weniger bunt | `natural_tones.gdshaderinc` | `natural_colors` |
| Ferne Bäume rund statt aus gekreuzten Platten | `far_tree.gdshader`, `tools/blender/lib/impostor.py` | `scanned_nature` |
| Licht: hellere Sonne, Himmelslicht in den Schatten, ACES-Farben | `scripts/settings/graphics.gd`, `sky_controller.gd` | `sun_factor`, `bounce_energy`, `exposure`, `tonemap` |

In «Mittel» und tiefer sind diese Werte 0 oder aus.

**Ferne Bäume:** Blender fotografiert jeden Baum aus acht Richtungen und dazu sein Relief. Im Spiel dreht sich eine einzige Fläche zur Kamera, wählt die
passende Ansicht und wird mit dem Relief wie ein runder Baum beleuchtet. Kronenbreite in Metern: `width` in `assets/materials/models/scan_tree_*_far.tres`.

![Links vor, rechts nach der Nachbesserung vom 2026-12-27](ultra_ergebnis/nachgebessert.jpg)

**Nachgebessert am 2026-12-27 (E-110):** Stämme und Äste sind rund und unregelmässig statt eckig, mit Rippen und Wurzeln am Fuss
(`tools/blender/scans/grown_wood.py`). Nadeln und Laub sind dunkler (`tint` in `assets/materials/models/scan_*.tres`), Sonne und Schatten haben mehr
Kontrast (`sun_factor`, `ambient_factor`), der Dunst ist dünner. Auch die von Hand gesetzten Bäume (alte Buche, Baumhaus, Dörfer) zeigen jetzt die Scans.
Der See ist in allen Profilen etwas dunkler und weniger türkis (`assets/materials/water.tres`).

## Bildrate

Ziel sind 60 Bilder pro Sekunde (E-101). Gemessen am 2026-12-26 (RTX 3060, 1920 × 1080, ohne V-Sync und ohne Bildratengrenze, stehend, Landschaft fertig
geladen). «Ultra vorher» ist der Stand vor E-100; er rechnete jeden Bildpunkt mit MSAA 4× und TAA. Heute rechnet Ultra 810 Zeilen, und FSR 2 füllt auf 1080
auf. Ein Teil des Gewinns kommt daher.

| Ort | vor E-100 | Ultra (26.12.) | Ultra (27.12., E-110) | Hoch (26.12.) |
|---|---|---|---|---|
| See am Mittag | 57 | 96 | 91 | 118 |
| See am Abend | 68 | 88 | 85 | 112 |
| Wald im Gegenlicht | 40 | 70 | 64 | 80 |
| Wiese | 49 | 84 | 81 | 112 |
| Dorfplatz im Regen | 54 | 90 | 86 | 122 |
| Dorfplatz | 50 | 80 | 77 | 106 |
| Waldboden | – | 77 | 65 | 82 |
| Alte Buche | – | 73 | 63 | 76 |
| Ufer | – | 99 | 96 | 137 |

Der See am Abend ist heute um 21:00 statt 20:18 Uhr gemessen. Seit dem 27.12. sind Stämme und Äste feiner; im Wald
bleibt darum weniger Reserve.

**Stand E-113 (2026-12-27):** gleiche Orte, gleicher PC. «Hoch» rechnet neu 810 statt 1080 Zeilen und ist darum trotz schönerer Natur schneller.
«Max» ist für stärkere Karten gedacht und läuft auf der RTX 3060 nicht flüssig.

| Ort | Hoch | Ultra | Max |
|---|---|---|---|
| See am Mittag | 136 | 96 | 60 |
| See am Abend | 122 | 93 | 49 |
| Wald im Gegenlicht | 93 | 68 | 32 |
| Wiese | 122 | 86 | 48 |
| Dorfplatz im Regen | 130 | 92 | 51 |
| Dorfplatz | 116 | 80 | 45 |
| Waldboden | 92 | 68 | 33 |
| Alte Buche | 88 | 67 | 30 |
| Ufer | 139 | 101 | nicht gemessen |

Beim Rennen mit 12 m/s in «Hoch»: 2 von 1201 Bildern über 25 ms, das längste 29 ms.

Mit den Foto-Häusern und realistischen Menschen (E-115) bleibt es dabei: Hoch 90 bis 143, Ultra 68 bis 100 FPS an denselben neun Orten.

**Leute im Dorf (E-116):** gemessen vor 12 Personen, gleicher PC, stehend. «Max» bleibt auf der RTX 3060 teils unter 60.

| | Mittel | Hoch | Ultra | Max |
|---|---|---|---|---|
| tiefster und höchster Wert (FPS) | 138–204 | 100–147 | 73–106 | 39–63 |

**Tiere mit Fell, neue Oberflächen, Haare aus Strähnen (E-118):** gleicher PC, stehend, tiefster und höchster Wert in FPS.

| | Hoch | Ultra | Max |
|---|---|---|---|
| Umgebung (9 Orte) | 86–134 | 66–93 | nicht gemessen |
| Dorf (12 Orte) | 107–146 | 75–98 | nicht gemessen |
| vor Personen (Ultra 12, Max 11 Orte) | nicht gemessen | 75–103 | 38–62 |

**Gewachsene Pflanzen, weiche Möbel, neuer Zug (E-119):** gleicher PC, stehend, 9 Orte: Hoch 80–117, Ultra 64–91 FPS.

**Fische, Masken, Wandbilder, Farn an Bauten (E-120):** gleicher PC, stehend, 9 Orte: Hoch 85–124, Max 31–56 FPS (besserer Wert aus zwei Läufen).
In einzelnen Läufen halbierte sich die Rate zeitweise. Ein ungestörter Lauf in «Hoch» war wieder normal, die Ursache ist nicht geklärt.

Nach dem Laden wird in «Hoch» kein Shader mehr im Spiel übersetzt (`shader_probe`: überall 0).

**Beim Rennen** (vor E-113, `tests/run_probe.tscn`, 12 m/s, 24 Sekunden, Grenze 60, vorher 30 Sekunden):

| | Bilder über 25 ms | längstes Bild |
|---|---|---|
| Ultra vor E-110 | 153 von 1553 | 67 ms |
| Ultra | 2 von 1441 | 30 ms |
| Ultra mit Debugger (Start aus dem Editor) | 1 von 1439 | 28 ms |
| Hoch | 2 von 1201 | 30 ms |

**GTX 1070 und 1080 mit «Hoch»:** Nicht gemessen, nur geschätzt. Nach veröffentlichten Vergleichen ist die 1070 rund 4 bis 40 % langsamer als die RTX 3060, die 1080
etwa gleich schnell. Für die engste Stelle (alte Buche, 76) ergibt das auf der 1070 rund 54 bis 73, auf der 1080 rund 60 bis 75. Der Grafikspeicher ist
kein Problem («Hoch» braucht rund 1,2 GB). Reicht es nicht, im Fenster «Grafik» zuerst «Schatten bis» und «Bodengras: Reichweite» senken.

Gebremst haben vor allem die Dreiecke, nicht die Effekte. Diese drei Dinge halten sie klein:

- **Detailstufen:** Bäume haben drei Stufen (nah, ab 34 m flache Zweige, ab 85 m Fernbild; nahe Bäume in 32-m-Stücken, E-110), Farn und Gras auch (9 m und 22 m). Die Entfernungen gelten
  × `detail_distance_factor` (Ultra: 0,9). Das ist der wirksamste Regler im Wald: Mit 1,3 waren es dort 58 statt 70 Bilder pro Sekunde.
- **Kleine Blöcke:** `PlantBlocks` stellt Gras, Farn und Blumen nur rund um die Kamera auf (`plant_block`, in Ultra 16 m). Für die ganze geladene
  Welt wären es mehr als 65'536 Zeichenblöcke; so viele kann Godot höchstens verwalten.
- **Einfachere Schatten:** Bäume werfen den Schatten ihrer nächsten, gröberen Stufe (`simple_tree_shadows`).
- **Fertige Listen am Boden:** `GroundCover` gibt der Grafikkarte pro Fleck nur die Stücke, die dort wachsen, und in der Ferne weniger (`cover_thinning`, E-124). Das hilft allen Profilen.

## Modelle neu bauen

Die Scans stammen von Poly Haven (CC0, siehe `THIRD_PARTY_LICENSES.md`). Die Rohdaten (rund 910 MB) liegen **nicht** im Projekt. Man braucht sie nur, um
Zweigbilder und Kleinmodelle neu zu backen: jedes Modell als glTF mit 2K-Texturen in einen eigenen Ordner `<Rohdaten>/<Name>/` laden.

```powershell
& "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/blender/scans/bake_twigs.py -- <Rohdaten> leaf
& "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/blender/scans/make_scan_trees.py -- scan_tree_pine
& "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/blender/scans/make_scan_props.py -- <Rohdaten> scan_fern
& "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/blender/scans/make_scan_veterans.py
```

- `bake_twigs.py` (`fir` oder `leaf`) fotografiert echte Zweige für den Atlas.
- `make_scan_trees.py` baut aus diesen Zweigen einen Baum; Höhe, Umfang und Anzahl Äste stehen oben in `TREES`. Rohdaten braucht es dafür nicht.
- `make_scan_props.py` verkleinert Felsen, Strünke, Farn, Gras, Moos und Äste; die Liste heisst `PROPS`.
- `make_scan_veterans.py` baut die alte Buche und die Bäume mit Baumhaus.

Farbton und Wind stehen in `assets/materials/models/scan_*.tres` und lassen sich im Inspector ändern.

## Gewachsene Pflanzen

Brombeeren, Blumen, Schilf, Springkraut und Seerosen sind weder Scan noch Karte: Sie wachsen aus einzelnen Blättern und Blüten (E-119, `grown_….glb`). Baupläne stehen in
`tools/blender/lib/grown_plants.py`, Farbton und Wind in `assets/materials/models/plant_parts.tres`. Wie weit die genauen Stufen reichen, steht in `BUSH_STAGES` und `FLOWER_STAGES`
(`lib/plant_growth.py`) und wird im Spiel mit `detail_distance_factor` des Grafikprofils vervielfacht.

## Prüfen

- `tests/unit/test_nature_set.gd`: Ersatzmodelle vorhanden, Bäume gleich hoch, gleiche Stämme mit und ohne Scans.
- Bildertour an neun Orten:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . res://tests/visual_tour.tscn -- --out=C:/Temp/ultra --grafik=ultra --nur=ultra --groesse=1920x1080 --fps
```
