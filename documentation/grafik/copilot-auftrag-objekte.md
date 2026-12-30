# Copilot-Auftrag: Bilder für alle Spielobjekte

Dieses Dokument listet **alle Objekte**, die das Spiel bis zur PC-Alpha (MVP) grafisch braucht, und enthält
zu jedem Objekt die **Bildbeschreibung für Copilot**. Copilot erstellt nur die **Bilder**: Konzeptblätter,
Texturen, Icons, 2D-Grafik. **Claude Code** macht daraus Modelle, Texturen, Animationen und baut sie ins
Godot-Projekt ein.

> **Alle Aufträge 0 bis 14 sind umgesetzt.** Das Dokument bleibt als Katalog der Dateinamen und für neue Objekte. **Seit E-117 gilt der realistische Stil.** Die vorhandenen Bilder entstanden noch mit den alten Vorgaben. Neue Bilder ohne das alte Stilbild als Referenz erzeugen.

Stand: Dezember 2026. Grundlage: Konzept (`documentation/konzept/`), Produktionsstandards, Entscheidungen
E-117 (Kunststil realistisch), E-020 (Palette), E-021 (gute Grafik als Hauptziel, austauschbar) und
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
9. [Dateiliste: jedes Bild mit genauem Dateinamen](#9-dateiliste-jedes-bild-mit-genauem-dateinamen)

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
5. **Speichern** unter dem **genauen Dateinamen aus der Dateiliste** (Abschnitt 9), z. B.
   `documentation/grafik/bilder/vegetation/tree_birch_concept.png`.
6. **Claude Code sagen:** «Bilder für Auftrag 3 liegen bereit, setz ihn um.» (Abschnitt 7)

**Namensregel:** `documentation/grafik/bilder/<ordner>/<name>_<art>.png` – nur Kleinbuchstaben, Ziffern und
Unterstriche, keine Umlaute, keine Leerzeichen. Den Dateinamen **nie** in den Prompt schreiben (sonst malt die
Bild-KI ihn ins Bild).

| Endung `<art>` | Bedeutung |
|---|---|
| `_concept` | Konzeptblatt als Vorlage für ein 3D-Modell (Vorlagen T, M, A, bei Requisiten auch I) |
| `_faces` | Gesichtsblatt einer Figur |
| `_scene` | Ansicht eines Ortes im Umfeld (Stimmung) |
| `_style` | Stilblatt eines Bausatzes (Vorlage S) |
| `_texture` | Kachelbare Textur (Vorlage X) |
| `_icon` | Gegenstand oder Symbol für die Oberfläche (Vorlage I) – bei Gegenständen auch Modellvorlage |
| `_sprite` | Effekt-Bildfolge (Vorlage F) |
| `_2d` | Sonstige 2D-Grafik (Vorlage Z) |
| `.jpg` | Nur eigene Fotos (Moodboard, Referenzfotos) |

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
Style: photorealistic 3D game art for an open-world game set in a fictional Swiss pre-Alpine valley in late
summer. True-to-life proportions and dimensions, physically plausible materials with natural wear, visible
craftsmanship (slightly uneven planks, knots in the wood). Photo-like surface detail, no outlines, no cartoon
or painted look. Natural, slightly muted colors: earthy browns, moss and fir greens, warm beige,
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
Photorealistic surface, fine natural detail.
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
plain pure black background, realistic look, no text.
```

### Z – 2D-Grafik (Karte, Schild, Abzeichen, Wimpel)

```text
<BESCHREIBUNG>. Flat front view, clean graphic look, warm natural colors, plain white background,
square image. No real logos, no real place names, no watermark.
```

---

## 6. Objektkatalog mit Bildbeschreibungen

**Genaue Dateinamen:** Abschnitt 9. **Spalten:** **Name** = Grundname des Objekts · **Bild** = Vorlage aus Abschnitt 5 · **Mass** = ungefähre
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
| `char_scout_teen` | M | 1,70 H | a 14-year-old scout in a beige scout shirt with rolled sleeves, red neckerchief, green hiking shorts, hiking boots | – |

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
| `kit_holz_details` | S | (Ergänzung zu `kit_holz` aus Auftrag 1) door with iron hinges, window frame, railing, ladder, flower box with red geraniums, carved beam ends | FOTO, FARBE |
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

Wichtige Orte bekommen zusätzlich **eine Ansicht im Umfeld** (Vorlage Z0 abgewandelt, Endung `_scene`),
damit Claude Code die Stimmung trifft – siehe Dateiliste.

| Name | Bild | Mass | Beschreibung für Copilot | Anhang |
|---|---|---|---|---|
| `scout_hut_falkennest` | T | 12 × 8 | the old two-storey wooden scout hut «Falkennest» at the forest edge: big gabled shingle roof, wooden balcony, stone chimney, carved wooden sign; two versions side by side: abandoned and overgrown (moss, broken shutters, brambles at the door) / renovated and lively (flower boxes, pennants, warm light in the windows) | SKIZZE, FOTO |
| `scout_hut_interior` | T | – | interior of the scout hut: common room with long table and benches, tiled stove, shelf with old logbooks, wall with photos and pennants, stairs to the attic; view from the entrance | – |
| `scout_hut_falkennest` (_scene) | Z0 | – | the renovated scout hut «Falkennest» in its surroundings: forest edge, fire ring, flagpole, meadow, evening light (kann das Stilbild sein) | – |
| `lindwil_square` (_scene) | Z0 | – | the village square of a fictional Swiss pre-Alpine village: stone fountain, bakery, inn with garden terrace, wooden houses with geraniums, morning light | FOTO |
| `alp_sonnenegg` (_scene) | Z0 | – | an alpine farm on a sunny pasture: farmhouse, barn, cows with bells, wooden fence, mountains behind | FOTO |
| `spiegelsee` (_scene) | Z0 | – | a calm mountain lake with a wooden jetty, small boat rental hut, canoes, bathing meadow, reeds, reflections | – |
| `gorge` (_scene) | Z0 | – | a deep forest gorge with a waterfall and the ruins of an old rope bridge, mist, light rays | – |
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
| `char_faces` | six different friendly teen faces, diverse skin tones and features, front view, in a row |
| `char_hair` | ten hairstyles on the same neutral head: short, medium, long, braid, ponytail, curls, undercut, bun, afro, shaved; 2 rows |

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
| `fire_sprite` | realistic campfire flames, looping animation frames |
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
| Kunststil | Realistisch (E-117); Konzeptbilder geben Form und Farbe vor, nicht den Malstil |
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

- **Auftrag 0 – Werkzeuge:** Ordner, gemeinsames Blender-Export-Skript, Budgets nach den Produktionsstandards, Schaukasten,
  Anleitung `documentation/grafik/modelle-erstellen.md`, Blender ins Entscheidungslog. **Erledigt** (E-040,
  [Anleitung](modelle-erstellen.md)); Ordnernamen der Bereiche siehe dort, Abschnitt 4.
- **Auftrag 2 – Licht und Atmosphäre:** Tag/Nacht-Himmel (48 Minuten), Wetter-Voreinstellungen, Farbkorrektur,
  Bodenmaterial, Wind für Laub und Gras, See- und Bach-Wasser, Umriss für Interaktion, Bauvorschau,
  Verwitterungs-Parameter, Fernkulisse. Alle Werte in `data/`. **Erledigt** (E-056, [Licht und Atmosphäre](licht.md));
  Verwitterung über eigene Modelle und Bauzustände statt über einen Parameter.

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

---

## 9. Dateiliste: jedes Bild mit genauem Dateinamen

Insgesamt **331 Bilder**. Pfade in der Tabelle beginnen nach `documentation/grafik/bilder/`.

Jede Zeile ist **ein** Bild. Speichere es genau unter diesem Pfad (im Spiel-Branch). Die Spalte
«Vorlage» verweist auf Abschnitt 5, die Beschreibung für Copilot steht im Objektkatalog (Abschnitt 6)
unter dem Grundnamen. Dieselbe Liste liegt als Tabelle für Claude Code in
`documentation/grafik/bilder/dateiliste.csv` (Claude Code prüft damit, welche Bilder noch fehlen).

Animationen (Auftrag 11) brauchen keine Copilot-Bilder: Mixamo- und Rokoko-Dateien unter
`documentation/grafik/bilder/animationen/<animationsname>.fbx` ablegen (Namen aus Abschnitt 7.3).

### Stil und Moodboard (zuerst)

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 1 | `stil/stilbild_style.png` | Z0 | Stilbild Pfadiheim – Stilreferenz für alles |
| 2 | `stil/moodboard_01_licht.jpg` | Foto | Eigenes Foto: Voralpen-Tal am Nachmittag |
| 3 | `stil/moodboard_02_holzhaus.jpg` | Foto | Eigenes Foto: altes Holzhaus |
| 4 | `stil/moodboard_03_wald.jpg` | Foto | Eigenes Foto: Mischwald mit Farn |
| 5 | `stil/moodboard_04_lager.jpg` | Foto | Eigenes Foto: Pfadilager ohne Personen und Logos |

### Auftrag 1 – Stil-Test

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 6 | `stiltest/tree_pine_concept.png` | T | Weisstanne |
| 7 | `stiltest/tree_birch_concept.png` | T | Birke |
| 8 | `stiltest/grass_tuft_concept.png` | T | Grasbüschel |
| 9 | `stiltest/fern_concept.png` | T | Farn |
| 10 | `stiltest/rock_small_concept.png` | T | Feldstein mit Moos |
| 11 | `stiltest/kit_holz_style.png` | S | Stilblatt Holzbausatz |
| 12 | `stiltest/kit_holz_planks_texture.png` | X | Verwitterte Holzbretter |
| 13 | `stiltest/feuerstelle_concept.png` | T | Feuerstelle |
| 14 | `stiltest/sitzbank_concept.png` | T | Sitzbank aus Rundholz |
| 15 | `stiltest/char_scout_teen_concept.png` | M | Pfadi im Pfadihemd (Stil-Test-Figur) |
| 16 | `stiltest/char_scout_teen_faces.png` | Gesicht | Gesichtsblatt der Stil-Test-Figur |

### Auftrag 3 – Vegetation

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 17 | `vegetation/tree_pine_tall_concept.png` | T | Hohe alte Fichte |
| 18 | `vegetation/tree_leaf_concept.png` | T | Buche |
| 19 | `vegetation/tree_beech_old_concept.png` | T | Uralte Buche mit Kerbe (Quest) |
| 20 | `vegetation/tree_maple_concept.png` | T | Bergahorn |
| 21 | `vegetation/tree_larch_concept.png` | T | Lärche |
| 22 | `vegetation/tree_dead_concept.png` | T | Abgestorbene Tanne |
| 23 | `vegetation/log_fallen_concept.png` | T | Umgestürzter Baum |
| 24 | `vegetation/tree_stump_concept.png` | T | Drei Baumstrünke |
| 25 | `vegetation/bush_hazel_concept.png` | T | Haselstrauch |
| 26 | `vegetation/bush_round_concept.png` | T | Runder Busch |
| 27 | `vegetation/bush_blackberry_concept.png` | T | Brombeeren dicht / zurückgeschnitten |
| 28 | `vegetation/grass_tuft_dry_concept.png` | T | Trockenes Gras |
| 29 | `vegetation/flowers_meadow_concept.png` | T | Wiesenblumen |
| 30 | `vegetation/flowers_alpine_concept.png` | T | Enzian und Alpenrosen |
| 31 | `vegetation/reeds_concept.png` | T | Schilf |
| 32 | `vegetation/water_lily_concept.png` | T | Seerosen |
| 33 | `vegetation/moss_patch_concept.png` | T | Moospolster |
| 34 | `vegetation/mushroom_cluster_concept.png` | T | Deko-Pilze |
| 35 | `vegetation/sapling_concept.png` | T | Setzling mit Pfahl |
| 36 | `vegetation/neophyte_balsam_concept.png` | T | Drüsiges Springkraut |
| 37 | `vegetation/rock_large_concept.png` | T | Findling |
| 38 | `vegetation/rock_cliff_kit_style.png` | S | Felswand-Teile |
| 39 | `vegetation/stream_stones_concept.png` | T | Bach- und Trittsteine |
| 40 | `vegetation/bark_fir_texture.png` | X | Tannenrinde |
| 41 | `vegetation/bark_birch_texture.png` | X | Birkenrinde |
| 42 | `vegetation/bark_beech_texture.png` | X | Buchenrinde |
| 43 | `vegetation/leaves_cards_2d.png` | Z | Blattbüschel für Laubkarten |

### Auftrag 4 – Sammelstellen

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 44 | `sammeln/gather_totholz_concept.png` | T | Totholz voll / abgesammelt |
| 45 | `sammeln/gather_steinhaufen_concept.png` | T | Steinhaufen voll / abgesammelt |
| 46 | `sammeln/gather_beerenstrauch_concept.png` | T | Beerenstrauch voll / leer |
| 47 | `sammeln/gather_brennnesseln_concept.png` | T | Brennnesseln voll / geschnitten |
| 48 | `sammeln/gather_mushrooms_concept.png` | T | Speisepilze voll / leer |
| 49 | `sammeln/gather_herbs_concept.png` | T | Kräuter voll / geschnitten |

### Auftrag 5 – Bausätze

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 50 | `bausatz/kit_holz_details_style.png` | S | Ergänzung Holzbausatz: Tür, Geländer, Leiter, Blumenkiste |
| 51 | `bausatz/kit_holz_planks_fresh_texture.png` | X | Helle neue Bretter |
| 52 | `bausatz/kit_holz_planks_dark_texture.png` | X | Dunkle sonnenverbrannte Bretter |
| 53 | `bausatz/kit_holz_shingles_texture.png` | X | Holzschindeln |
| 54 | `bausatz/kit_stein_style.png` | S | Stilblatt Steinbausatz |
| 55 | `bausatz/kit_stein_rubble_texture.png` | X | Bruchsteinmauer |
| 56 | `bausatz/kit_pionier_style.png` | S | Stilblatt Pionierbau |
| 57 | `bausatz/kit_pionier_rope_texture.png` | X | Hanfseil |
| 58 | `bausatz/kit_pionier_canvas_texture.png` | X | Zeltblache |
| 59 | `bausatz/kit_zaun_style.png` | S | Stilblatt Weidezaun |

### Auftrag 6 – Baubare Gebäude und Lagerbauten

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 60 | `bauten/workbench_concept.png` | T | workbench |
| 61 | `bauten/sewing_table_concept.png` | T | sewing table |
| 62 | `bauten/tent_2p_concept.png` | T | tent 2p |
| 63 | `bauten/tent_group_concept.png` | T | tent group |
| 64 | `bauten/shelter_concept.png` | T | shelter |
| 65 | `bauten/forest_hut_concept.png` | T | forest hut |
| 66 | `bauten/treehouse_concept.png` | T | treehouse |
| 67 | `bauten/lookout_tower_concept.png` | T | lookout tower |
| 68 | `bauten/camp_gate_concept.png` | T | camp gate |
| 69 | `bauten/camp_kitchen_concept.png` | T | camp kitchen |
| 70 | `bauten/flagpole_concept.png` | T | flagpole |
| 71 | `bauten/pennant_line_concept.png` | T | pennant line |
| 72 | `bauten/chest_personal_concept.png` | T | chest personal |
| 73 | `bauten/storage_rack_concept.png` | T | storage rack |
| 74 | `bauten/picnic_table_concept.png` | T | picnic table |
| 75 | `bauten/woodpile_concept.png` | T | woodpile |
| 76 | `bauten/suspension_bridge_concept.png` | T | suspension bridge |

### Auftrag 7 – Orte und Landmarken

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 77 | `orte/scout_hut_falkennest_concept.png` | T | Pfadiheim verwildert / renoviert |
| 78 | `orte/scout_hut_falkennest_scene.png` | Z0 | Pfadiheim im Umfeld (= Stilbild, falls passend) |
| 79 | `orte/scout_hut_interior_concept.png` | T | Innenraum Pfadiheim |
| 80 | `orte/lindwil_square_scene.png` | Z0 | Dorfplatz Lindwil mit Brunnen, Bäckerei, Beiz |
| 81 | `orte/alp_sonnenegg_scene.png` | Z0 | Alp Sonnenegg mit Hof, Stall, Kühen |
| 82 | `orte/spiegelsee_scene.png` | Z0 | See mit Steg, Bootsverleih, Badeplatz |
| 83 | `orte/gorge_scene.png` | Z0 | Schlucht mit zerstörter Hängebrücke |
| 84 | `orte/lw_bakery_concept.png` | T | lw bakery |
| 85 | `orte/lw_shop_concept.png` | T | lw shop |
| 86 | `orte/lw_town_hall_concept.png` | T | lw town hall |
| 87 | `orte/lw_inn_concept.png` | T | lw inn |
| 88 | `orte/lw_care_home_concept.png` | T | lw care home |
| 89 | `orte/lw_house_aunt_concept.png` | T | lw house aunt |
| 90 | `orte/lw_house_imhof_concept.png` | T | lw house imhof |
| 91 | `orte/lw_house_a_concept.png` | T | lw house a |
| 92 | `orte/lw_house_b_concept.png` | T | lw house b |
| 93 | `orte/lw_house_c_concept.png` | T | lw house c |
| 94 | `orte/lw_fountain_concept.png` | T | lw fountain |
| 95 | `orte/lw_market_stall_concept.png` | T | lw market stall |
| 96 | `orte/lw_hotel_gubler_concept.png` | T | lw hotel gubler |
| 97 | `orte/station_building_concept.png` | T | station building |
| 98 | `orte/rail_track_kit_style.png` | S | Gleisteile |
| 99 | `orte/train_regional_concept.png` | T | train regional |
| 100 | `orte/hunting_stand_concept.png` | T | hunting stand |
| 101 | `orte/fox_den_concept.png` | T | fox den |
| 102 | `orte/cairn_concept.png` | T | cairn |
| 103 | `orte/trail_sign_concept.png` | T | trail sign |
| 104 | `orte/wayside_cross_concept.png` | T | wayside cross |
| 105 | `orte/viewpoint_adlerkanzel_concept.png` | T | viewpoint adlerkanzel |
| 106 | `orte/footbridge_stream_concept.png` | T | footbridge stream |
| 107 | `orte/alp_farmhouse_concept.png` | T | alp farmhouse |
| 108 | `orte/alp_barn_concept.png` | T | alp barn |
| 109 | `orte/alp_dairy_concept.png` | T | alp dairy |
| 110 | `orte/alp_farm_shop_concept.png` | T | alp farm shop |
| 111 | `orte/alp_trough_concept.png` | T | alp trough |
| 112 | `orte/lake_jetty_concept.png` | T | lake jetty |
| 113 | `orte/boat_rental_concept.png` | T | boat rental |
| 114 | `orte/swim_area_concept.png` | T | swim area |
| 115 | `orte/volleyball_court_concept.png` | T | volleyball court |
| 116 | `orte/gorge_walls_concept.png` | T | gorge walls |
| 117 | `orte/bridge_ruins_concept.png` | T | bridge ruins |
| 118 | `orte/mountains_distant_2d.png` | Z | Bergpanorama Grauhorn, Falkenstock |

### Auftrag 8 – Requisiten

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 119 | `requisiten/lantern_concept.png` | I | lantern |
| 120 | `requisiten/torch_wall_concept.png` | I | torch wall |
| 121 | `requisiten/mailbox_concept.png` | I | mailbox |
| 122 | `requisiten/crate_concept.png` | I | crate |
| 123 | `requisiten/barrel_concept.png` | I | barrel |
| 124 | `requisiten/bucket_concept.png` | I | bucket |
| 125 | `requisiten/sack_concept.png` | I | sack |
| 126 | `requisiten/milk_can_concept.png` | I | milk can |
| 127 | `requisiten/hay_bale_concept.png` | I | hay bale |
| 128 | `requisiten/wheelbarrow_concept.png` | I | wheelbarrow |
| 129 | `requisiten/pitchfork_concept.png` | I | pitchfork |
| 130 | `requisiten/rake_concept.png` | I | rake |
| 131 | `requisiten/broom_concept.png` | I | broom |
| 132 | `requisiten/sawhorse_concept.png` | I | sawhorse |
| 133 | `requisiten/archery_target_concept.png` | I | archery target |
| 134 | `requisiten/orienteering_post_concept.png` | I | orienteering post |
| 135 | `requisiten/football_goal_concept.png` | I | football goal |
| 136 | `requisiten/treasure_chest_concept.png` | I | treasure chest |
| 137 | `requisiten/trash_items_concept.png` | I | trash items |
| 138 | `requisiten/armchair_concept.png` | I | armchair |
| 139 | `requisiten/paddle_concept.png` | I | paddle |
| 140 | `requisiten/info_sign_concept.png` | T | info sign |
| 141 | `requisiten/bulletin_board_concept.png` | T | bulletin board |
| 142 | `requisiten/cowbell_rack_concept.png` | T | cowbell rack |
| 143 | `requisiten/sawmill_concept.png` | T | sawmill |
| 144 | `requisiten/oven_bakery_concept.png` | T | oven bakery |
| 145 | `requisiten/climbing_wall_concept.png` | T | climbing wall |
| 146 | `requisiten/trash_bins_concept.png` | T | trash bins |
| 147 | `requisiten/canoe_concept.png` | T | canoe |
| 148 | `requisiten/rowboat_concept.png` | T | rowboat |

### Auftrag 9 – Gegenstände (Icon + Modellvorlage)

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 149 | `gegenstaende/holz_icon.png` | I | holz |
| 150 | `gegenstaende/bretter_icon.png` | I | bretter |
| 151 | `gegenstaende/stein_icon.png` | I | stein |
| 152 | `gegenstaende/fasern_icon.png` | I | fasern |
| 153 | `gegenstaende/seil_icon.png` | I | seil |
| 154 | `gegenstaende/stoff_icon.png` | I | stoff |
| 155 | `gegenstaende/naegel_icon.png` | I | naegel |
| 156 | `gegenstaende/farbe_icon.png` | I | farbe |
| 157 | `gegenstaende/beeren_icon.png` | I | beeren |
| 158 | `gegenstaende/mehl_icon.png` | I | mehl |
| 159 | `gegenstaende/milch_icon.png` | I | milch |
| 160 | `gegenstaende/gemuese_icon.png` | I | gemuese |
| 161 | `gegenstaende/kraeuter_icon.png` | I | kraeuter |
| 162 | `gegenstaende/pilze_icon.png` | I | pilze |
| 163 | `gegenstaende/kekse_icon.png` | I | kekse |
| 164 | `gegenstaende/zopf_icon.png` | I | zopf |
| 165 | `gegenstaende/fish_trout_icon.png` | I | fish trout |
| 166 | `gegenstaende/fish_perch_icon.png` | I | fish perch |
| 167 | `gegenstaende/fish_pike_icon.png` | I | fish pike |
| 168 | `gegenstaende/fish_whitefish_icon.png` | I | fish whitefish |
| 169 | `gegenstaende/fish_char_icon.png` | I | fish char |
| 170 | `gegenstaende/wanderstock_icon.png` | I | wanderstock |
| 171 | `gegenstaende/zeltpflock_icon.png` | I | zeltpflock |
| 172 | `gegenstaende/hebel_ast_icon.png` | I | hebel ast |
| 173 | `gegenstaende/gartenschere_icon.png` | I | gartenschere |
| 174 | `gegenstaende/hammer_icon.png` | I | hammer |
| 175 | `gegenstaende/saege_icon.png` | I | saege |
| 176 | `gegenstaende/kompass_icon.png` | I | kompass |
| 177 | `gegenstaende/karte_icon.png` | I | karte |
| 178 | `gegenstaende/lagerbuch_icon.png` | I | lagerbuch |
| 179 | `gegenstaende/taschenlampe_icon.png` | I | taschenlampe |
| 180 | `gegenstaende/taschenmesser_icon.png` | I | taschenmesser |
| 181 | `gegenstaende/angelrute_icon.png` | I | angelrute |
| 182 | `gegenstaende/bogen_icon.png` | I | bogen |
| 183 | `gegenstaende/pfeil_icon.png` | I | pfeil |
| 184 | `gegenstaende/kamera_icon.png` | I | kamera |
| 185 | `gegenstaende/kochtopf_icon.png` | I | kochtopf |
| 186 | `gegenstaende/kochloeffel_icon.png` | I | kochloeffel |
| 187 | `gegenstaende/trinkflasche_icon.png` | I | trinkflasche |
| 188 | `gegenstaende/schlafsack_icon.png` | I | schlafsack |
| 189 | `gegenstaende/fackel_icon.png` | I | fackel |
| 190 | `gegenstaende/laterne_hand_icon.png` | I | laterne hand |
| 191 | `gegenstaende/gitarre_icon.png` | I | gitarre |
| 192 | `gegenstaende/mundharmonika_icon.png` | I | mundharmonika |
| 193 | `gegenstaende/halstuch_icon.png` | I | halstuch |
| 194 | `gegenstaende/wimpel_icon.png` | I | wimpel |
| 195 | `gegenstaende/postkarte_icon.png` | I | postkarte |
| 196 | `gegenstaende/dankeskarte_icon.png` | I | dankeskarte |
| 197 | `gegenstaende/abzeichen_icon.png` | I | abzeichen |

### Auftrag 10 – Figuren: Körper, Gesichter, Frisuren

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 198 | `figuren/char_base_teen_a_concept.png` | M | Teen-Körper schmal |
| 199 | `figuren/char_base_teen_b_concept.png` | M | Teen-Körper kräftiger |
| 200 | `figuren/char_base_adult_concept.png` | M | Erwachsenen-Körper |
| 201 | `figuren/char_base_child_concept.png` | M | Kinder-Körper 1,25 m |
| 202 | `figuren/char_faces_concept.png` | Gesicht | Sechs Teen-Gesichter |
| 203 | `figuren/char_hair_concept.png` | T | Zehn Frisuren |

### Auftrag 10 – Figuren: Kleidung

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 204 | `figuren/kleidung/pfadihemd_kurz_concept.png` | T | pfadihemd kurz |
| 205 | `figuren/kleidung/pfadihemd_lang_concept.png` | T | pfadihemd lang |
| 206 | `figuren/kleidung/tshirt_concept.png` | T | tshirt |
| 207 | `figuren/kleidung/tshirt_lager_concept.png` | T | tshirt lager |
| 208 | `figuren/kleidung/pulli_strick_concept.png` | T | pulli strick |
| 209 | `figuren/kleidung/faserpelz_concept.png` | T | faserpelz |
| 210 | `figuren/kleidung/regenjacke_concept.png` | T | regenjacke |
| 211 | `figuren/kleidung/windjacke_concept.png` | T | windjacke |
| 212 | `figuren/kleidung/baeckerschuerze_concept.png` | T | baeckerschuerze |
| 213 | `figuren/kleidung/gilet_concept.png` | T | gilet |
| 214 | `figuren/kleidung/wanderhose_lang_concept.png` | T | wanderhose lang |
| 215 | `figuren/kleidung/wanderhose_kurz_concept.png` | T | wanderhose kurz |
| 216 | `figuren/kleidung/jeans_concept.png` | T | jeans |
| 217 | `figuren/kleidung/trainerhose_concept.png` | T | trainerhose |
| 218 | `figuren/kleidung/wanderrock_concept.png` | T | wanderrock |
| 219 | `figuren/kleidung/latzhose_concept.png` | T | latzhose |
| 220 | `figuren/kleidung/wanderschuhe_concept.png` | T | wanderschuhe |
| 221 | `figuren/kleidung/turnschuhe_concept.png` | T | turnschuhe |
| 222 | `figuren/kleidung/gummistiefel_concept.png` | T | gummistiefel |
| 223 | `figuren/kleidung/sandalen_concept.png` | T | sandalen |
| 224 | `figuren/kleidung/cap_concept.png` | T | cap |
| 225 | `figuren/kleidung/sonnenhut_concept.png` | T | sonnenhut |
| 226 | `figuren/kleidung/wollmuetze_concept.png` | T | wollmuetze |
| 227 | `figuren/kleidung/stirnband_concept.png` | T | stirnband |
| 228 | `figuren/kleidung/pfadihut_breit_concept.png` | T | pfadihut breit |
| 229 | `figuren/kleidung/regenhut_concept.png` | T | regenhut |
| 230 | `figuren/kleidung/rucksack_klein_concept.png` | T | rucksack klein |
| 231 | `figuren/kleidung/rucksack_mittel_concept.png` | T | rucksack mittel |
| 232 | `figuren/kleidung/rucksack_gross_concept.png` | T | rucksack gross |
| 233 | `figuren/kleidung/krawatte_concept.png` | T | krawatte |
| 234 | `figuren/kleidung/brille_concept.png` | T | brille |
| 235 | `figuren/kleidung/sonnenbrille_concept.png` | T | sonnenbrille |
| 236 | `figuren/kleidung/uhr_concept.png` | T | uhr |
| 237 | `figuren/kleidung/armband_geflochten_concept.png` | T | armband geflochten |
| 238 | `figuren/kleidung/fernglas_concept.png` | T | fernglas |

### Auftrag 10 – Figuren: NPCs

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 239 | `figuren/npc/npc_eule_concept.png` | M | Eule |
| 240 | `figuren/npc/npc_eule_faces.png` | Gesicht | Gesichtsblatt Eule |
| 241 | `figuren/npc/npc_great_aunt_concept.png` | M | Great Aunt |
| 242 | `figuren/npc/npc_great_aunt_faces.png` | Gesicht | Gesichtsblatt Great Aunt |
| 243 | `figuren/npc/npc_imhof_concept.png` | M | Imhof |
| 244 | `figuren/npc/npc_imhof_faces.png` | Gesicht | Gesichtsblatt Imhof |
| 245 | `figuren/npc/npc_gisler_concept.png` | M | Gisler |
| 246 | `figuren/npc/npc_gisler_faces.png` | Gesicht | Gesichtsblatt Gisler |
| 247 | `figuren/npc/npc_rueegg_concept.png` | M | Rueegg |
| 248 | `figuren/npc/npc_rueegg_faces.png` | Gesicht | Gesichtsblatt Rueegg |
| 249 | `figuren/npc/npc_zbinden_father_concept.png` | M | Zbinden Father |
| 250 | `figuren/npc/npc_zbinden_father_faces.png` | Gesicht | Gesichtsblatt Zbinden Father |
| 251 | `figuren/npc/npc_zbinden_mother_concept.png` | M | Zbinden Mother |
| 252 | `figuren/npc/npc_zbinden_mother_faces.png` | Gesicht | Gesichtsblatt Zbinden Mother |
| 253 | `figuren/npc/npc_zbinden_kid_concept.png` | M | Zbinden Kid |
| 254 | `figuren/npc/npc_zbinden_kid_faces.png` | Gesicht | Gesichtsblatt Zbinden Kid |
| 255 | `figuren/npc/npc_gubler_concept.png` | M | Gubler |
| 256 | `figuren/npc/npc_gubler_faces.png` | Gesicht | Gesichtsblatt Gubler |
| 257 | `figuren/npc/npc_luca_concept.png` | M | Luca |
| 258 | `figuren/npc/npc_luca_faces.png` | Gesicht | Gesichtsblatt Luca |
| 259 | `figuren/npc/npc_ayla_concept.png` | M | Ayla |
| 260 | `figuren/npc/npc_ayla_faces.png` | Gesicht | Gesichtsblatt Ayla |
| 261 | `figuren/npc/npc_shopkeeper_concept.png` | M | npc shopkeeper |
| 262 | `figuren/npc/npc_station_master_concept.png` | M | npc station master |
| 263 | `figuren/npc/npc_innkeeper_concept.png` | M | npc innkeeper |
| 264 | `figuren/npc/npc_boat_renter_concept.png` | M | npc boat renter |
| 265 | `figuren/npc/npc_carer_concept.png` | M | npc carer |
| 266 | `figuren/npc/npc_wolf_kids_concept.png` | M | Sechs Wolfskinder in einer Reihe |
| 267 | `figuren/npc/npc_beaver_kids_concept.png` | M | Vier Biberkinder in einer Reihe |

### Auftrag 12 – Tiere

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 268 | `tiere/animal_cow_concept.png` | A | animal cow |
| 269 | `tiere/animal_goat_concept.png` | A | animal goat |
| 270 | `tiere/animal_sheep_concept.png` | A | animal sheep |
| 271 | `tiere/animal_chicken_concept.png` | A | animal chicken |
| 272 | `tiere/animal_deer_concept.png` | A | animal deer |
| 273 | `tiere/animal_fox_concept.png` | A | animal fox |
| 274 | `tiere/animal_dog_blaess_concept.png` | A | animal dog blaess |
| 275 | `tiere/animal_duck_concept.png` | A | animal duck |
| 276 | `tiere/animal_hedgehog_concept.png` | A | animal hedgehog |
| 277 | `tiere/animal_squirrel_concept.png` | A | animal squirrel |
| 278 | `tiere/animal_marmot_concept.png` | A | animal marmot |
| 279 | `tiere/animal_bird_small_concept.png` | A | animal bird small |
| 280 | `tiere/animal_eagle_concept.png` | A | animal eagle |

### Auftrag 13 – Effekte

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 281 | `effekte/fire_sprite.png` | F | fire |
| 282 | `effekte/smoke_sprite.png` | F | smoke |
| 283 | `effekte/spark_sprite.png` | F | spark |
| 284 | `effekte/dust_sprite.png` | F | dust |
| 285 | `effekte/splash_sprite.png` | F | splash |
| 286 | `effekte/leaf_sprite.png` | F | leaf |
| 287 | `effekte/rain_sprite.png` | F | rain |
| 288 | `effekte/cloud_sprite.png` | F | cloud |
| 289 | `effekte/tracks_2d.png` | Z | Fuss- und Tierspuren |

### Auftrag 14 – 2D-Grafik und Symbole

| Nr. | Datei | Vorlage | Inhalt |
|---|---|---|---|
| 290 | `2d/skill_nature_icon.png` | I | Fähigkeit Naturkenntnisse |
| 291 | `2d/skill_orientation_icon.png` | I | Fähigkeit Orientierung |
| 292 | `2d/skill_craft_icon.png` | I | Fähigkeit Handwerk |
| 293 | `2d/skill_creativity_icon.png` | I | Fähigkeit Kreativität |
| 294 | `2d/skill_teamwork_icon.png` | I | Fähigkeit Teamfähigkeit |
| 295 | `2d/skill_cooking_icon.png` | I | Fähigkeit Kochen |
| 296 | `2d/skill_first_aid_icon.png` | I | Fähigkeit Erste Hilfe |
| 297 | `2d/skill_survival_icon.png` | I | Fähigkeit Überleben in der Natur |
| 298 | `2d/skill_organization_icon.png` | I | Fähigkeit Organisation |
| 299 | `2d/skill_building_icon.png` | I | Fähigkeit Baukunst |
| 300 | `2d/badges_01_2d.png` | Z | Abzeichen-Raster 1 (16 Stück) |
| 301 | `2d/badges_02_2d.png` | Z | Abzeichen-Raster 2 (16 Stück) |
| 302 | `2d/badges_03_2d.png` | Z | Abzeichen-Raster 3 (16 Stück) |
| 303 | `2d/badges_04_2d.png` | Z | Abzeichen-Raster 4 (16 Stück) |
| 304 | `2d/coin_batzen_icon.png` | I | Batzen-Münze |
| 305 | `2d/energy_icon.png` | I | Energie |
| 306 | `2d/weather_sun_icon.png` | I | Wetter Sonne |
| 307 | `2d/weather_cloudy_icon.png` | I | Wetter bewölkt |
| 308 | `2d/weather_rain_icon.png` | I | Wetter Regen |
| 309 | `2d/weather_thunderstorm_icon.png` | I | Wetter Gewitter |
| 310 | `2d/weather_fog_icon.png` | I | Wetter Nebel |
| 311 | `2d/daytime_morning_icon.png` | I | Tageszeit Morgen |
| 312 | `2d/daytime_noon_icon.png` | I | Tageszeit Mittag |
| 313 | `2d/daytime_evening_icon.png` | I | Tageszeit Abend |
| 314 | `2d/daytime_night_icon.png` | I | Tageszeit Nacht |
| 315 | `2d/map_markers_2d.png` | Z | Kartenmarkierungen Form + Farbe |
| 316 | `2d/emote_wave_icon.png` | I | Emote Winken |
| 317 | `2d/emote_thumbs_up_icon.png` | I | Emote Daumen hoch |
| 318 | `2d/emote_clap_icon.png` | I | Emote Klatschen |
| 319 | `2d/emote_scout_salute_icon.png` | I | Emote Pfadigruss |
| 320 | `2d/emote_dance_icon.png` | I | Emote Tanzen |
| 321 | `2d/emote_shrug_icon.png` | I | Emote Schulterzucken |
| 322 | `2d/valley_map_2d.png` | Z | Handgezeichnete Talkarte |
| 323 | `2d/logbook_page_01_2d.png` | Z | Lagerbuch-Seite 1 |
| 324 | `2d/logbook_page_02_2d.png` | Z | Lagerbuch-Seite 2 |
| 325 | `2d/logbook_page_03_2d.png` | Z | Lagerbuch-Seite 3 |
| 326 | `2d/pennant_patterns_2d.png` | Z | 12 Wimpelmuster als Graustufen-Maske |
| 327 | `2d/sign_falkennest_2d.png` | Z | Holzschild «Falkennest» |
| 328 | `2d/sign_baeckerei_2d.png` | Z | Holzschild «Bäckerei» |
| 329 | `2d/sign_laden_2d.png` | Z | Holzschild «Laden» |
| 330 | `2d/sign_zur_linde_2d.png` | Z | Holzschild «Zur Linde» |
| 331 | `2d/sign_bahnhof_lindwil_2d.png` | Z | Holzschild «Bahnhof Lindwil» |
