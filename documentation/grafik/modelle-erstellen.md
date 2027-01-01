# Modelle mit Blender erstellen und ins Spiel bringen

Diese Anleitung beschreibt die Kette **Blender-Skript → `.glb` → Godot**. Sie gilt für alle 3D-Modelle aus dem
[Copilot-Auftrag](copilot-auftrag-objekte.md). Die verbindlichen Regeln (Massstab, Pivot, Budgets, Kollision)
stehen in den [Produktionsstandards](../architecture/produktionsstandards.md), die Entscheidung dazu in E-040.

Stand: Dezember 2026, Auftrag 0 (Werkzeuge) und Auftrag 1 (Stil-Test, 10 Objekte, E-044) umgesetzt.
So sieht das Ergebnis aus: [Modelle von nahem](stiltest_ergebnis/modelle_nah.jpg), [Figur und Bewegungen](stiltest_ergebnis/figur_bewegungen.jpg),
[Lagerwiese](stiltest_ergebnis/spiel_lager_wiese.jpg), [Waldweg](stiltest_ergebnis/spiel_waldweg.jpg).

---

## 1. Überblick

```text
tools/blender/<bereich>/make_<name>.py     Python-Skript, baut das Modell (Masse als Konstanten oben)
        │  python tools/blender/build_models.py <name>
        ▼
assets/models/source/<name>.blend          Blender-Quelldatei (zum Anschauen und Nachbessern)
assets/models/<bereich>/<name>.glb         Export für Godot
assets/models/<bereich>/<name>.glb.import  Godot-Importeinstellungen (beim ersten Export angelegt)
        │  Godot-Editor öffnen  oder  build_models.py --import
        ▼
Godot: Szene aus der .glb, Palettenmaterial eingesetzt, Kollision aus «-colonly»-Objekten
        │
        ▼
Prüfung: GUT-Tests (Budgets, Pivot, Material) und Schaukasten tests/art/model_showcase.tscn
```

| Datei | Aufgabe |
|---|---|
| `tools/blender/lib/model_export.py` | Gemeinsame Hilfen für alle Modellskripte (läuft in Blender): leere Szene in Metern, Farbfelder der Palette, einfache Formen, Kollisionsbox, Export |
| `tools/blender/lib/model_shapes.py` | Formen mit Texturen: Bretter, Stämme, Steine, Blattkarten (Klasse `Part`) |
| `tools/blender/lib/plant_shapes.py` | Pflanzen: Nadelbaum (`Conifer`), Laubkrone aus Ballen (`Blob`, `crown`), Wurzeln, gekreuzte Karten, Moos, Baumpilze |
| `tools/blender/lib/plant_growth.py` | Teile gewachsener Pflanzen (E-119): Blatt, Stängel, Blüte, Glocke, Frucht, Entfernungsstufen; `TUFTS` = kleine Pflanzen für Häuser und Beete |
| `tools/blender/lib/grown_plants.py` | Baupläne ganzer Pflanzen: Brombeere, Wiese, Alpenblumen, Schilf, Springkraut, Seerose, Beerenstrauch, Nesseln, Kräuter |
| `tools/blender/lib/soft_shapes.py` | Weiche Formen (E-119): Polster, Kissen, Stoffbahn, Bettdecke, Kleidungsstück, Sitzsack, Hängematte |
| `tools/blender/lib/item_plans.py` | Baupläne der Fische (Umriss, Flossen, Augen), Masse von Gitarre und Kompass (E-120); Modell und Bild lesen dieselben Zahlen |
| `tools/blender/lib/food_shapes.py` | Apfel, Brot, Zopf, Guetzli, Stoffrolle, Halstuch, Beeren, Gemüsekorb und Harz mit Farbe pro Punkt (E-120, E-121) |
| `tools/blender/lib/gear_shapes.py` | Kleine Geräte mit runden Kanten (E-121): `plate` (Platte oder Klinge), `limb` (runder Strang), `wall` (Drehkörper mit Relief) |
| `tools/blender/lib/mask_shapes.py` | Masken aus Pappmaché (E-120): `FACES` beschreibt pro Maske Erhebungen, bemalte Flecken und Ohren |
| `tools/textures/build_item_pictures.py`, `item_drawings.py` | Fischhaut, Flossen, Gitarrendecke und Kompassplatte gerechnet, dazu Karte und Postkarte (Atlas `item_pictures`) |
| `tools/textures/build_hiking_map.py` | Wanderkarte aus dem echten Gelände des Spiels; Höhen, Wald und Wege liefert `tools/world/export_map_data.gd` |
| `tools/textures/build_wall_pictures.py`, `build_owl_picture.py` | Fotos für die Bilderrahmen im Heim (Atlas `wall_pictures`); die Eule ist aus einzelnen Federn gerechnet |
| `tools/textures/build_plant_parts.py` | Blätter, Blüten und Stängel für die gewachsenen Pflanzen (Atlas `plant_parts`) |
| `tools/blender/lib/atlas_cells.py` | Welche Pflanze liegt in welchem Feld der Laub-Atlanten |
| `tools/blender/lib/house_model.py`, `house_shapes.py`, `annex_shapes.py` | Häuser: Wände mit Öffnungen, Fenster, Dächer, Anbauten |
| `tools/blender/lib/impostor.py` | Fernbild für Bäume: zwei gekreuzte Flächen mit einem Foto des Modells |
| `tools/blender/lib/figure.py` | Figuren: Körper aus Querschnitten, Skelett, Animationen |
| `tools/blender/lib/person_sheet.py` | Liest ein Konzeptblatt mit drei Ansichten: Umrisse, Masse, Umfärben, Textur aus drei Blickrichtungen |
| `tools/blender/lib/person.py`, `person_gear.py` | Baut aus dem Blatt eine Person; Halstuch, Hut, Bäckermütze, Brille, Feldstecher, Zopf |
| `tools/blender/lib/scarf_knot.py` | Freundschaftsknoten am Halstuch, für Spielfigur und Leute (E-090) |
| `tools/blender/lib/figure_moves.py` | Fortbewegung aller Figuren (stehen, gehen, rennen, springen), auch gebückt für Ältere |
| `tools/blender/lib/figure_actions.py`, `body_pose.py` | Tätigkeiten und Gesten; `BodyPose` beugt Arme und Beine so, dass Hand oder Fuss an einem Ort ist |
| `tools/blender/lib/figure_crafts.py` | Arbeiten mit Werkzeug: melken, scheren, schneiden, rechen, misten, bürsten (E-139) |
| `tools/textures/build_natural_surfaces.py` | Holz, Rinde, Stein, Stoff, Seil, Metall und Leder als natürliche Oberflächen (E-118). Nur einzelne: ` -- rubble rope` anhängen |
| `tools/textures/build_model_textures.py` | Laub-Atlas aus den Konzeptbildern und gemeinsame Helfer (laden, speichern, weichzeichnen) |
| `tools/textures/build_human_details.py` | Haarsträhnen sowie Poren, Lippenrillen und Falten der Gesichter (E-118) |
| `tools/blender/lib/human_strands.py` | Haare und Bärte aus einzelnen Strähnen, weiche Schatten in den Eckenfarben |
| `tools/textures/build_house_textures.py` | Putz, Dachziegel, Schiefer und Pflastersteine aus den Bildern der Orte |
| `tools/textures/build_plant_atlas.py` | Schneidet Büsche, Blumen, Schilf … aus den Konzeptblättern und baut Pflanzen-, Sammelstellen- und Schmuck-Atlas |
| `tools/textures/build_character_texture.py` | Macht aus dem Konzeptblatt einer Figur ihre Textur (vorn und hinten) |
| `assets/materials/models/<name>.tres` | Godot-Materialien der Modelle; der Name steht im Modellskript |
| `tools/blender/build_models.py` | Startet Blender ohne Fenster für jedes Modellskript (läuft mit dem normalen Python) |
| `tools/import/model_import.gd` | Godot-Nachbearbeitung beim Import: setzt die Materialien, die Sichtweiten der Fernbilder und färbbare Teile (Halstuch) ein und rechnet die gemalten Farben nach sRGB um |
| `tools/blender/reference/make_ref_figure_170.py` | Referenzfigur 1,70 m – Vorlage für neue Skripte und Test der ganzen Kette |
| `tests/unit/test_blender_models.gd` | Prüft Massstab, Pivot, Achsen, Kollision und Material |
| `tests/unit/test_art_standards.gd` | Prüft Dreiecke und Dateinamen aller Modelle (auch in Unterordnern) |
| `tests/art/model_showcase.tscn` | Schaukasten: alle Modelle neben der Referenzfigur, Mittag/Abend/Nacht, fern/nah |
| `data/art/polygon_budgets.tres` | Dreieck-Budgets pro Ordner – **hier** ändern, nicht im Code |

---

## 2. Einrichtung (einmalig)

| Programm | Pfad auf dem Entwicklungs-PC | Anderer Pfad? |
|---|---|---|
| Blender 5.3.1 | `D:\Programme\Blender\blender.exe` | Umgebungsvariable `SCOUTGAME_BLENDER` setzen |
| Godot 4.8 (Konsole) | `D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe` | Umgebungsvariable `SCOUTGAME_GODOT` setzen |
| Python 3.9 oder neuer | im Pfad (`python`) | – |

Blender braucht keine Erweiterungen: Der glTF-Export ist eingebaut. Die Skripte starten Blender mit
`--factory-startup`, eigene Blender-Einstellungen stören also nicht.

---

## 3. Befehle

Alle Befehle im Projektordner ausführen.

```powershell
python tools/blender/build_models.py
```
Baut **alle** Modelle neu.

```powershell
python tools/blender/build_models.py birch fern --import
```
Baut nur die Skripte, deren Name `birch` oder `fern` enthält, und lässt Godot sie danach importieren.

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s addons/gut/gut_cmdln.gd
```
Alle Tests. Neue `.glb` müssen vorher importiert sein (`--import` oben oder einmal den Editor öffnen).

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . res://tests/art/model_showcase.tscn
```
Schaukasten im Fenster. Mit `-- --einzeln` am Ende zeigt er jedes Modell einzeln und formatfüllend. Bilder erzeugen und weitere Möglichkeiten: siehe Kopf von `tests/art/model_showcase.gd`.

```powershell
& "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_model_textures.py
```
Erzeugt die Texturen der Modelle neu (nötig, wenn ein Konzeptbild oder eine Farbe geändert wurde). Für die Figur
heisst das Skript `build_character_texture.py`.

Die Ausgabe von `build_models.py` nennt pro Modell die Anzahl Dreiecke, z. B.
`[model_export] assets/models/reference/ref_figure_170.glb: 220 Dreiecke`.

---

## 4. Bereiche (Ordner)

Ein Bereich ist ein Ordner unter `tools/blender/` und unter `assets/models/` (gleicher Name). Die Ordner sind
englisch wie der übrige Code; die Spalte «Bilder» nennt den passenden Ordner in `documentation/grafik/bilder/`.

| Bereich | Bilder | Inhalt | Budget LOD 0 (Dreiecke) |
|---|---|---|---|
| `vegetation` | `vegetation/`, `stiltest/` | Bäume (`tree_…`), Büsche, Pflanzen, Steine | Bäume 8'000, Rest 1'500 |
| `gathering` | `sammeln/` | Sammelstellen mit `Full`, `Depleted`, `Base` | 8'000; Beerenstrauch 14'000 |
| `kits` | `bausatz/` | Bausatz-Teile (ersetzen `scenes/buildings/kits/…` unter gleichem Namen) | 2'000 |
| `buildings` | `bauten/`, grosse Teile aus `requisiten/` | Baubare Gebäude, Lagerbauten, Sägerei, Backofen, Kletterwand | 30'000 |
| `places` | `orte/` | Dorfhäuser, Bahnhof, Alp, Landmarken | 42'000 |
| `props` | `requisiten/` | Requisiten (Kiste, Eimer, Laterne, Anschlagbretter, Holzofen …) | 2'000; Kletterwand, Futterkrippe, Ofen 3'000 |
| `vehicles` | `orte/`, `requisiten/` | Zug, Kanu, Ruderboot | 10'000; Zug 28'000 |
| `items` | `gegenstaende/` | Gegenstände (Werkzeuge: Pivot am Griff, sonst unten in der Mitte) | 1'500; einzelne bis 2'700 |
| `characters` | `figuren/` | Spielerfigur, Kleidung; NPCs (`npc_…`) | 15'000; NPCs 16'500; Spielfigur eigenes Budget |
| `animals` | `tiere/` | Tiere (`animal_…`) | 8'000; kleine Tiere 3'000 |
| `reference` | – | Referenzfigur, Massstab-Hilfen (nicht im Spiel) | 2'000 |

Budgets stehen in `data/art/polygon_budgets.tres` (der längste passende Pfad gilt). LOD 1 und 2 erzeugt Godot
beim Import automatisch (`meshes/generate_lods`).

---

## 5. Ein neues Modell anlegen

1. **Skript kopieren:** `tools/blender/reference/make_ref_figure_170.py` nach
   `tools/blender/<bereich>/make_<name>.py`. Der Name ist englisch, klein, mit Unterstrichen und gleich wie die
   spätere `.glb` (z. B. `make_tree_birch.py` → `tree_birch.glb`).
2. **Masse als Konstanten** oben ins Skript schreiben (in Metern). So lässt sich das Modell später ändern,
   ohne den Bauteil-Code zu lesen.
3. **Formen bauen** mit den Hilfen aus `model_export` (Kürzel `mx`):

   | Hilfe | Was sie macht |
   |---|---|
   | `mx.new_scene()` | Leere Szene, metrisch, Massstab 1,0 |
   | `mx.add_box(name, (x, y, z), ort, swatch=…)` | Quader; `ort` = Mitte der Unterseite |
   | `mx.add_cylinder(name, radius, höhe, ort, vertices=12, swatch=…)` | Stehender Zylinder |
   | `mx.add_sphere(name, radius, mitte, segments=12, swatch=…)` | Kugel |
   | `mx.set_swatch(objekt, "holz_mittel", faces=[…])` | Färbt das Objekt oder einzelne Flächen mit einem Farbfeld |
   | `mx.add_collision_box(name, (x, y, z), ort)` | Unsichtbare Kollisionsbox |
   | `mx.export_model(name, bereich)` | Speichert `.blend`, exportiert `.glb`, legt die Importdatei an |

   Für Formen, die es als Hilfe nicht gibt, steht die ganze Blender-Python-Schnittstelle (`bpy`, `bmesh`) zur
   Verfügung. Wichtig ist nur, dass jede sichtbare Fläche zum Schluss ein Farbfeld hat (`set_swatch`).
4. **Bauen:** `python tools/blender/build_models.py <name> --import`.
5. **Prüfen:** Tests laufen lassen, Schaukasten anschauen (Massstab neben der Referenzfigur, Mittag/Abend/Nacht).
6. **Einbauen:** Platzhalter-Szene durch das Modell ersetzen – gleicher Name, Pivot, Grundmass und Node-Pfade
   (`InteractionArea`, `InteractionPoint`, Kollision). Das geschieht pro Auftrag.

---

## 6. Regeln für Blender-Modelle

| Regel | Umsetzung |
|---|---|
| Einheit | 1 Blender-Einheit = 1 m (setzt `new_scene()`) |
| Oben | Blender Z, in Godot Y (der Export rechnet um) |
| **Vorderseite** | In Blender nach **+Y** (Ansicht «Hinten», Strg + Numpad 1), damit sie in Godot nach −Z zeigt. Der Test prüft das an der Nase der Referenzfigur |
| Pivot | Weltursprung = unten in der Mitte. Türen/Tore an der Angel, Gegenstände am Griff |
| Farben | Ein Material `palette`; die UVs jeder Fläche zeigen auf die Mitte eines Farbfeldes ([Feldtabelle](../architecture/farbpalette.md)). Godot ersetzt das Material beim Import durch `assets/materials/palette.tres` |
| Kollision | Eigene Objekte mit Endung `-colonly` (Box/Form) oder `-convcolonly` (konvexe Hülle); sie werden unsichtbar. Hilfsobjekte mit `-noimp` werden nicht importiert. Kleine Requisiten ohne Kollision |
| Zustände | Kindobjekte `Full` (voll), `Depleted` (abgesammelt), `Base` (immer sichtbar) bei Sammelstellen bzw. `Stage1_Foundation`, `Stage2_Walls`, `Stage3_Roof` (Bauten) |
| Dateinamen | Klein, englisch, Unterstriche: `tree_birch.glb`; die Quelle heisst gleich (`tree_birch.blend`) |

### Texturen statt Palette (seit dem Stil-Test)

Der **Name des Materials** im Modellskript entscheidet: `palette` = Farbfelder wie bisher, jeder andere Name =
`assets/materials/models/<name>.tres`. Fehlt die Datei, meldet der Import einen Fehler.

Seit E-118 rechnet `build_natural_surfaces.py` fast alle Oberflächen neu (`<name>_albedo.jpg`, `_normal.jpg`, `_orm.jpg`). Namen und Einteilung sind gleich geblieben, die
Konzeptbilder in der Tabelle sind nur noch die Herkunft der Einteilung. Neu dazu: `metal`, `lacquer` (Farbanstrich), `leather`, `smooth` und `crystal`. In den Skripten wählt
`"tinted"` selbst zwischen Lack, Metall und glatt, je nach Farbe.

| Material | Textur aus | Verwendet für |
|---|---|---|
| `planks` | `stiltest/kit_holz_planks_texture.png` | Bretter, Balken, Schindeln (Textur zeigt 6 Bretter; `strip` 0–5 wählt eines) |
| `wood_end` | gerechnet (Jahrringe) | Schnittflächen von Stämmen |
| `rock` | Ausschnitt aus `rock_small_concept.png` | alle Steine |
| `bark_fir`, `bark_birch`, `bark_beech` | `vegetation/bark_…_texture.png` | Stämme |
| `wood_dead` | `bark_fir_texture.png`, entfärbt | Totholz, Splitter |
| `moss` | Ausschnitt aus `moss_patch_concept.png` | Moospolster, Oberseite der Felswände |
| `cliff` | Streifen aus `rock_cliff_kit_style.png` | Felswand-Baukasten |
| `rubble` | `bausatz/kit_stein_rubble_texture.png` | Bruchsteinmauer; eine Wiederholung = 2 × 2 m (`ms.rubble`) |
| `log_peeled` | ein Brett aus `kit_holz_planks_fresh_texture.png` | geschälte Rundhölzer, Pflöcke, Sprossen |
| `rope` | ein Seil aus `kit_pionier_rope_texture.png` | Seilbünde |
| `canvas` | `bausatz/kit_pionier_canvas_texture.png` | Blachen, Zelte |
| `cloth` | dasselbe Bild, entfärbt | Wimpel; die Farbe kommt aus den Vertex-Farben |
| `planks_dark`, `planks_fresh` | `bausatz/kit_holz_planks_*_texture.png` | dunkle alte und helle neue Bretter, gleich aufgeteilt wie `planks` (`ms.board(…, material="planks_dark")`); hell auf der Werkbank, dunkel noch nicht verwendet |
| `shingles` | `bausatz/kit_holz_shingles_texture.png` | Schindeldächer von Materialregal und Holzunterstand (`cs.shingle_slope`); eine Wiederholung = 1,6 m |
| `water_basin` | – (Farbe) | Wasser in Brunnen und Becken |
| `decor` | `bausatz/kit_holz_details_style.png` | Geranien (Atlas mit 1 Feld, erweiterbar) |
| `foliage` | `vegetation/leaves_cards_2d.png` | Tannenäste, Birkenlaub, Farn, Gras (ein Atlas mit 2 × 2 Feldern) |
| `plants` | Konzeptblätter in `vegetation/` | Buchen-, Ahorn- und Lärchenlaub, Büsche, Blumen, Schilf, Springkraut, Seerose (Atlas mit 8 × 4 Feldern) |
| `gathering` | Konzeptblätter in `sammeln/` | Beerenstrauch, Brennnesseln, Kräuter, voll und abgesammelt (Atlas mit 4 × 2 Feldern) |
| `window_glass` | – | Fensterscheiben |
| `char_scout_teen` | `stiltest/char_scout_teen_concept.png` | Pfadi-Figur |

- **Farben anpassen:** Tabelle `SURFACES` (Oberflächen) und die Zeilen am Ende von `build_foliage_atlas()` (Laub) in
  `build_model_textures.py`. Danach das Skript neu ausführen, die Modelle bleiben unverändert.
- **Farbunterschiede in einem Modell** (rote Schindeln, graue Läden, Moos) kommen aus Vertex-Farben, die die Textur
  einfärben. Beim Laub bedeutet Rot «schwingt im Wind», Grün «Helligkeit» und Blau 0 «gekreuzte Karte». Werte über 1
  gehen beim Export verloren: Vertex-Farben können nur abdunkeln.
- **Wind, Gegenlicht, Farbunterschied zwischen Pflanzen:** Werte in den Materialien `foliage.tres` und
  `plants.tres` (`wind_strength`, `wind_speed`, `backlight_color`, `variation`).
- **Laub vor der Kamera** löst sich in ein Punktraster auf, damit man die Figur im Wald sieht (`near_fade`: ganz weg bis
  1,5 m, ganz da ab 4 m; nur Laub höher als `near_fade_height`, also nicht Gras und Blumen).

### Lagerbauten: wiederkehrende Formen

`tools/blender/lib/camp_shapes.py` (Kürzel `cs`) enthält alles, was an Lagerbauten immer wieder vorkommt:

| Hilfe | Was sie macht |
|---|---|
| `cs.log(part, a, b, radius, rng, foot=0.3)` | Rundholz von a nach b; `foot` = so hoch wächst Moos |
| `cs.beam(part, a, b, (breite, dicke), rng, richtung)` | Kantholz oder Brett von a nach b |
| `cs.wrap(…)`, `cs.cross(…)` | Seil um ein Holz gewickelt, Kreuzbund |
| `cs.guy_line(…)`, `cs.stake(…)` | Abspannseil mit Hering |
| `cs.sheet(part, form, spalten, reihen, …)` | Stoffbahn aus einer Funktion `form(s, t)`, von beiden Seiten sichtbar |
| `cs.crate(…)`, `cs.coil(…)`, `cs.bolt(…)` | Kiste, Seilrolle, Schraubenkopf |
| `cs.shingle_slope(…)` | Dachfläche aus überlappenden Schindelreihen |

| Skript in `tools/blender/buildings/` | Modelle | Szenen |
|---|---|---|
| `make_workbench.py` | `workbench` | `scenes/interactables/workbench.tscn` |
| `make_tents.py` | `tent_2p`, `tent_group`, `tent_2p_bad` | `scenes/buildings/camp/`, Biwak der endlosen Geschichte |
| `make_camp_poles.py` | `camp_gate`, `flagpole`, `pennant_line` | `scenes/buildings/camp/` |
| `make_camp_kitchen.py` | `camp_kitchen` | `scenes/interactables/task_camp_kitchen.tscn` |
| `make_chest.py` | `chest_personal`, `crate`, `rope_coil` | `task_chest.tscn`, `task_crate.tscn`, Seilbrücke |
| `make_storage.py` | `storage_rack`, `woodpile` | `scenes/guilds/department_storage.tscn`, `task_woodpile.tscn` |
| `make_rest_place.py` | `picnic_table`, `shelter` | `scenes/buildings/camp/` |
| `make_suspension_bridge.py` | `suspension_bridge_anchor`, `…_section`, `…_ropes` | `scripts/coop/rope_bridge.gd` legt die Stücke aus |

- **Fahne:** `Model/FlagTop` und `Model/FlagBottom` sind `PaletteMesh`; ihr `swatch` bestimmt die Farbe.
- **Truhe:** Der Deckel `Lid` ist ein eigenes Objekt; `scripts/interaction/chest_lid.gd` klappt ihn auf (Winkel und Dauer am Node `LidMover`).
- **Arbeitsstelle ohne eigenes Aussehen:** `scenes/interactables/task_point.tscn` (Abwaschtrog, Lagerfahne).

### Grosse Bauten in Etappen

`tools/blender/lib/building_shapes.py` (Kürzel `bs`) baut Gebäude, die im Spiel Etappe für Etappe wachsen (E-048):

| Hilfe | Was sie macht |
|---|---|
| `bs.Stage("Stage1_Foundation")` | Eine Etappe: ein Objekt im Modell mit eigener Kollision. `box(…)` und `slope(…)` fügen Kollisionsformen hinzu, `build()` schliesst ab |
| `bs.flight(…)` | Treppenlauf mit Wangen und Tritten; die Kollision ist eine glatte Rampe |
| `bs.railing(…)`, `bs.deck(…)`, `bs.brace(…)` | Geländer, Bretterboden, Strebe |
| `bs.wall_boards(…)`, `bs.wall_planks(…)`, `bs.window(…)`, `bs.door(…)`, `bs.gable_roof(…)` | Wände, Fenster, offene Türe, Satteldach |

| Skript | Modell | Szene |
|---|---|---|
| `buildings/make_lookout_tower.py` | `lookout_tower` | `scenes/buildings/aussichtsturm.tscn` |
| `buildings/make_treehouse.py` | `treehouse` | `scenes/buildings/baumhaus.tscn` |
| `vegetation/make_tree_treehouse.py` | `tree_treehouse` (gleicher Nullpunkt wie das Baumhaus) | `scenes/world/nature/tree_treehouse.tscn` |
| `buildings/make_forest_hut.py` | `forest_hut` | `scenes/buildings/waldhuette.tscn` |
| `buildings/make_sewing_table.py` | `sewing_table` | `scenes/buildings/naehtisch.tscn` |

- **Kopffreiheit:** Die Figur ist rund 1,8 m hoch. Über jeder Treppenstufe braucht es 1,9 m Luft, auch hinter der Figur
  (`HOLE_Y` beim Turm). `tests/integration/test_large_buildings.gd` läuft den ganzen Weg ab.

### Häuser und Dorf

`tools/blender/lib/house_model.py` baut ein geschlossenes Haus in wenigen Zeilen (E-049). Masse in Metern; Wände
heissen `front`, `back`, `left`, `right`, und auf jeder Wand gilt: x nach rechts (von aussen gesehen), z nach oben.

```python
house = House("lw_house_a", 77, (3.1, 2.8), 2.7, 5.2)     # Name, Zufallszahl, halbe Breite/Tiefe, Traufe, First
house.door("front", 0.0, 1.0, 2.1)                        # Seite, x, Breite, Höhe
house.window("front", -1.9, 1.0, 0.9, 1.0, WindowStyle(shutters=GREEN, flowers=True))
house.wall(0.0, house.eave, PLASTER)                      # Wandstück von–bis; Öffnungen werden ausgespart
house.fill_holes(PLASTER)                                 # Leibungen, Fenster, Türen einsetzen
house.roof(BROWN)
house.chimney(-1.5, -0.8)
house.export()
```

| Datei | Inhalt |
|---|---|
| `lib/house_shapes.py` (`hs`) | Holzfarben (`WARM`, `GREEN` …), Wände, Balken, Fenster, Läden, Türen, Sockel, Dächer, Kamin, Gaube |
| `lib/annex_shapes.py` (`ax`) | Balkon, Vordach, Pultdach, Markise, Dachrinne, Laterne, Brennholz, Bank, Blumenbeet, Marktware |
| `places/make_village_houses.py` | 11 Häuser von Lindwil. Nur einzelne bauen: Umgebungsvariable `HOUSES=bakery,shop` |
| `places/make_village_square.py` | Brunnen `lw_fountain`, Marktstand `lw_market_stall`, Pflaster `lw_plaza` |

- **Farben:** Gestrichenes Holz und Stoff mit `hs.paint(r, g, b)` angeben (Werte wie im Bildbearbeitungsprogramm).
  Eckenfarben sind in glTF linear; ohne Umrechnung wirkt alles ausgebleicht.
- **Grosse Dächer** sind der teuerste Teil. `LARGE_TILES` nimmt grössere Ziegel und spart rund 15 % der Dreiecke.

### Pfadiheim: ein begehbares Haus

`places/make_scout_hut.py` baut das Falkennest in fünf Modellen mit gleichem Nullpunkt (E-050). Die Aussenseite gibt
es verfallen und renoviert, **ohne** Kollision. Der Raum (`scout_hut_room`) enthält die ganze Kollision: Wände mit
Türloch, Boden, Decke, Dach. So bleibt das Haus gleich begehbar, egal welche Aussenseite man sieht.

- Zusammengesetzt wird es in `scenes/world/places/falkennest.tscn`. Der Knoten `Outside` (`QuestVariant`) schaltet nach
  der Quest `quest_id` um. Jede Figur sieht den Stand ihrer eigenen Geschichte.
- Ein weiteres begehbares Haus: `HALF`, `WALL`, `CEILING`, `DOOR` und `WINDOWS` anpassen; die Türöffnung muss mindestens
  1.2 m breit und 2.1 m hoch sein, sonst bleibt die Figur hängen.
- Bilder: Bildertour mit `--nur=heim`.

### Wegmarken und Waldorte

`places/make_waymarks.py` baut Hochsitz, Fuchsbau, drei Steinmänner, Wegweiser, Wegkreuz, Aussichtskanzel und Bachsteg
(nur einzelne: Umgebungsvariable `WAYMARKS=fox_den`). Bilder: Bildertour mit `--nur=wegmarken`.

- **Neuer Wegweiser:** in `scenes/world/tannental.tscn` einen Knoten unter `Wegmarken` kopieren, verschieben und im
  Inspector bei `Destinations` die Ziele eintragen (Name und Ort x, z). `trail_sign.gd` rechnet Richtung und Meter aus.
- **Neuer Hochsitz:** `scenes/world/places/hochsitz.tscn` ist mit Leiter fertig; mit `Placer(...)` in `make_world.py` setzen.
- **Neuer Steg:** zwei kleine Terrain-Flächen (`pads`) mit der Höhe `BRIDGE_Y` halten die Ufer gleich hoch.

### Alp, See, Schlucht und Bahn

`make_alp.py` (Wohnhaus, Stall, Käserei, Hofladen, Trog, Bootsverleih; einzeln mit `ALP=barn`), `make_lake.py` (Steg,
Badeplatz, Absperrseil, Volleyballfeld), `make_station.py` (Bahnhof, Gleise, Zug) und `make_gorge.py` (Schlucht mit
Wasserfall, Brückenruine), alle in `places/`. Bilder: Bildertour mit `--nur=orte`.

- **Schlucht verändern:** Verlauf, Breite und Tiefe stehen in `tools/world/terrain_shape.py` (`GORGE`). Danach **beides**
  laufen lassen: `python tools/world/make_world.py .` (gräbt den Boden) und `build_models.py make_gorge --import` (Felsen).
- **Wasserfall:** Die Netz-Koordinate v zählt die Sekunden ab der Kante; damit fliesst der Shader (`waterfall.gdshader`).
- **Gleise:** `rail_straight` ist 16 m lang (Mitte im Ursprung). `rail_switch` und `rail_curve` haben denselben Ursprung und
  führen zusammen auf ein 4.5 m entferntes Nebengleis. Das Schotterbett ist ein Weg mit der Farbe `kies`.
- **Modell geht in die Wiese über:** Material `terrain_ground` benutzen; die Vertex-Farbe mischt Gras (rot), Waldboden
  (grün) und trockenes Gras (blau).
- **Bergpanorama:** `tools/textures/build_panorama.py` schneidet das Bild zu. Grösse, Höhe und Dunst stehen am Knoten
  `Panorama` in `tannental.tscn`.

### Requisiten

Die Skripte liegen in `tools/blender/props/`, gemeinsame Formen (Drehkörper, Flächen, umrissene Bretter, Strohballen,
Leder, kleine Dächer) in `tools/blender/lib/prop_shapes.py`. Bilder: [Ergebnis](requisiten_ergebnis/requisiten.jpg),
Bildertour mit `--nur=requisiten`.

| Skript | Modelle |
|---|---|
| `make_storage_props.py` | Fass, Eimer, Sack, Milchkanne, Heuballen, Briefkasten |
| `make_farm_tools.py` | Schubkarre, Heugabel, Rechen, Besen, Sägebock, Glockengestell |
| `make_boards.py` | Infotafel mit Talkarte, vier Anschlagbretter, OL-Posten, Sammelstelle |
| `make_lights.py` | Sturmlaterne, Laternenpfosten, Wandfackel |
| `make_sports_props.py`, `make_boats.py` | Zielscheibe, Tor, Kletterwand; Kanu, Ruderboot, Paddel |
| `make_workshops.py`, `make_cosy_props.py` | Sägerei, Holzofen, Teigtisch; Schatztruhe, Abfall, Sessel |
| `make_pranks.py` | Zahnpasta an der Klinke, Kuhglocke am Rücken, Schnauz (ohne Konzeptbild) |
| `make_farm_props.py`, `make_lake_finds.py` | Misthaufen, Futtertrog; versunkene Glocke (ohne Konzeptbild) |
| `make_trail_props.py` | Leiter, Äste, Wegzeichen, Rastholz, Futterkrippe, Gipfelbuch, Grenzstein, Storchennest, Wimpelstange (ohne Konzeptbild, ersetzen die letzten Klötzchen) |

- **Etwas in die Welt stellen:** in `tools/world/make_world.py` eine Zeile in `decoration` ergänzen (Name, Modell, x, z,
  Blickrichtung), dann `python tools/world/make_world.py .`. Im Gelände ohne ebenen Platz: Knoten in `tannental.tscn`
  mit der Gruppe `snap_to_ground` (Beispiel `OrienteeringPosts`).
- **Karte auf der Infotafel:** `tools/textures/build_valley_map.py` schneidet `2d/valley_map_2d.png` zu.
- **Titel auf der Infotafel:** lange Titel werden automatisch kleiner geschrieben (`info_sign.gd`, `TITLE_WIDTH`).
- **Achtung, Bilder vertauscht:** Im Ordner `requisiten/` sind einige Bilder um einen Platz verschoben benannt
  (`torch_wall` zeigt die Laterne, `mailbox` die Fackel, `crate` den Briefkasten, `barrel` die Kiste, `bucket` das Fass,
  `sack` den Eimer, `milk_can` den Sack; `lantern` zeigt ein Haus). Für die Milchkanne gibt es kein Bild; sie ist frei gebaut.

### Gegenstände und Icons

Zu jedem Gegenstand gehören ein **Icon** (`assets/icons/items/<id>.png`, 512 × 512) und ein **Modell**
(`assets/models/items/<id>.glb`). Beide stehen in der Gegenstandsdatei `data/items/<id>.tres` (Felder `icon`, `model`).
Fenster zeigen das Icon mit `ItemIcon.create(item, size)`. Bilder: [Ergebnis](gegenstaende_ergebnis/fenster_und_stube.jpg),
Bildertour mit `--nur=gegenstaende`.

- **Icon aus einem gemalten Bild:** Bild als `bilder/gegenstaende/<id>_icon.png` ablegen, dann in Blender
  `tools/textures/build_icons.py -- <id>` laufen lassen (Befehl steht oben in der Datei). Das Skript stellt den weissen
  Hintergrund frei. Löcher im Motiv (Henkel) werden auch frei; soll Weiss bleiben, kommt der Name in `KEEP_WHITE`.
  Umgefärbte Fassungen (Pfadi-Krawatte, Eules Halstuch) stehen in `VARIANTS`.
- **Icon ohne Bild:** `godot --path . -s tools/icons/render_item_icons.gd -- res://assets/icons/items <id>` fotografiert das
  Modell (so entstanden zum Beispiel Beil, Pickel, Apfel und Brot). Nach Änderungen am Modell das Icon neu aufnehmen. Mit einem anderen Zielordner ist es auch ein Modell-Betrachter.
- **Modelle:** `items/make_tools.py`, `make_goods.py`, `make_gear.py`; einzeln mit der Umgebungsvariable `ITEMS=beil,zopf`.
  Formen dazu in `lib/item_shapes.py`.
- **Bild auf dem Modell:** Karte, Postkarte, Gitarre, Kompass und die Fische tragen ein gerechnetes Bild oder ein Foto aus dem Spiel
  (`tools/textures/build_item_pictures.py`, Material `item_pictures`). Fisch ändern oder ergänzen: Eintrag `FISH` in `lib/item_plans.py`,
  Farben in `tools/textures/item_drawings.py`, dann zuerst das Bild und danach das Modell bauen.
- **Wanderkarte:** Hat sich das Gelände geändert, neu bauen: `export_map_data.gd` (Godot), `build_hiking_map.py`, `build_item_pictures.py` (Blender).
- **Wandbilder:** `tests/visual_tour.tscn -- --nur=wandbilder --grafik=max` fotografiert die Motive. Die Bilder liegen in
  `documentation/grafik/bilder/wandbilder/`; danach `build_wall_pictures.py` laufen lassen.
- **Nur eine Heim-Datei bauen:** Umgebungsvariable `HEIM=schmuck,verkleiden`.

### Neue Pflanze hinzufügen

1. Feld in `atlas_cells.py` eintragen (`PLANTS`), Ausschnitt aus dem Konzeptblatt in `build_plant_atlas.py` (`VIEWS`).
2. Kleine Pflanze (Busch, Blume, Gras): eine Zeile in der Tabelle `PLANTS` von `make_card_plants.py` genügt.
   Für Hoch, Ultra und Max dazu einen Bauplan in `lib/grown_plants.py` schreiben, in `make_grown_plants.py` eintragen und in `data/world/nature_scans.tres` zuordnen.
   Baum: `make_tree_larch.py` (Nadelbaum) oder `make_tree_maple.py` (Laubbaum) kopieren und die Masse oben anpassen.
3. Baum mit Fernbild: `assets/materials/models/<name>_far.tres` anlegen (Kopie von `tree_pine_far.tres`).
4. Szene in `scenes/world/nature/` und Eintrag in den Streu-Schichten
   ([Welt und Zonen](../architecture/welt-und-zonen.md)).

Einzelne Skripte bauen mehrere Modelle: `make_card_plants.py` (Büsche, Blumen, Schilf …), `make_tree_stump.py`
(3 Varianten), `make_stream_stones.py` (Kiesel, Trittsteine) und `make_rock_cliff.py`.

**Felswand-Baukasten** (`rock_cliff_…`): Module im Raster 4 × 4 m – `straight`, `corner_out`, `corner_in`, `overhang`,
`ledge`. Vorderseite −Z, die Ränder passen immer aneinander, unten stecken 50 cm im Boden. Kollision ist dabei.

### Fernbilder für Bäume

`impostor.add_far_stage(…)` fotografiert das fertige Modell in Blender von zwei Seiten und fügt ein Objekt «Far» aus
zwei gekreuzten Flächen an. Ab `FAR_FROM` Metern (Konstante im Baumskript, meist 85 m, × `detail_distance_factor` des
Grafikprofils) zeigt das Spiel nur noch dieses Bild. Die Welt fasst jede Stufe zu eigenen MultiMeshes zusammen
(`MeshBaker`, `WorldStreamer`).

### Figuren

`make_char_scout_teen.py` liest die Umrisse als **Pixelmasse aus dem Konzeptblatt** und legt das gemalte Bild von
vorn auf den Körper. Regeln für weitere Figuren:

- Konzeptblatt 1024 × 1024, Figur ganz von vorn, Arme in A-Pose, einfarbiger Hintergrund.
- Die Knochen heissen wie im Humanoid-Profil von Godot (`Hips`, `LeftUpperArm` …). So passen später auch
  Animationen aus Mixamo (Auftrag 11).
- Die Fortbewegung entsteht in `lib/figure_moves.py`: Schritte in `figure_gaits.py`, Springen und Landen in `figure_jumps.py`. `BodyPose.aim` richtet ein Werkzeug aus.
  `scripts/player/figure_animator.gd` wählt sie nach dem Tempo der Figur; Schwellen und Schrittlängen stehen als
  Werte am Node `Animator` in `scenes/player/player_visual.tscn`.
- Färbbare Teile sind eigene Objekte mit der Eigenschaft `swatch` (Halstuch). Der Import macht daraus ein `PaletteMesh`.

#### Leute im Dorf (E-115, E-116)

Jede Person besteht aus zwei Einträgen mit demselben Namen:

```python
# tools/blender/humans/people.py: Körper und Gesicht (Alter, Geschlecht, Gewicht, Gesichtsform, Lächeln, Hautbild)
"npc_eule": Body(0.80, 0.10, 0.52, shape={"head/head-oval": 0.4}, smile=0.55, skin="old_f", brows=4)
# tools/blender/characters/make_npcs.py: Grösse, Hautton, Frisur, Haarfarbe, Kleider mit Farbe, Halstuch, Bart, Schürze, Hut
"npc_eule": Outfit(1.62, FAIR, "braid", SILVER, [top("longsleeve", paint(0.38, 0.20, 0.27), knit=True), slacks(…), shoes()], paint(0.58, 0.13, 0.11), …)
```

- **Haare, Kleider und Schuhe** sind Fotovorlagen aus dem MakeHuman-Paket (`tools/blender/humans/wear/`). Jeder Punkt eines Stücks hängt an drei Punkten des
  Körpers, darum passt es ohne Nacharbeit auf jede Person, auch auf Kinder (Klasse `Wear` in `lib/human.py`). Das Bild speichert nur, wie viel heller oder
  dunkler der Stoff an einer Stelle ist; die Farbe wählt man frei: `top("jacket", Jacke, Hemd)`, `jeans(…)`, `slacks(…)`, `skirt(…)`, `shoes("hiking", …)`.
- **Halstuch, Brille, Hüte, Rucksack und Fernglas** kommen aus dem Baukasten der Spielfigur. `lay_over` hebt sie über die Kleider, `under_hat` entfernt Haare im Hut.
- **Haare und Bart** (E-118): Über der Frisur und als Bart liegen einzelne Strähnen (`lib/human_strands.py`). Sie folgen den Haaren auf dem Foto, und am Haaransatz wachsen feine
  Haare aus der Haut. Anzahl, Länge, Breite und Abstand je Frisur stehen in `STYLES`. Bart: `beard="stubble"`, `"moustache"` oder `"full"`, Länge `beard_long` in Metern.
- **Augenfarbe:** `eyes=BLUE_EYES` (auch `GREEN_EYES`, `HAZEL_EYES`; ohne Angabe braun). **Falten:** `age` in `human_skin_<alter>_<f/m>.tres` (0 = keine, 1 = alt).
- **Aussehen von Stoff, Haar und Bart:** Regler in `assets/materials/models/human_wear_*.tres`, `human_hair_*.tres`, `human_strands.tres` und `human_beard.tres` (Falten, Fäden, Glanz, Dichte).
- **Neues Stück:** Eintrag in `PIECES` (`humans/build_wear.py`), dann `tools/textures/build_human_wear.py`; beide brauchen das Paket «makehuman_system_assets».
- **Nur Kleidung oder Frisur ändern:** `PEOPLE=npc_eule` setzen, dann `python tools/blender/build_models.py npcs --import` (rund 15 Sekunden).
- **Körper oder Gesicht ändern:** zuerst `tools/blender/humans/build_bodies.py`. Das braucht MPFB und das Paket «makehuman_system_assets»;
  der Aufruf steht oben im Skript. Für alles andere braucht es diese beiden nicht.
- **Dreiecke:** `MOST` in `make_npcs.py` begrenzt die Teile aus dem Baukasten; erlaubt sind 72'000 pro Person.
- **Ansehen:** Fotostudio für Gesicht, Profil, ganze Figur und Rücken:

```powershell
D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe --path . res://tests/art/people_studio.tscn -- --out=C:/Temp/leute --only=npc_eule
```

**Im Spiel:** `NpcData` (`data/npcs/`) hat `model` und `held_item` (Gegenstand in der Hand).
Schwimmen und Tauchen stehen in `tools/blender/lib/figure_water.py`. Nester, Melk- und Schurplatz baut `gathering/make_gather_farm.py`.
Die Schrittlängen stehen im Modell selbst (`tools/blender/lib/figure_gaits.py`, E-058).
`scripts/player/hand_item.gd` hängt den Gegenstand an die Hand, `arm_hold.gd` hebt dafür den Unterarm, wenn der Gegenstand
aufrecht gehört (`ItemData.held_upright`).

#### Bewegungen (Auftrag 11)

Jede Figur kann dieselben 27 Bewegungen: vier zum Gehen und 23 Tätigkeiten und Gesten (`FigureMoves` in
`scripts/player/figure_moves.gd`). Eine neue Bewegung braucht drei Schritte:

1. In `lib/figure_actions.py` eine Funktion schreiben und in `ACTIONS` eintragen. Man sagt nur, wohin Hände und Füsse
   gehören (Meter für eine 1,70 m grosse Figur); Ellbogen und Knie beugen sich von selbst, auch bei kleinen Figuren:

   ```python
   def point(p: BodyPose, t: float) -> None:      # t läuft von 0 bis 1
       share = hold(t, 0.22, 0.25)                # langsam hin, halten, zurück
       p.hand_blend("Right", (0.24, 0.62, 1.34), share)
   ```

2. Den Namen in `FigureMoves` ergänzen (`LOOPS` oder `GESTURES`).
3. Alle Figuren neu bauen: `python tools/blender/build_models.py characters --import`.

| Wo eine Bewegung ausgelöst wird | Datei und Feld |
|---|---|
| Werkzeug (Beil, Pickel, Säge) | `data/items/*.tres`: `work_move` |
| Sammeln von Hand oder mit bereitliegendem Werkzeug | `data/gathering/*.tres`, Schritte in `data/harvest/`: `hand_move`, `hand_tool` |
| Arbeitsstellen, Herstellen, Pferdepflege | `data/handwork/*.tres`: `move`, `tool`, `used_at` |
| Dorfleute laut Tagesplan | `data/npc_schedules/*.tres`: `move` (z. B. `knead`, `sit_ground`) |
| Emotes | `data/balancing/chat.tres`: `emote_moves` |
| Benutzen von Objekten | Szene: `Interactable.user_move` |
| Hämmern nach dem Bauen | `data/balancing/player.tres`: `build_tool`, `build_seconds` |

`FigureAnimator.perform` spielt die Bewegung und gibt das Werkzeug in die Hand; Weggehen bricht ab. Mitspieler sehen
Tätigkeiten über `PlayerSync` (der Server prüft Name, Dauer und Werkzeug).

**Aus der Liste im Copilot-Auftrag (7.3) noch offen**, weil es dazu noch kein Spielsystem gibt: Schwimmen, Angeln,
Bogenschiessen, Paddeln, Ballspiele, Instrumente, Tragen, Schlafen. Sie kommen zusammen mit dem jeweiligen System.

#### Spielfigur mit Kleidern und Frisuren (Auftrag 10, zweiter Teil)

`make_player.py` baut Körper, 11 Frisuren und 35 Kleidungsstücke in ein Modell. Die Formen stehen in `lib/player_shape.py` (Kopf),
`player_kit.py` (Schnitt-Körper für Kleider und Haare), `player_clothes.py` und `player_hair.py`; `human.py` zieht sie dem
realistischen Körper aus `tools/blender/humans/` an (E-115). Texturen: `tools/textures/build_player_textures.py` (Kleider, Haare), `build_human_skins.py` (Haut, Augen).
Die Hauttextur speichert nur Helligkeit und Abweichung vom Hautton, darum passt jedes Gesicht zu jeder Hautfarbe.
Stücke, die frei hängen (Rock, Schürze), stehen in `HANGING` in `make_player.py`: Sie bekommen mit `add_lap_shapes` Formen für gebeugte Beine.
Bedienung und eigene Kleider: [Aussehen der Spielfigur](../gameplay/aussehen.md).

### Tiere

![Tiere](tiere_ergebnis/tiere.jpg)

Alle 16 Tiere entstehen mit einem Werkzeug. Die Masse stammen aus ihrem Konzeptblatt, bei Schwein und Katze aus `lib/farm_shapes.py`. Fell, Federn, Nase, Hufe und Augen sind
gerechnet (E-118). In Hoch, Ultra und Max steht das Fell in dünnen Schichten ab: Wert `fur_layers` im Grafikprofil, Code in `scripts/world/animals/animal_fur.gd`.

| Datei | Aufgabe |
|---|---|
| `tools/blender/animals/make_animals.py` | Zahlen pro Tier: Körperquerschnitte, Beine, Gelenke (in Bildpunkten des Blatts) und Bewegungsstil |
| `tools/blender/lib/animal_body.py` | Baut aus den Querschnitten eine geschlossene Haut mit Gewichten für die Knochen |
| `tools/blender/animals/coats.py` | Farben und Muster des Fells oder Gefieders je Tier |
| `tools/blender/lib/animal_coat.py` | Rechnet daraus Farbe, Relief und Länge der Haare als Textur |
| `tools/blender/lib/animal_moves.py` | Bewegungen: Beine werden über den Boden geführt, darum rutschen die Füsse nicht |
| `tools/blender/lib/animal.py` | Setzt alles zusammen und exportiert nach `assets/models/animals/` |

Das Pferd hat seit E-099 ein eigenes, feineres Werkzeug (`tools/blender/horse/`): [Reiten, Abschnitt 7](../gameplay/reiten.md#7-modelle-und-bilder-neu-bauen).

Bauen: `python tools/blender/build_models.py animals --import`. Ein einzelnes Tier: vorher `ANIMALS=cow` als
Umgebungsvariable setzen. Die Ausgabe «Schritt pro Umlauf» gehört nach `data/animals/*.tres` (`walk_stride`, `run_stride`).

Jedes Tier hat `idle`, `walk`, `run`, `eat`, `rest` (endlos) und `call` (einmal). Dazu kommen `wag` (Hund), `stand`
(Murmeltier), `swim` und `fly` (Ente), `fly` (Rotkehlchen), `fly` und `glide` (Adler). Wie sich Tiere im Spiel verhalten, steht in
[Tiere](../gameplay/tiere.md).

**Konzeptbilder und Godot:** `documentation/.gdignore` sorgt dafür, dass Godot die Bilder in der Dokumentation nicht
importiert (sonst dauert jeder Import viel länger). Spieltexturen liegen immer unter `assets/textures/`.

---

## 7. Modelle aus anderen Werkzeugen (Tripo, Meshy, Mixamo)

Rohmodelle aus Bild-zu-3D-Werkzeugen und Animationen kommen zuerst nach `documentation/grafik/bilder/<ordner>/`
(nicht direkt nach `assets/`). Ein Skript `tools/blender/<bereich>/make_<name>.py` lädt das Rohmodell, räumt es
auf (Dreiecke reduzieren, Pivot, Massstab, Ausrichtung, Material) und exportiert es wie oben. So bleibt jeder
Schritt wiederholbar. Herkunft und Lizenz kommen in `THIRD_PARTY_LICENSES.md`.

---

## 8. Häufige Probleme

| Problem | Ursache und Lösung |
|---|---|
| Import meldet «Material … fehlt» | Unter `assets/materials/models/` gibt es keine `.tres` mit diesem Namen – anlegen (Vorlage: `rock.tres`) oder den Namen im Modellskript korrigieren |
| Test meldet «Palettenmaterial nicht ersetzt» | In der `.glb.import` fehlt `import_script/path`. Importdatei löschen, Modell neu bauen (legt sie neu an), neu importieren |
| Modell ist ganz oder teilweise **magenta** | UVs zeigen auf ein unbenutztes Feld der Palette – Feldname in `set_swatch` prüfen |
| Modell fehlt im Schaukasten oder in den Tests | Godot hat die neue `.glb` noch nicht importiert: `build_models.py … --import` oder Editor öffnen |
| Modell steht verkehrt herum | Vorderseite in Blender nach +Y bauen (Abschnitt 6) |
| `build_models.py` findet Blender nicht | Pfad in Abschnitt 2 prüfen oder `SCOUTGAME_BLENDER` setzen |
| Gemalte Teile sind viel zu dunkel, auf schwachen Computern fast schwarz | Im Material fehlt `vertex_color_is_srgb = true`, oder das Modell wurde seither nicht neu importiert ([Licht](licht.md), «Zwei Renderer») |
| `model_import.gd` geändert, aber die Modelle bleiben gleich | Alle Modelle neu importieren: im Dock «Dateisystem» den Ordner `assets/models` wählen, dann Dock «Import» → «Neu importieren» |
| Fehlermeldung «Farbfeld … gibt es nicht» | Name falsch geschrieben oder Feld fehlt in `data/art/palette.tres` – neue Farben dort nur hinten an eine Zeile anhängen |
| Godot importiert `.blend`-Dateien | Darf nicht passieren: `assets/models/source/.gdignore` muss vorhanden sein |
