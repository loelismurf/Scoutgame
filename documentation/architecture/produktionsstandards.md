# Produktionsstandards für Spielinhalte (Baukasten)

Verbindliche Regeln für 3D-Modelle, Gebäude und Weltobjekte. Sie sorgen dafür, dass Inhalte zusammenpassen,
flüssig laufen und von Mensch und KI nach demselben Muster erstellt werden können. Zielbild: Mittelklasse-PC
(E-033) und realistischer Kunststil (E-117). Die 10 Objekte des Stil-Tests sind texturierte Modelle (E-044),
alles andere sind noch Platzhalter mit Farbpalette.

Stand: umgesetzt (Dezember 2026) – Palette, Bausätze und Budget-Prüfung sind im Projekt. Die Zahlen werden im
Stil-Test (Meilenstein M4) auf dem Referenz-PC überprüft und dann hier fest eingetragen.

## 1. Masseinheiten und Raster

| Regel | Wert |
|---|---|
| Einheit | **1 Godot-Einheit = 1 Meter** (in Blender: Einheitensystem «Metrisch», Massstab 1.0) |
| Grundraster für Bauteile | **0,5 m**; Wände, Böden und Dächer in Vielfachen von 1 m |
| Feinraster beim Platzieren im Spiel | 0,25 m, Drehung in 15°-Schritten |
| Achsen | Y nach oben; Vorderseite eines Objekts zeigt in Godot nach **−Z** (in Blender nach **+Y**: der glTF-Export macht aus Blender −Y Godot +Z; geprüft mit der Referenzfigur) |
| Nullpunkt (Pivot) | **Unten in der Mitte** der Grundfläche; bei Türen und Toren an der Angel |

## 2. Standardgrössen

| Element | Mass |
|---|---|
| Spielerfigur | ca. 1,70 m hoch, Kollisionskapsel Radius 0,3 m |
| Kinder-NPCs (Biber/Wölfe) | 1,10–1,40 m |
| Geschosshöhe | 3,0 m (Raumhöhe innen 2,5 m) |
| Tür | 1,0 × 2,1 m, Durchgang mind. 1,2 m breit (Kamera und Kollision) |
| Fenster | 1,0 × 1,0 m, Unterkante 1,0 m |
| Wandstärke | 0,2 m (Holz), 0,4 m (Stein) |
| Treppenstufe | 0,25 m hoch, 0,3 m tief |
| Wege | Waldweg 1,5 m, Dorfstrasse 4 m, Wanderpfad 1 m |
| Sitzhöhe | 0,45 m |
| Begehbare Steigung | max. 35°; steiler = Klettern oder unbegehbar |

## 3. Bausatz: wiederverwendbare Bauteile

Gebäude werden aus **Bauteilen** zusammengesetzt, nicht einzeln modelliert. Ein Bausatz pro Baustil:

| Bausatz | Teile (Auswahl) | Verwendung |
|---|---|---|
| `kit_holz` | Wand 1 m / 2 m / 4 m, Wand mit Tür, Wand mit Fenster, Ecke, Boden 2 × 2 m, Dach 2 m, Dachfirst, Giebel, Balken | Hütten, Pfadiheim, Lagerbauten |
| `kit_stein` | Mauer, Sockel, Kamin, Treppe | Dorfhäuser, Ruinen |
| `kit_pionier` | Rundholz 2 m / 4 m, Seilbund, Pflock, Plane | Lagerbauten, Seilbrücken, Lagertor |
| `kit_zaun` | Zaunelement 2 m, Pfosten, Tor | Weiden, Gärten |

- Bauteile sind Szenen in `scenes/buildings/kits/<bausatz>/<bausatz>_<teil>.tscn`. Solange es keine
  Blender-Modelle gibt, bestehen sie aus einfachen Godot-Formen (`BoxMesh`, `CylinderMesh`, `PrismMesh`) mit
  `PaletteMesh`. Ein späteres Blender-Modell ersetzt das Teil unter **demselben Namen und Pivot** –
  Gebäude, die das Teil verwenden, bleiben unverändert.
- Baubare Gebäude im Spiel bestehen aus denselben Teilen. Bauetappen = Gruppen von Teilen
  (Fundament → Wände → Dach), dadurch entsteht die Etappenanzeige automatisch.
- Neue Teile nur, wenn ein Gebäude mit vorhandenen Teilen nicht machbar ist.

**Vorhandene Teile (23):**

| Bausatz | Teile | Hinweise |
|---|---|---|
| `kit_holz` | `wall_1m`, `wall_2m`, `wall_4m`, `wall_door_2m` (Öffnung 1,2 × 2,2 m), `wall_window_2m`, `corner` (Pfosten 0,3 m), `floor_2x2`, `beam_2m`, `gable_4m`, `roof_2m`, `roof_ridge_2m`, `door` (Türblatt), `railing_2m` (Geländer), `ladder_3m` (Leiter), `flower_box` (Blumenkiste) | Wände 3 m hoch, 0,2 m stark. Dach 35°, für 4 m tiefe Gebäude |
| `kit_pionier` | `log_2m`, `log_4m` (liegend entlang X), `lashing` (Kreuzbund, Mitte 0,152 m über dem Pivot), `stake` (Pflock), `tarp_3x3` | Seilbund, Pflock und Plane ohne Kollision |
| `kit_zaun` | `post`, `fence_2m`, `gate_2m` | Tor und Türblatt (`kit_holz_door`): Pivot an der Angel (links) |
| `kit_stein` | `wall_2m` (Mauer 1 m hoch), `pillar` (Pfeiler für Ecken und Enden der Mauer), `plinth_2m` (Sockel), `chimney` (5 m), `stairs` (3 Stufen), `fountain` (Brunnen), `platform_4m` (Bahnsteig) | Treppe steigt Richtung +Z |

**Zusammensetzen (Raster 2 m, Gebäude 4 m tief):** Wände entlang X stehen auf z = ±2, Seitenwände um 90°
gedreht auf x = ±2, Eckpfosten auf den vier Ecken. Giebel auf y = 3,0; Dachabschnitte (`roof_2m`) auf
y = 2,79, Firstabdeckung auf y = 4,36, je alle 2 m entlang X. Beispiel:
[`scenes/buildings/kit_demo_hut.tscn`](../../scenes/buildings/kit_demo_hut.tscn) (4 × 4 m, Tür, zwei Fenster).

**Neues Teil anlegen:** Szene `kit_<bausatz>_<teil>.tscn` im Ordner des Bausatzes; Wurzel `StaticBody3D`
(oder `Node3D` ohne Kollision), sichtbare Teile als `MeshInstance3D` mit dem Skript `palette_mesh.gd` und
einem Feldnamen, einfache `CollisionShape3D`-Boxen. Pivot unten in der Mitte, Vorderseite −Z. Der Test
`test_art_standards.gd` prüft alles davon; der Schaukasten `tests/art/kit_showcase.tscn` zeigt das Teil
automatisch an.

## 4. Materialien, Texturen und Farbpalette

| Regel | Wert |
|---|---|
| Stil | Realistisch (E-117): echte Proportionen, Oberflächen aus Fotos oder Scans, natürliche Farben; feine Details gehören in die Textur, nicht in die Geometrie |
| Farbleitfaden | `assets/textures/palette_main.png` mit benannten Farbfeldern: Holz (hell/mittel/dunkel/verwittert), Stein, Gras, Laub (4 Jahreszeiten), Wasser, Dächer, Stoffe (Abteilungsfarben), Haut, Haare, Metall. Alle Texturen verwenden diese Farbtöne |
| Texturen | **Eine kachelbare Textur pro Oberfläche** (Holz, Stein, Rinde), von allen Bausätzen und Objekten geteilt; für Laub zwei gemeinsame Atlanten: 2'048 × 2'048 und 4'096 × 2'048 px (E-044, E-045) |
| Einzelobjekte | Standard max. 1'024 px; wichtige Objekte (Pfadiheim, Figuren) max. 2'048 px |
| Kanäle | Albedo, Normal, ORM (Occlusion/Roughness/Metallic in einer Textur gepackt) |
| Materialien | Pro Oberfläche **ein** gemeinsames Material in `assets/materials/models/`, Farbunterschiede über Vertex-Farben; Sondermaterialien (Wasser, Glas, Feuer, Laub und Gras mit Wind) nur zentral in `assets/materials/` |
| Beleuchtung | Keine eingebackenen Schatten in Texturen (leichte Umgebungsverdeckung im ORM erlaubt); Licht kommt aus der Engine |

**Umsetzung:**

| Teil | Datei |
|---|---|
| Farben (Quelle) | `data/art/palette.tres` – eine Zeile pro Gruppe, Feldnamen und Farben als zwei Listen in fester Reihenfolge |
| Palettenbild | `assets/textures/palette_main.png`, erzeugt mit `godot --headless --path . -s tools/build_palette.gd` (verlustfrei importiert, ohne Mipmaps) |
| Feldtabelle | [farbpalette.md](farbpalette.md) – Feldnamen, Hex-Farben und UV-Mitte (wird mit dem Bild erzeugt) |
| Material | `assets/materials/palette.tres` (Shader `palette.gdshader`) – **ein** Material für alle Bausätze und Weltobjekte |
| In Godot | `PaletteMesh` (`scripts/world/palette_mesh.gd`): Feldname eintragen, z. B. `swatch = &"holz_mittel"` |
| In Blender | Flächen-UVs in die Feldmitte legen (Tabelle); der Shader nimmt dann die UVs des Modells |

- Neue Farben nur **hinten an eine Zeile anhängen** – bestehende Felder nie verschieben, sonst ändern sich
  fertige Blender-Modelle. Unbenutzte Felder sind Magenta, damit falsch gelegte UVs sofort auffallen.
- Sondermaterialien bleiben Ausnahmen: Feuer, Rauch, Spuren und Wolken haben eigene Shader in
  `assets/materials/effects/` ([Effekte](../grafik/effekte.md)). Der CSG-Rohbau der Testwelt (Pfadiheim, Rampen, Felsen) behält seine Blockout-Materialien,
  bis die Welt in Block C neu gebaut wird.
- Figuren haben ein eigenes Modell mit Textur (`NpcData.model`, E-052); die Palette färbt nur noch das Halstuch der Spielfigur.

**Texturierte Modelle (E-044, E-117):** Texturen ersetzen die Palette Objekt für Objekt. Umgesetzt
sind `kit_holz` (alle 12 Teile), Tanne, Birke, Gras, Farn, kleiner Stein, Feuerstelle, Sitzbank und die Spielfigur.
Materialliste und Farbwerte: [Modelle mit Blender erstellen](../grafik/modelle-erstellen.md#texturen-statt-palette-seit-dem-stil-test).
Teile behalten Namen und Pivot, der Wechsel geht darum ohne Umbau.

## 5. Polygon-Budgets (Dreiecke) und LOD

Startwerte, werden im Stil-Test überprüft.

| Objekttyp | LOD 0 (nah) | LOD 1 | LOD 2 / Fernansicht |
|---|---|---|---|
| Spielerfigur (E-087) | 90'000, aufwendigste Kombination 135'000 | automatisch beim Import | automatisch beim Import |
| NPC (E-115) | 55'000 | automatisch beim Import | automatisch beim Import |
| Tier (gross / klein) | 8'000 / 3'000 | 3'000 / 1'000 | 800 / – |
| Baum | 8'000 | 3'000 | Impostor/Billboard oder 300 |
| Busch, Stein, Pflanze | 1'500 | 400 | – (ausblenden) |
| Bausatz-Teil | 200–2'000 | – | Gebäude als Ganzes vereinfacht |
| Gebäude (zusammengesetzt) | max. 30'000 | 8'000 | 1'500 |
| Requisit (Kiste, Eimer, Werkzeug; grosse wie Anschlagbrett bis 3'000) | 2'000 | – | ausblenden ab 40 m |
| Fahrzeug, Boot | 10'000 | 3'000 | 600 |

**LOD-Distanzen (Startwerte):** LOD 0 bis 30 m, LOD 1 bis 100 m, LOD 2 bis Sichtweite des Grafikprofils.
Umsetzung mit Godot `visibility_range` und automatischem Mesh-LOD beim Import, Vegetation mit
`MultiMeshInstance3D`.

**Spielfigur:** `player.glb` enthält alle Kleider und Frisuren (rund 104'000 Dreiecke). Gezählt wird, was sichtbar ist:
`dressed_figure` und `dressed_figure_most` in `data/art/polygon_budgets.tres`, geprüft in `tests/unit/test_character_look.gd`.

**Figuren:** Alle menschlichen Figuren teilen **ein gemeinsames Skelett** (max. 60 Knochen), damit
Animationen (Gehen, Rennen, Sammeln, Bauen …) für alle Figuren gelten. Gesteuert über einen `AnimationTree`.

**Prüfung:** Die Budgets für LOD 0 stehen nach Ordner in `data/art/polygon_budgets.tres` (der längste
passende Pfad gilt). Für Blender-Modelle gelten die Zielwerte der Tabelle oben je Bereich unter
`assets/models/<bereich>/` ([Anleitung, Abschnitt 4](../grafik/modelle-erstellen.md#4-bereiche-ordner)). `tests/unit/test_art_standards.gd` zählt die Dreiecke jeder Szene und meldet
Überschreitungen. Stand Stil-Test: Spielfigur 5'995 Dreiecke, Tanne 1'658, Birke 1'088, Feuerstelle 1'270,
Teile von `kit_holz` 28–1'106 (Schindeldach), Stein 400, Farn 144, Gras 12. Vegetation (Auftrag 3): Fichte 2'862,
Buche 1'820, alte Buche 2'104, Ahorn 1'864, Lärche 1'798, tote Tanne 1'188, Baumstamm 1'193, Strünke bis 592,
Felswand-Module bis 336, Büsche und Blumen 12–20.
Lagerbauten (Auftrag 6, erster Teil): Gruppenzelt 8'804, Materialregal 7'996, Lagerküche 5'644, Zweierzelt 5'386, Lagertor 5'276,
Werkbank 2'162, Picknicktisch 1'460, Truhe 1'364, Brückenstück 948, Kiste 696; Arbeitsstellen mit Modell haben eigene Budgets.
Bausätze (Auftrag 5): Kreuzbund 1'320, Bahnsteig 904, Tür 748, Tor 532, Mauer 228, Rundholz 116.
Sammelstellen (Auftrag 4): Steinhaufen 1'440, Totholz 1'327, Speisepilze 689, Sträucher und Kräuter 32–92. Landmarken aus gestapelten Steinen
haben ein eigenes Budget (4'000). Bäume wechseln ab 85 m (einzeln stehende ab 100–140 m) auf ein Fernbild, die übrigen Stufen macht Godot
beim Import. Gemessen auf dem Entwickler-PC (RTX 3060, 1280 × 720, Profil «Hoch», ohne VSync): im dichten Wald
113–121 FPS, sonst 193–375 FPS (Bildertour mit `-- --nur=natur --fps`). «Mittel» erreicht im Wald 146–176 FPS (vor der
letzten Anpassung der Fernbild-Distanz gemessen), «Sehr niedrig» rund 1'000 FPS.

## 6. Kollisionen

| Regel | Umsetzung |
|---|---|
| Einfache Formen bevorzugen | Box, Kapsel, Zylinder (`BoxShape3D`, `CapsuleShape3D`, `CylinderShape3D`) |
| Komplexe statische Objekte | Vereinfachtes Kollisionsmodell aus wenigen Boxen oder eine konvexe Hülle (`ConvexPolygonShape3D`) |
| Gelände | Eigene, vereinfachte Kollisionsfläche (`ConcavePolygonShape3D`) – nur für statisches Gelände |
| Kleine Requisiten | Keine Kollision, wenn man nicht darauf steht oder damit interagiert |
| Blender-Export | Vereinfachte Kollisionsobjekte als eigene Meshes mit Endung `-convcolonly` (konvex) bzw. `-colonly`; Godot erzeugt daraus beim Import unsichtbare Kollision. Hilfsobjekte mit `-noimp` werden nicht importiert. Kein `-col` auf dem sichtbaren Modell (zu viele Kollisionsdreiecke) |
| Kollisionsebenen | 1 Welt, 2 Spieler, 3 NPCs, 4 Interaktion, 5 Bauzonen, 6 Wasser (Belegung in `project.godot` benannt) |

## 7. Interaktionspunkte

| Regel | Umsetzung |
|---|---|
| Jedes interaktive Objekt | Hat einen Kindknoten `InteractionArea` (`Area3D`, Kollisionsebene 4) mit dem Skript `interactable.gd` |
| Interaktionsradius | Standard 1,5 m (Wert in `data/balancing/world.tres`, pro Objekt überschreibbar) |
| Position | `Marker3D` mit Namen `InteractionPoint`: dort steht die Figur während der Aktion |
| Blickrichtung | `InteractionPoint` zeigt mit −Z zum Objekt |
| Mehrere Benutzer | Mehrere Punkte `InteractionPoint1`, `InteractionPoint2` … (z. B. Werkbank für 2, Feuerstelle für 6) |
| Anzeige | Hinweis «[E] Benutzen» erscheint automatisch aus dem Anzeigenamen des Objekts |

## 8. Dateinamen und Ordner

- Kleinbuchstaben mit Unterstrich, englisch: `kit_holz_wall_2m.glb`, `npc_baker.tscn`, `tree_spruce_01.glb`.
- Blender-Quelldatei neben dem Export: `assets/models/source/<name>.blend` → `assets/models/<bereich>/<name>.glb`.
  Erzeugt von `tools/blender/<bereich>/make_<name>.py`; Ablauf und Bereiche: [Modelle mit Blender erstellen](../grafik/modelle-erstellen.md).
  `assets/models/source/` hat eine `.gdignore`, damit Godot die `.blend`-Dateien nicht selbst importiert.
- Ein Objekt pro `.glb`-Datei (ausser Bausatz-Sammeldateien).
- Jede fremde Datei zuerst in [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) eintragen.

## 9. Prüfliste für ein neues Objekt

1. Massstab und Pivot korrekt (Abschnitte 1–2)?
2. Textur im Bausatz-Atlas oder unter der Grössengrenze, Farbleitfaden eingehalten (Abschnitt 4)?
3. Unter dem Polygon-Budget, LOD vorhanden (Abschnitt 5)?
4. Einfache Kollision (Abschnitt 6)?
5. Interaktionspunkt gesetzt, falls interaktiv (Abschnitt 7)?
6. Dateiname und Ordner korrekt, Lizenz eingetragen (Abschnitt 8)?

`tests/unit/test_art_standards.gd` prüft automatisch Dreiecke (alle Modelle), Dateinamen (alle Szenen) und
für Bausatz-Teile zusätzlich Pivot und Palette. `tests/unit/test_blender_models.gd` prüft die Kette aus Blender
(Massstab, Pivot, Achsen, Kollision an der Referenzfigur; Palettenmaterial bei allen `.glb`). `tests/unit/test_art_palette.gd` prüft, ob Palettenbild und
Daten zusammenpassen.
