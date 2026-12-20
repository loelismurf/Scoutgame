# Copilot-Auftrag: Bilder für alle Spielobjekte

Dieses Dokument listet **alle Objekte**, die das Spiel bis zur PC-Alpha (MVP) grafisch braucht, und enthält
zu jedem Objekt die **Bildbeschreibung für Copilot**. Copilot erstellt nur die **Bilder**: Konzeptblätter,
Texturen, Icons, 2D-Grafik. **Claude Code** macht daraus Modelle, Texturen, Animationen und baut sie ins
Godot-Projekt ein.

Stand: Dezember 2026. Grundlage: Konzept (`documentation/konzept/`), Produktionsstandards, Entscheidungen
E-014 (Kunststil detailliert-stilisiert), E-020 (Palette), E-021 (gute Grafik als Hauptziel, austauschbar) und
der Stand des Godot-Projekts (Platzhalter-Szenen, Bausätze, Welt «Tannental»).

---

## Inhalt

1. [Wer macht was](#1-wer-macht-was)
2. [Empfohlene Werkzeuge](#2-empfohlene-werkzeuge)
3. [Ablauf und Reihenfolge](#3-ablauf-und-reihenfolge)
4. [Was du in Copilot hochlädst](#4-was-du-in-copilot-hochlädst)
5. [Bildarten und Vorlage-Prompts](#5-bildarten-und-vorlage-prompts)
6. [Objektkatalog mit Bildbeschreibungen](#6-objektkatalog-mit-bildbeschreibungen)
7. [Übergabe an Claude Code (technische Vorgaben)](#7-übergabe-an-claude-code-technische-vorgaben)
8. [Abnahme](#8-abnahme)

---

## 1. Wer macht was

| Wer | Aufgabe | Ergebnis |
|---|---|---|
| **Du + Copilot** | Bilder nach den Vorlagen in Abschnitt 5 erzeugen, das beste auswählen, speichern | PNG-Dateien in `documentation/grafik/bilder/` |
| **Du + Bild-zu-3D-Werkzeug** (Tripo oder Meshy) | Aus Konzeptblättern von Figuren, Tieren und organischen Formen ein Rohmodell machen | `.glb` in `documentation/grafik/bilder/<bereich>/` |
| **Du + Mixamo / Rokoko Vision** | Grundanimationen herunterladen, besondere Bewegungen aus eigenem Handyvideo | `.fbx` bzw. `.glb` |
| **Claude Code** | Alles andere: Blender-Skripte für kantige Objekte und Pflanzen, Rohmodelle aufräumen (Dreiecke, Pivot, Massstab), Texturen kachelbar machen und Normal/ORM ableiten, Hintergründe freistellen, Skelett und Retargeting, Shader, Licht, Effekte, Godot-Szenen, Tests, Dokumentation | Fertige Dateien in `assets/` und `scenes/` |

**Grundsatz:** Ein gutes Bild ist die halbe Arbeit. Claude Code kann aus einem klaren Konzeptblatt viel
genauer modellieren als aus einer Textbeschreibung.

---

## 2. Empfohlene Werkzeuge

| Aufgabe | Werkzeug | Warum | Achtung |
|---|---|---|---|
| Konzeptblätter, Icons, Texturen, Moodboard | **Copilot** (Bilderstellung) | Hält sich gut an genaue Vorgaben (Ansichten, Hintergrund, Pose), versteht angehängte Bilder als Stilvorlage | Bilder meist ca. 1024 px – für Konzeptblätter genug. Transparenz klappt selten: einfarbigen Hintergrund verlangen, Claude Code stellt frei |
| Bild → 3D (Figuren, Tiere, Gesichter, organische Requisiten) | **Tripo** oder **Meshy** | Machen aus einem Konzeptblatt ein brauchbares Rohmodell mit Textur | Für ein Spiel meist **bezahltes Abo** nötig (Gratis-Ergebnisse oft öffentlich oder CC BY). Bedingungen vor dem Abo lesen |
| Skelett und Grundanimationen | **Mixamo** (gratis, Adobe-Konto) | Gehen, Rennen, Springen, Sitzen, Emotes in guter Qualität; Godot überträgt sie per Retargeting | Im fertigen Spiel erlaubt, Rohdateien nicht weitergeben. Falls das Repository öffentlich wird, gehören sie nicht hinein |
| Besondere Bewegungen (Knoten, Paddeln, Zopf flechten) | **Rokoko Vision** | Animation aus eigenem Handyvideo | Hände oft ungenau, Claude Code bessert in Blender nach |
| 3D-Programm | **Blender** (kostenlos, aktuelle LTS) | Claude Code steuert es per Python-Skript | Einmal installieren, Pfad Claude Code nennen |
| Texturen nachbearbeiten (optional) | **Material Maker** (Open Source, mit Godot gebaut) | Kachelbare Materialien mit Normal/ORM | Nur falls Bild-Texturen nicht genügen |

Jedes Werkzeug, das du verwendest, kommt in `THIRD_PARTY_LICENSES.md` (Lizenz der Ergebnisse) und ins
Entscheidungslog – das übernimmt Claude Code, wenn du sagst, welche du nutzt. Preise und Bedingungen ändern sich
oft: vor jedem Abo prüfen.

---

## 3. Ablauf und Reihenfolge

### Ablauf für ein Objekt

1. **Vorlage wählen:** In der Objekttabelle (Abschnitt 6) steht die Bildart (T, M, A, S, X, I, F, Z).
2. **Prompt zusammensetzen:** Vorlage aus Abschnitt 5 kopieren, `<BESCHREIBUNG>` durch die englische
   Beschreibung aus der Tabelle ersetzen.
3. **Hochladen:** Stilreferenz + was in der Spalte «Anhang» steht (Abschnitt 4).
4. **4 Varianten erzeugen**, die beste wählen. Bei Bedarf nachbessern («make the roof steeper», «less saturated»).
5. **Speichern** unter `documentation/grafik/bilder/<bereich>/<name>_<art>.png`
   (Beispiel: `documentation/grafik/bilder/vegetation/tree_birch_concept.png`). Name genau wie in der Tabelle.
6. **Claude Code sagen:** «Bilder für Auftrag 3 liegen bereit, setz ihn um.» (Abschnitt 7)

Dateiendungen: `_concept` (Konzeptblatt), `_style` (Stilblatt), `_texture_<teil>` (Textur), `_icon`, `_sprite`, `_2d`.

### Reihenfolge

| Schritt | Auftrag | Bilder nötig? |
|---|---|---|
| 1 | **Stilbild** (Abschnitt 5, Vorlage Z0) – wird zur Stilreferenz für alles | ja, das wichtigste Bild |
| 2 | 0 – Werkzeuge und Ordner (Claude Code) | nein |
| 3 | 1 – Stil-Test: 10 Objekte in Zielqualität. **Erst weiter, wenn der Look gefällt** | ja |
| 4 | 2 – Licht, Himmel, Shader (Claude Code) | nein (Moodboard genügt) |
| 5 | 10 + 11 – Figuren und Animationen | ja (Figuren), Animationen über Mixamo |
| 6 | 3 – Vegetation, 5 – Bausätze | ja |
| 7 | 7 – Orte und Landmarken, 6 – Baubare Gebäude, 4 – Sammelstellen | ja |
| 8 | 8 – Requisiten, 9 – Gegenstände + Icons | ja |
| 9 | 12 – Tiere, 13 – Effekte, 14 – 2D-Grafik | ja |

---

## 4. Was du in Copilot hochlädst

| Anhang | Was | Wann |
|---|---|---|
| **STIL** Stilreferenz | `documentation/grafik/bilder/stil/stilbild_style.png` (dein gewähltes Stilbild aus Vorlage Z0) | **Bei jedem Bild** ab dem zweiten, mit dem Satz «in the same style as the attached image» |
| **FARBE** Farbleitfaden | `assets/textures/palette_main.png` (aus dem Spiel-Branch) | Bei Texturen, Stilblättern und Kleidung |
| **FOTO** Referenzfotos | 1–3 eigene Fotos des echten Gegenstands, möglichst mit Massstab (Person, Meter, A4-Blatt) | Wo die Tabelle «FOTO» nennt. Ohne erkennbare Personen und ohne Logos |
| **SKIZZE** eigene Skizze | Handzeichnung mit Grundriss und Massen, fotografiert | Bei Gebäuden und Orten, wo die Tabelle «SKIZZE» nennt |
| **VORHER** früheres Bild | Bereits gewähltes Konzeptblatt (z. B. Basisfigur), damit die Variante dazu passt | Bei Kleidung, NPCs, Varianten |

**Nicht hochladen:** Screenshots aus kommerziellen Spielen, Fotos mit erkennbaren Personen (Datenschutz,
Zielgruppe ab 12), Bilder mit Logos (PBS, WOSM, WAGGGS, SBB, Victorinox …), Bilder ohne geklärte Lizenz.

**Moodboard** (einmalig, für Claude Code): 4–6 eigene Fotos in `documentation/grafik/bilder/stil/`:
Voralpen-Tal am späten Nachmittag, altes Emmentaler/Toggenburger Holzhaus, Mischwald mit Tannen und Farn,
Pfadilager mit Blachenzelten und Lagertor.

---

## 5. Bildarten und Vorlage-Prompts

Englisch funktioniert am zuverlässigsten. Den **Stil-Block** hängst du an jede Vorlage an.

### Stil-Block (an jede Vorlage anhängen)

```text
Style: stylized 3D game art for a cozy open-world game set in a fictional Swiss pre-Alpine valley in late
summer. Slightly exaggerated proportions, soft readable shapes and silhouettes, beveled edges, visible
craftsmanship (slightly uneven planks, knots in the wood). Hand-painted textures with large color areas and
gentle gradients, little noise. Warm natural colors: earthy browns, moss and fir greens, warm beige,
muted red and blue accents. Friendly and inviting, never dark or violent.
No text, no logos, no watermark, no real brands, no real people. Do not imitate any existing game.
```

### Z0 – Stilbild (zuerst, einmal)

```text
Concept art of a cozy old two-storey wooden scout hut at the edge of a fir forest in a fictional Swiss
pre-Alpine valley, late summer afternoon, warm low sunlight, light haze, wild flowers and ferns,
a stone fire ring with log benches, a small wooden sign, mountains in the distance, a winding dirt path.
Rich atmosphere and light. Wide 16:9 view. No people.
+ Stil-Block
```

Erzeuge 8–12 Varianten, wähle eine, speichere sie als `stil/stilbild_style.png`. Ab jetzt hängst du sie überall an.

### T – Konzeptblatt Objekt (Gebäude, Möbel, Werkzeug, Pflanze)

```text
Turnaround concept sheet of <BESCHREIBUNG>. Four orthographic views side by side on one image:
front, left side, back, three-quarter view. Same scale in all views, the whole object visible,
no perspective distortion, object standing on the ground line.
Plain neutral grey background (#808080), flat even studio lighting, no cast shadows.
In the same style as the attached image.
+ Stil-Block
```

### M – Konzeptblatt Mensch

```text
Character turnaround sheet of <BESCHREIBUNG>. Four views side by side: front, left side, back,
three-quarter. Standing in A-pose (arms 45 degrees down, palms facing the body), feet flat and
shoulder-width apart, neutral friendly face, mouth closed, hair not covering the face, fictional person.
Plain neutral grey background (#808080), flat even lighting, no cast shadows.
In the same style as the attached image.
+ Stil-Block
```

Zusätzlich für jede wichtige Figur ein **Gesichtsblatt**:

```text
Face expression sheet of the same character as in the attached image: neutral, smiling, sad, surprised,
thinking, talking (mouth open), eyes closed. Head only, front view, 7 tiles in a row, plain grey background.
+ Stil-Block
```

### A – Konzeptblatt Tier

```text
Animal turnaround sheet of <BESCHREIBUNG>. Views: side, front, back, top. Neutral standing pose, all legs
visible and straight, mouth closed, tail relaxed. Plain neutral grey background (#808080), flat even
lighting, no cast shadows. In the same style as the attached image.
+ Stil-Block
```

### S – Stilblatt Bausatz (Details eines Baustils auf einem Bild)

```text
Material and detail sheet for a modular building kit: <BESCHREIBUNG>. Show 6 to 9 separate parts in a grid,
each part seen straight from the front, plus close-ups of the surface details. Plain grey background,
flat even lighting, no cast shadows. Use only colors from the attached color palette.
In the same style as the attached image.
+ Stil-Block
```

### X – Kachelbare Textur

```text
Seamless tileable texture of <BESCHREIBUNG>, seen straight from above, orthographic, evenly lit,
no shadows, no highlights, no perspective, square image. Use only colors from the attached color palette.
Hand-painted stylized look, large readable shapes.
```

Claude Code prüft die Nahtlosigkeit, rechnet auf 2048 px hoch und leitet Normal- und ORM-Karten ab.

### I – Gegenstand (Icon und Modellvorlage zugleich)

```text
Single <BESCHREIBUNG>, centered, three-quarter view from slightly above, whole object visible with some
margin, soft shading, light from top-left. Plain pure white background, no shadow on the ground,
square image. In the same style as the attached image.
+ Stil-Block
```

Immer dieselbe Vorlage, damit alle Icons zusammenpassen. Claude Code stellt frei und erzeugt das 256-px-Icon.
Für einfache Gegenstände genügt dieses Bild auch als Vorlage für das 3D-Modell.

### F – Effekt-Sprite

```text
Sprite sheet of <BESCHREIBUNG>, 4 by 4 grid of animation frames, centered in each cell,
plain pure black background, soft hand-painted look, no text.
```

### Z – 2D-Grafik (Karte, Schild, Abzeichen, Wimpel)

```text
<BESCHREIBUNG>. Flat front view, hand-painted stylized look, warm natural colors, plain white background,
square image. No real logos, no real place names, no watermark.
```

---

## 6. Objektkatalog mit Bildbeschreibungen

**Spalten:** **Name** = Dateiname (so speichern) · **Bild** = Vorlage aus Abschnitt 5 · **Mass** = ungefähre
Grösse in Metern (gib sie im Prompt mit, z. B. «about 1.8 m long») · **Beschreibung für Copilot** = ersetzt
`<BESCHREIBUNG>` · **Anhang** = zusätzlich zur Stilreferenz. ✱ = Platzhalter existiert schon im Spiel.

### Auftrag 1 – Stil-Test (Ordner `stiltest/`)

Zehn Objekte in Zielqualität. Danach entscheidest du, ob der Look stimmt.

| Name | Bild | Mass | Beschreibung für Copilot | Anhang |
|---|---|---|---|---|
| `tree_pine` ✱ | T | 14 H | a tall silver fir tree with dense layered branches, straight trunk with grey-brown bark | FOTO |
| `tree_birch` ✱ | T | 10 H | a birch tree with white bark and dark horizontal marks, light airy crown of small leaves | FOTO |
| `grass_tuft` ✱ | T | 0,5 H | a clump of meadow grass with a few seed heads | – |
| `fern` ✱ | T | 0,8 H | a forest fern with 7 arching fronds | – |
| `rock_small` ✱ | T | 0,8 B | a rounded field stone with moss on top | – |
| `kit_holz` | S | – | old Swiss pre-Alpine wooden house: plank wall, wall with small window and shutters, corner post, roof with wooden shingles, ridge cap, gable with carved edge | FOTO, FARBE |
| `kit_holz_planks` | X | – | weathered vertical wooden planks, warm brown | FARBE |
| `feuerstelle` ✱ | T | 1,6 B | a stone fire ring with charred logs and glowing embers | – |
| `sitzbank` ✱ | T | 1,8 B | a rustic bench made from a split log on two log stumps | – |
| `char_base_teen` | M | 1,70 H | a 14-year-old scout in a beige scout shirt with rolled sleeves, red neckerchief, green hiking shorts, hiking boots | – |

### Auftrag 3 – Vegetation (Ordner `vegetation/`)

Für jede Art zusätzlich eine Rinden- oder Blatt-Textur (X), wo angegeben.

| Name | Bild | Mass | Beschreibung für Copilot | Anhang |
|---|---|---|---|---|
| `tree_pine_tall` ✱ | T | 22 H | a very tall old Norway spruce, slightly drooping branches | FOTO |
| `tree_leaf` ✱ | T | 16 H | a European beech tree with smooth grey bark and a broad green crown | FOTO |
| `tree_beech_old` | T | 20 H | a huge ancient beech tree with a carved notch mark in the trunk, thick roots above ground, moss | FOTO |
| `tree_maple` | T | 15 H | a solitary sycamore maple on an alpine pasture, wide round crown | – |
| `tree_larch` | T | 18 H | a mountain larch with soft light-green needles and reddish bark | – |
| `tree_dead` | T | 12 H | a dead standing fir tree, grey bare branches, broken top | – |
| `log_fallen` | T | 10 L | a fallen tree trunk with its root plate sticking up, moss and fungi | – |
| `tree_stump` | T | 0,5 H | three different old tree stumps, one with moss, one with mushrooms | – |
| `bush_hazel` ✱ | T | 3 H | a hazel shrub with many thin stems and round leaves | – |
| `bush_round` ✱ | T | 1,2 H | a dense round green bush | – |
| `bush_blackberry` | T | 1,5 H | a thorny blackberry bramble, two states side by side: overgrown and dense / cut back | – |
| `grass_tuft_dry` ✱ | T | 0,5 H | a clump of dry yellowish late-summer grass | – |
| `flowers_meadow` ✱ | T | 0,4 H | a patch of meadow flowers: daisies, bellflowers, buttercups | – |
| `flowers_alpine` | T | 0,3 H | alpine flowers: blue gentians and pink alpine roses | – |
| `reeds` | T | 1,6 H | lake-shore reeds with brown seed heads | – |
| `water_lily` | T | flach | water lily pads with one white flower | – |
| `moss_patch` | T | flach | a soft moss cushion on the forest floor | – |
| `mushroom_cluster` | T | 0,15 H | decorative mushrooms: one red fly agaric and small brown forest mushrooms | – |
| `sapling` | T | 1 H | a young tree sapling with a wooden support stake and tie | – |
| `neophyte_balsam` | T | 1,5 H | Himalayan balsam plant with pink flowers (invasive plant) | – |
| `rock_large` | T | 2,5 H | a large boulder with lichen and moss | – |
| `rock_cliff_kit` | S | 4 × 4 | modular limestone cliff pieces: straight wall, outer corner, inner corner, overhang look, ledge | FOTO |
| `stream_stones` | T | 0,5 B | rounded river stones and flat stepping stones | – |
| `bark_fir` | X | – | silver fir bark, grey with fine cracks | FOTO |
| `bark_birch` | X | – | white birch bark with dark marks | FOTO |
| `bark_beech` | X | – | smooth grey beech bark | – |
| `leaves_cards` | Z | – | a sheet of separate leaf clusters for game foliage cards: fir needles, beech leaves, birch leaves, maple leaves, fern frond, grass blades, each cluster isolated, plain black background | – |

### Auftrag 4 – Sammelstellen (Ordner `sammeln/`)

Je Bild zwei Zustände nebeneinander: links «voll», rechts «abgesammelt».

| Name | Bild | Mass | Beschreibung für Copilot | Anhang |
|---|---|---|---|---|
| `gather_totholz` ✱ | T | 1,2 B | a pile of dead branches and deadwood; right: only a few twigs left | – |
| `gather_steinhaufen` ✱ | T | 1 B | a heap of stones in a dry stream bed; right: small flat remains | – |
| `gather_beerenstrauch` ✱ | T | 1,2 H | a bush full of red berries; right: the same bush without berries | – |
| `gather_brennnesseln` ✱ | T | 1 H | a patch of stinging nettles; right: cut stems | – |
| `gather_mushrooms` | T | 0,3 B | edible chanterelles and a porcini in moss; right: empty moss | – |
| `gather_herbs` | T | 0,4 H | wild herbs: thyme, mint, yarrow; right: cut short | – |

### Auftrag 5 – Bausätze (Ordner `bausatz/`)

Pro Bausatz **ein Stilblatt** (S) und 2–4 Texturen (X). Die einzelnen Teile modelliert Claude Code danach exakt
nach den Massen der Platzhalter – dafür braucht es keine Einzelbilder.

| Name | Bild | Beschreibung für Copilot | Anhang |
|---|---|---|---|
| `kit_holz` | S | (aus Auftrag 1, falls schon gemacht) + door with iron hinges, window frame, railing, ladder, flower box with red geraniums, carved beam ends | FOTO, FARBE |
| `kit_holz_planks_fresh` | X | fresh light wooden planks | FARBE |
| `kit_holz_planks_dark` | X | dark old sun-burnt wooden planks, typical old Swiss farmhouse | FARBE |
| `kit_holz_shingles` | X | wooden roof shingles, grey-brown, overlapping rows | FARBE |
| `kit_stein` | S | rubble stone wall, cut stone plinth, stone chimney, stone stairs, stone fountain basin | FOTO, FARBE |
| `kit_stein_rubble` | X | rubble stone wall with mortar | FARBE |
| `kit_pionier` | S | scout pioneering: peeled round logs 2 m and 4 m, rope lashings, wooden stakes, canvas tarp, tripod of logs | FOTO, FARBE |
| `kit_pionier_rope` | X | natural hemp rope, close-up, tileable along its length | – |
| `kit_pionier_canvas` | X | olive-green canvas tent fabric with seams | FARBE |
| `kit_zaun` | S | rustic wooden pasture fence: post, 2 m fence section with diagonal rails, swing gate | FOTO |

### Auftrag 6 – Baubare Gebäude und Lagerbauten (Ordner `bauten/`)

Unfertige Bauetappen braucht es nicht als Bild – die macht Claude Code aus dem fertigen Modell.

| Name | Bild | Mass | Beschreibung für Copilot | Anhang |
|---|---|---|---|---|
| `workbench` ✱ | T | 2 × 0,8 | a sturdy wooden workbench with a vise and a tool wall behind it | – |
| `sewing_table` | T | 1,4 × 0,7 | a wooden sewing table with fabric, thread spools and scissors | – |
| `tent_2p` | T | 2,2 × 1,6 × 1,2 | a two-person ridge tent made of dark green canvas sheets buttoned together, guy lines and wooden pegs; second small view: badly pitched, sagging and flapping | FOTO |
| `tent_group` | T | Ø 8 × 6 | a large round communal camp tent made of buttoned canvas sheets around a central pole, open entrance | FOTO |
| `shelter` | T | 3 × 2 × 2,5 | a simple wooden lean-to shelter with a sloped roof on four posts | – |
| `forest_hut` | T | 4 × 4 | a small wooden forest hut with door, two windows, stone chimney, firewood stacked outside | SKIZZE |
| `treehouse` | T | 4 × 4 auf 4 m | a wooden treehouse on a platform in a large beech, ladder, railing, small roof | – |
| `lookout_tower` | T | 4 × 4 × 10 | a wooden lookout tower with three levels, stairs and a roofed top platform | – |
| `camp_gate` | T | 5 × 5 | a scout camp gate made of round logs with rope lashings and a crossbeam for a name board | FOTO |
| `camp_kitchen` | T | 4 × 3 | an outdoor camp kitchen: log tripod with hanging kettle, work table, wash station, woodpile | FOTO |
| `flagpole` | T | 8 H | a wooden flagpole with a plain two-colored flag (no symbols) | – |
| `pennant_line` | T | – | a string of triangular fabric pennants in several colors between two poles | – |
| `chest_personal` | T | 1 × 0,5 | a wooden chest with iron fittings, shown closed and open | – |
| `storage_rack` | T | 3 × 1 × 2,2 | a wooden storage rack with crates, rope coils and stacked planks | – |
| `picnic_table` | T | 2 × 1,8 | a rustic picnic table with attached benches | – |
| `woodpile` | T | 2 × 0,8 × 1,2 | a neatly stacked woodpile with a small roof | – |
| `suspension_bridge` | T | 40 L | a long rope suspension bridge with wooden plank walkway and rope railings, stone and log anchors on both ends, spanning a gorge | – |

### Auftrag 7 – Orte und Landmarken (Ordner `orte/`)

Wichtige Gebäude: zusätzlich **eine Ansicht im Umfeld** (Vorlage Z0 abgewandelt), damit Claude Code die Stimmung
trifft.

| Name | Bild | Mass | Beschreibung für Copilot | Anhang |
|---|---|---|---|---|
| `scout_hut_falkennest` | T | 12 × 8 | the old two-storey wooden scout hut «Falkennest» at the forest edge: big gabled shingle roof, wooden balcony, stone chimney, carved wooden sign; two versions side by side: abandoned and overgrown (moss, broken shutters, brambles at the door) / renovated and lively (flower boxes, pennants, warm light in the windows) | SKIZZE, FOTO |
| `scout_hut_interior` | T | – | interior of the scout hut: common room with long table and benches, tiled stove, shelf with old logbooks, wall with photos and pennants, stairs to the attic; view from the entrance | – |
| `lw_bakery` | T | 8 × 8 | a village bakery in a traditional wooden house, shop window with bread, pretzel-shaped hanging sign | FOTO |
| `lw_shop` | T | 8 × 8 | a small village grocery with vegetable crates in front | – |
| `lw_town_hall` | T | 10 × 8 | a village hall with a simple clock (own design) and a notice board | – |
| `lw_inn` | T | 10 × 10 | a village inn «Zur Linde» with a garden terrace, tables, string lights, a linden tree | – |
| `lw_care_home` | T | 14 × 8 | a friendly small retirement home with a garden and benches | – |
| `lw_house_aunt` | T | 8 × 8 | an old wooden family house with a large attic under the roof | – |
| `lw_house_imhof` | T | 7 × 7 | a small old house covered in flowers | – |
| `lw_house_a`, `_b`, `_c` | T | 8 × 8 | three variations of Swiss pre-Alpine village houses: wooden upper floor on a stone base, big roofs, balconies, geraniums | FOTO |
| `lw_fountain` | T | 3 × 1,5 | a village stone fountain with a long trough and a wooden pipe pillar | FOTO |
| `lw_market_stall` | T | 3 × 2 | a wooden market stall with a striped fabric roof and produce | – |
| `lw_hotel_gubler` | T | 14 × 10 | a small neat village hotel, tidy and well kept | – |
| `station_building` | T | 10 × 6 | a small wooden railway station building with waiting hall, platform, bench and timetable board | – |
| `rail_track_kit` | S | – | railway track pieces: straight, curve, buffer stop, wooden sleepers | – |
| `train_regional` | T | 2 Wagen | a small fictional regional train with two cars, own color scheme green and cream, no logos | – |
| `hunting_stand` | T | 2 × 2 × 5 | an old wooden hunting high seat with ladder at the forest edge | FOTO |
| `fox_den` | T | 4 × 3 | a fox den in a slope with several entrance holes and earth mounds | – |
| `cairn` | T | 1 H | three different stacked stone cairns | – |
| `trail_sign` | T | 2,5 H | a yellow hiking signpost with several arrow-shaped signs on a pole (own design, blank signs) | – |
| `wayside_cross` | T | 2,5 H | a simple wooden wayside cross with a small roof at a path crossing | – |
| `viewpoint_adlerkanzel` | T | 6 × 4 | a rocky viewpoint platform with a wooden railing, bench and panorama board | – |
| `footbridge_stream` | T | 4 L | a small wooden footbridge over a forest stream | – |
| `alp_farmhouse` | T | 14 × 10 | an alpine farmhouse with a low-pulled roof, woodpile, benches, flowers | FOTO |
| `alp_barn` | T | 14 × 10 | an alpine barn with a hayloft, large doors, feeding troughs inside | FOTO |
| `alp_dairy` | T | 6 × 6 | an alpine cheese dairy with a copper cauldron over a fire and cheese wheels on shelves, view inside | – |
| `alp_farm_shop` | T | 3 × 2 | a small self-service farm shop hut | – |
| `alp_trough` | T | 3 L | a wooden water trough with a running spout | – |
| `lake_jetty` | T | 12 L | a wooden boat jetty with ladder into the lake | – |
| `boat_rental` | T | 4 × 3 | a small boat rental hut with paddles on the wall | – |
| `swim_area` | T | – | a lake bathing spot: diving board, wooden raft, benches on the meadow | – |
| `volleyball_court` | T | 16 × 8 | a beach volleyball court with net at a lake | – |
| `gorge_walls` | T | – | a deep narrow gorge with steep rock walls, a waterfall, mist at the bottom | – |
| `bridge_ruins` | T | – | ruins of an old rope bridge across a gorge: torn ropes, planks hanging down, broken anchors | – |
| `mountains_distant` | Z | – | panorama of fictional Swiss mountains «Grauhorn» and «Falkenstock» with snowy peaks, painted, no labels, wide 16:9 | – |

### Auftrag 8 – Requisiten (Ordner `requisiten/`)

| Name | Bild | Beschreibung für Copilot |
|---|---|---|
| `lantern` ✱ | I | a storm lantern with glass and a small flame |
| `info_sign` ✱ | T | a wooden information board with a small roof |
| `torch_wall` | I | an iron wall torch holder with a burning torch |
| `bulletin_board` | T | a wooden notice board with pinned papers |
| `mailbox` | I | a wooden village mailbox |
| `crate`, `barrel`, `bucket`, `sack` | I | (je ein Bild) a wooden crate / a wooden barrel / a wooden bucket / a filled linen sack |
| `milk_can` | I | an old aluminium milk can |
| `cowbell_rack` | T | large decorative cowbells with leather straps on a wooden rack |
| `hay_bale` | I | a small rectangular hay bale |
| `wheelbarrow` | I | an old wooden wheelbarrow |
| `pitchfork`, `rake`, `broom` | I | (je ein Bild) a hay fork / a wooden rake / a besom broom |
| `sawhorse` | I | a sawhorse with a log on it |
| `sawmill` | T | a small old village sawmill with a log carriage and stacked planks |
| `oven_bakery` | T | a wood-fired bakery oven and a dough table with flour |
| `archery_target` | I | a round archery target on a straw bale stand |
| `orienteering_post` | I | an orienteering control flag (orange and white fabric box) on a stake with a punch |
| `football_goal` | I | a small wooden football goal with a net |
| `climbing_wall` | T | an outdoor wooden climbing wall with colorful holds |
| `treasure_chest` | I | a small old treasure chest, slightly opened, filled with letters and a compass (no gold) |
| `trash_items` | I | litter for a clean-up: a crushed can, a glass bottle, a plastic bag, crumpled paper (4 tiles) |
| `trash_bins` | T | three recycling bins in different colors with simple shape symbols |
| `armchair` | I | an old comfortable armchair with a knitted blanket |
| `canoe` | T | a wooden Canadian canoe for two people |
| `rowboat` | T | a small wooden rowing boat with oars |
| `paddle` | I | a wooden canoe paddle |

### Auftrag 9 – Gegenstände und Inventar-Icons (Ordner `gegenstaende/`)

Alle mit Vorlage **I**. Ein Bild dient als Icon **und** als Modellvorlage.

| Gruppe | Name: Beschreibung für Copilot |
|---|---|
| Materialien | `holz` ✱: a bundle of firewood logs tied with string · `bretter` ✱: a small stack of wooden planks · `stein` ✱: a few grey stones · `fasern` ✱: a bundle of plant fibers · `seil` ✱: a coiled hemp rope · `stoff`: a roll of olive canvas fabric · `naegel`: a small box of iron nails · `farbe`: a small paint pot with a brush |
| Lebensmittel | `beeren` ✱: a small bowl of wild raspberries and blueberries · `mehl`: a paper bag of flour · `milch`: a glass milk bottle · `gemuese`: a basket of carrots, potatoes and leeks · `kraeuter`: a bundle of fresh herbs · `pilze`: chanterelles and a porcini · `kekse`: a small paper bag of homemade cookies · `zopf`: a braided Swiss bread loaf |
| Fische | `fish_trout`: a brown trout · `fish_perch`: a European perch · `fish_pike`: a pike · `fish_whitefish`: a lake whitefish · `fish_char`: an arctic char |
| Werkzeuge | `wanderstock` ✱: a carved wooden hiking stick · `zeltpflock` ✱: a wooden tent peg · `hebel_ast`: a sturdy branch used as a lever · `gartenschere`: pruning shears · `hammer`: a carpenter's hammer · `saege`: a bow saw · `kompass`: a baseplate compass · `karte`: a folded hiking map · `lagerbuch`: an old leather logbook with photos and sketches sticking out · `taschenlampe`: a flashlight · `taschenmesser`: a red pocket knife without any logo · `angelrute`: a simple fishing rod with reel · `bogen`: a wooden recurve bow · `pfeil`: an arrow with feathers · `kamera`: an old film camera · `kochtopf`: a camping cooking pot · `kochloeffel`: a wooden spoon · `trinkflasche`: a metal drinking bottle · `schlafsack`: a rolled-up sleeping bag |
| Licht | `fackel` ✱: a burning wooden torch · `laterne_hand`: a small hand lantern |
| Musik | `gitarre`: an acoustic guitar · `mundharmonika`: a harmonica |
| Pfadi | `halstuch`: a folded triangular scout neckerchief with a leather woggle (plain colors) · `wimpel`: a triangular fabric pennant · `postkarte`: a postcard with a painted valley · `dankeskarte`: a handmade thank-you card · `abzeichen`: a round embroidered patch (plain, no symbol) |

### Auftrag 10 – Figuren (Ordner `figuren/`)

Erst die **Basisfigur** (Auftrag 1). Danach jede Figur mit Vorlage **M** + Anhang **VORHER** (Basisfigur), damit
Proportionen gleich bleiben. Gesichtsblatt für alle benannten NPCs. Daraus macht Tripo/Meshy das Rohmodell.

**Spielerfigur und Körper**

| Name | Beschreibung für Copilot |
|---|---|
| `char_base_teen_a`, `_b` | a 15-year-old teen in a plain grey t-shirt and shorts, slim body type / sturdier body type (base body for clothing) |
| `char_base_adult` | an adult around 40 in plain grey t-shirt and trousers (base body) |
| `char_base_child` | a 9-year-old child in plain grey t-shirt and shorts (base body, height 1.25 m) |
| `faces_sheet` | six different friendly teen faces, diverse skin tones and features, front view, in a row |
| `hair_sheet` | ten hairstyles on the same neutral head: short, medium, long, braid, ponytail, curls, undercut, bun, afro, shaved; 2 rows |

**Kleidung** – je Teil ein Bild «Front and back view of <…>, laid out flat» (Vorlage T, Anhang FOTO wenn vorhanden).

| Slot | Name: Beschreibung für Copilot |
|---|---|
| Oberteil | `pfadihemd_kurz`/`_lang`: a beige scout shirt with shoulder straps and two chest pockets, short / long sleeves · `tshirt` · `tshirt_lager`: a t-shirt with a hand-drawn camp motif (tent and fir trees) · `pulli_strick`: a chunky knitted sweater · `faserpelz`: a fleece jacket · `regenjacke`: a rain jacket · `windjacke` · `baeckerschuerze`: a white baker's apron · `gilet`: a quilted vest |
| Unterteil | `wanderhose_lang`, `wanderhose_kurz`: hiking trousers / shorts · `jeans` · `trainerhose`: track pants · `wanderrock`: a hiking skirt · `latzhose`: overalls |
| Schuhe | `wanderschuhe` · `turnschuhe` · `gummistiefel` · `sandalen` |
| Kopf | `cap` · `sonnenhut`: a sun hat · `wollmuetze`: a knitted beanie · `stirnband` · `pfadihut_breit`: a wide-brimmed felt hat · `regenhut` |
| Rücken | `rucksack_klein`, `rucksack_mittel`, `rucksack_gross`: hiking backpacks small / medium / large with sleeping mat and a mug attached |
| Hals | `krawatte`: a scout neckerchief worn around the neck with a leather woggle, plain red with white border |
| Accessoires | `brille` · `sonnenbrille` · `uhr` · `armband_geflochten`: a braided friendship bracelet · `fernglas`: binoculars |

**NPCs** (alle erfunden)

| Name | Beschreibung für Copilot |
|---|---|
| `npc_eule` ✱ | an elderly woman around 85, short grey hair, round glasses, mischievous smile, purple knitted cardigan, faded red neckerchief, long skirt, sturdy shoes, wooden walking cane |
| `npc_great_aunt` | a warm-hearted woman around 70 with an apron and garden gloves |
| `npc_imhof` | a friendly elderly lady around 75 with a flowery blouse, handbag and small hat |
| `npc_gisler` | a burly baker around 55 with a moustache, white baker's clothes and a flour-dusted apron, grumpy but kind face |
| `npc_rueegg` ✱ | a forester around 50 in green work clothes, felt hat, binoculars and a notebook |
| `npc_zbinden_father`, `_mother`, `_kid` | an alpine farming family: father with a traditional embroidered short-sleeve shirt and rubber boots, mother with a headscarf and work apron, 8-year-old child in overalls |
| `npc_gubler` | a tidy hotel owner around 50 in a vest and ironed trousers, worried but friendly look (not a villain) |
| `npc_luca`, `npc_ayla` | two 15-year-old scouts with beige scout shirts and neckerchiefs, Luca energetic with messy hair, Ayla calm with a long braid |
| `npc_shopkeeper`, `npc_station_master`, `npc_innkeeper`, `npc_boat_renter`, `npc_carer` | (je ein Bild) a village shopkeeper / a station master / an innkeeper / a boat rental owner / a nurse at a retirement home – each with clear work clothing |
| `npc_wolf_kids` | six different 9-year-old scout kids (height 1.10–1.40 m) with neckerchiefs, in a row |
| `npc_beaver_kids` | four different 6-year-old kids with colorful rain jackets, in a row |

### Auftrag 11 – Animationen (keine Bilder)

Grundanimationen aus **Mixamo**, besondere Bewegungen mit **Rokoko Vision** aus eigenem Handyvideo
(5–10 s, ganze Figur im Bild, ruhige Kamera). Speichern in `documentation/grafik/bilder/animationen/`.
Die vollständige Liste der Animationen steht in Abschnitt 7.3; Claude Code sagt dir, welche du wo holst.

### Auftrag 12 – Tiere (Ordner `tiere/`)

Alle mit Vorlage **A**, Anhang FOTO wenn möglich.

| Name | Beschreibung für Copilot |
|---|---|
| `animal_cow` | a brown and white Swiss mountain cow with a large bell on a leather strap |
| `animal_goat` | a curious brown mountain goat with small horns |
| `animal_sheep` | a fluffy white sheep |
| `animal_chicken` | a brown farm chicken |
| `animal_deer` | a shy roe deer |
| `animal_fox` | a red fox |
| `animal_dog_blaess` | a friendly medium-sized mixed-breed farm dog, black and brown with a white blaze on the face and white chest |
| `animal_duck` | a mallard duck |
| `animal_hedgehog` | a hedgehog |
| `animal_squirrel` | a red squirrel |
| `animal_marmot` | an alpine marmot |
| `animal_bird_small` | a blackbird and a great tit |
| `animal_eagle` | a golden eagle with spread wings, top and side view |

### Auftrag 13 – Effekte (Ordner `effekte/`)

Vorlage **F**. Licht, Partikel und Shader baut Claude Code; die Bilder geben Form und Farbe vor.

| Name | Beschreibung für Copilot |
|---|---|
| `fire_sprite` | hand-painted campfire flames, looping animation frames |
| `smoke_sprite` | soft grey smoke puffs, expanding and fading |
| `spark_sprite` | small glowing orange sparks and embers |
| `dust_sprite` | light brown dust clouds |
| `splash_sprite` | water splash and droplets, white and light blue |
| `leaf_sprite` | single falling leaves in green, yellow and orange, various angles |
| `rain_sprite` | rain streaks and small splash rings |
| `cloud_sprite` | soft painted clouds for the sky, isolated |
| `tracks_sheet` | footprints and animal tracks for a tracking game: human boot, roe deer, fox, dog paw, each as a pair, dark on white (Vorlage Z) |

### Auftrag 14 – 2D-Grafik (Ordner `2d/`)

| Name | Bild | Beschreibung für Copilot |
|---|---|---|
| `skill_icons` | I | (je ein Bild) icons for the skills: nature knowledge (leaf and magnifier), orientation (compass), craft (hammer and plank), creativity (paint brush), teamwork (three hands), cooking (pot over fire), first aid (bandage roll), outdoor survival (shelter and fire), organization (calendar and pencil), building (log tower) |
| `badges` | Z | round embroidered patch badges in a 4 × 4 grid, invented scouting themes (knots, tent, fire, canoe, mountain, owl, compass, bridge …), no real organization symbols. Mehrmals erzeugen bis ca. 50 |
| `coin_batzen` | I | an invented old copper coin with a fir tree on it |
| `energy_icon`, `weather_icons`, `daytime_icons` | I | energy (lightning in a leaf), weather: sun, clouds, rain, thunderstorm, fog; times of day |
| `map_markers` | Z | map markers in different shapes and colors: circle, triangle, square, diamond, star, tent symbol, flag symbol |
| `emote_icons` | I | hand gestures: waving, thumbs up, clapping, three-finger scout salute, dancing figure, shrug |
| `valley_map` | Z | a hand-drawn old treasure-map style map of a fictional valley with a village, lake, forest, scout hut, gorge with broken bridge, mountains, a few mysterious marks, no real place names |
| `logbook_pages` | Z | pages of an old scout logbook: knot sketches, faded photos of tents (no recognizable people), song lyrics lines as scribbles, pressed flowers |
| `pennant_patterns` | Z | 12 triangular pennant designs in a grid as grayscale masks: stripes, chevrons, stars, fir tree, wave, sun |
| `signs` | Z | carved wooden signs: «Falkennest», «Bäckerei», «Laden», «Zur Linde», «Bahnhof Lindwil» – each on its own image (Schrift prüfen, Bild-KI verschreibt sich oft) |

---

## 7. Übergabe an Claude Code (technische Vorgaben)

### 7.1 Was du Claude Code sagst

> «Die Bilder für Auftrag <Nr.> liegen in `documentation/grafik/bilder/<ordner>/`. Setz den Auftrag nach
> `documentation/grafik/copilot-auftrag-objekte.md` um.»

Bei Rohmodellen aus Tripo/Meshy oder Animationen aus Mixamo zusätzlich sagen, aus welchem Werkzeug sie stammen
(für die Lizenz).

### 7.2 Vorgaben für jedes Modell

| Regel | Wert |
|---|---|
| Kunststil | Detailliert-stilisiert (E-014); Konzeptbilder und Stilbild sind die Vorlage; Farben aus der Farbfamilie von `palette_main.png` |
| Massstab, Achsen | 1 Einheit = 1 m, Y oben, Vorderseite −Z; Pivot unten Mitte, Türen/Tore an der Angel, Handgegenstände am Griff |
| Platzhalter | Ersetzen unter **gleichem Namen, Pivot, Grundmass und Node-Pfaden** (InteractionArea, InteractionPoint, Kollision); Spiellogik nicht ändern |
| Erzeugung | Kantige Objekte und Pflanzen prozedural: `tools/blender/<bereich>/make_<name>.py`, Masse als benannte Konstanten oben; Quelle `assets/models/source/<name>.blend`, Export `assets/models/<bereich>/<name>.glb` |
| Dreiecke LOD 0 / 1 / 2 | Spielerfigur 15'000/7'000/2'500 · NPC 10'000/5'000/1'500 · Tier gross 8'000/3'000/800 · Tier klein 3'000/1'000/– · Baum 8'000/3'000/Impostor · Busch, Stein, Pflanze 1'500/400/– · Bausatz-Teil 200–2'000 · Gebäude max. 30'000/8'000/1'500 · Requisit 1'000 · Fahrzeug, Boot 10'000/3'000/600. LOD 0 bis 30 m, LOD 1 bis 100 m |
| Texturen | Albedo, Normal (OpenGL), ORM; pro Bausatz ein Trim-Sheet 2048 px, Einzelobjekte 1024 px, Pfadiheim und Figuren 2048 px; keine eingebackenen Schatten |
| Kollision | Einfache Formen, Blender-Suffix `-colonly`/`-convcolonly`; kleine Requisiten ohne |
| Zustände | Sammelstellen: Kindknoten `Full`/`Depleted`; Bauten: `Stage1_Foundation`, `Stage2_Walls`, `Stage3_Roof` …; Verwittert/renoviert über Material-Parameter, nicht als zweites Modell |
| Figuren | Ein Skelett `rig_human` (max. 60 Knochen, Namen nach Godot `SkeletonProfileHumanoid`), drei Körper (Teen, Erwachsen, Kind), modulare Kleidung je Slot, Haut- und Haarfarbe per Material-Parameter, Gesichts-Blend-Shapes `blink`, `smile`, `sad`, `surprised`, `thinking`, `mouth_open`, `eyes_closed`; Aussehen als Ressource `CharacterLook` in `data/` |
| Prüfung | Schaukasten `tests/art/model_showcase.tscn`, GUT-Test `test_art_standards.gd` mit angepassten Budgets |

### 7.3 Animationsliste (für Auftrag 11)

30 FPS, an Ort, Schleifen mit Endung `_loop`.

| Gruppe | Animationen |
|---|---|
| Fortbewegung | `idle_loop`, `idle_look_around`, `walk_loop`, `run_loop`, `jump_start`, `jump_air_loop`, `jump_land`, `fall_loop`, `land_soft`, `swim_idle_loop`, `swim_loop`, `climb_idle_loop`, `climb_up_loop`, `climb_top`, `ladder_loop` |
| Sammeln und Arbeiten | `interact_use`, `pick_up_ground`, `gather_bush`, `gather_wood`, `gather_stone`, `gather_nettle`, `cut_branches`, `hammer_loop`, `saw_loop`, `tie_knot_loop`, `craft_workbench_loop`, `sew_loop`, `place_tent_peg`, `raise_flag`, `carry_idle_loop`, `carry_walk_loop`, `push_open`, `wash_hands` |
| Lager | `cook_stir_loop`, `sit_ground_loop`, `sit_down`, `sit_bench_loop`, `stand_up`, `lie_down`, `sleep_loop`, `wake_up`, `play_guitar_loop`, `play_harmonica_loop`, `sing_loop` |
| Freizeit | `read_map_loop`, `compass_check`, `take_photo`, `fishing_cast`, `fishing_wait_loop`, `fishing_reel_loop`, `fishing_catch`, `bow_draw`, `bow_hold_loop`, `bow_release`, `paddle_left_loop`, `paddle_right_loop`, `kick_ball`, `volley_hit` |
| Halten (Oberkörper) | `hold_torch_loop`, `hold_lantern_loop`, `hold_item_loop`, `hold_staff_walk_loop` |
| Sozial und Emotes | `give_item`, `receive_item`, `talk_gesture_a_loop`, `talk_gesture_b_loop`, `listen_nod_loop`, `emote_wave`, `emote_scout_salute`, `emote_thumbs_up`, `emote_dance_loop`, `emote_clap`, `emote_cheer`, `emote_shrug`, `emote_point`, `emote_laugh`, `emote_think`, `emote_follow_me` |
| NPC | `elder_walk_cane_loop`, `elder_sit_armchair_loop`, `baker_knead_loop`, `baker_braid_loop`, `forester_inspect_tree`, `forester_point`, `farmer_milk_loop`, `farmer_pitchfork_loop`, `sweep_loop`, `market_sell_loop`, `umbrella_walk_loop`, `bench_eat_loop`, `kid_run_play_loop`, `kid_jump_excited`, `kid_sit_circle_loop` |
| Tiere | je Tier: `idle_loop`, `walk_loop`, `run_loop` (wo passend), plus Art-typisch: Kuh `graze_loop`, `lie_down`, `moo`; Ziege `jump`, `bleat`; Reh `idle_alert_loop`, `run_flee_loop`; Fuchs `sneak_loop`, `enter_den`; Hund `sit_loop`, `wag_loop`, `bark`; Ente `swim_loop`, `dive`; Igel `curl_up`; Vögel `fly_loop`, `glide_loop` |

### 7.4 Aufträge ohne Bilder (nur Claude Code)

- **Auftrag 0 – Werkzeuge:** Ordner, gemeinsames Blender-Export-Skript, Budgets nach E-014, Schaukasten,
  Anleitung `documentation/grafik/modelle-erstellen.md`, Blender ins Entscheidungslog.
- **Auftrag 2 – Licht und Atmosphäre:** Tag/Nacht-Himmel (48 Minuten), Wetter-Voreinstellungen, Farbkorrektur,
  Bodenmaterial, Wind für Laub und Gras, See- und Bach-Wasser, Umriss für Interaktion, Bauvorschau,
  Verwitterungs-Parameter, Fernkulisse. Alle Werte in `data/`.

---

## 8. Abnahme

### Bilder (vor der Übergabe)

| Prüfpunkt | Gut, wenn … |
|---|---|
| Stil | es neben dem Stilbild wie aus demselben Spiel aussieht |
| Ansichten | Vorne, Seite, hinten und 3/4 zeigen **dasselbe** Objekt (gleiche Details, gleiche Proportionen) |
| Hintergrund | einfarbig grau bzw. weiss, keine Schatten am Boden, nichts angeschnitten |
| Figuren | A-Pose, Hände und Füsse vollständig, Gesicht frei, keine Fantasie-Finger |
| Farben | warm und natürlich, keine Neonfarben |
| Text und Marken | kein unleserlicher Fantasie-Text, keine Logos, keine Wasserzeichen |
| Dateiname | genau wie in der Tabelle, im richtigen Ordner |

Wenn Copilot dieselbe Figur in den Ansichten verändert: nur die Vorderansicht behalten und die anderen Ansichten
einzeln nachfordern («same character as attached, side view»).

### Modelle (nach Claude Code)

| Prüfpunkt | Wie |
|---|---|
| Aussehen | Schaukasten starten: Mittag, Abend, Nacht, nah und fern |
| Massstab | Neben der 1,70-m-Referenzfigur plausibel |
| Im Spiel | Objekte am gleichen Ort und benutzbar, «[E] Benutzen» erscheint |
| Animation | Schleifen ohne Ruck, Füsse rutschen nicht, Hand hält Gegenstände richtig |
| Leistung | Grafikprofil «Hoch» flüssig |
| Lizenzen | Werkzeuge und fremde Dateien in `THIRD_PARTY_LICENSES.md` |

Gefällt etwas nicht, konkret sagen: «Dach 20 % steiler», «Rinde dunkler, mehr Moos unten», «Gesicht
freundlicher» – und bei Bedarf ein neues Konzeptbild anhängen.

**Speicherplatz:** Nur die gewählten Bilder ins Repository legen, nicht alle Varianten. Werden es sehr viele grosse
Dateien, kann Claude Code später Git LFS einrichten (nach Rückfrage).
