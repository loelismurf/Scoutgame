# Copilot-Auftrag: Grafik für alle Spielobjekte

Dieses Dokument enthält **alle Objekte**, die das Spiel bis zur PC-Alpha (MVP) grafisch braucht, und
**fertige Prompts**, mit denen GitHub Copilot (Premium-Modelle, Agent-Modus oder Coding-Agent) sie herstellt.
Zu jedem Auftrag steht genau, **was du hochladen bzw. anhängen musst**, damit die KI gute Ergebnisse liefert.

Stand: Dezember 2026. Grundlage: Konzept (`documentation/konzept/`), Produktionsstandards, Entscheidungen
E-014 (Kunststil detailliert-stilisiert), E-020 (Palette), E-021 (gute Grafik als Hauptziel, austauschbar) und
der Stand des Godot-Projekts (Platzhalter-Szenen, Bausätze, Welt «Tannental»).

---

## Inhalt

1. [Wichtig vorab](#1-wichtig-vorab)
2. [So arbeitest du mit diesem Dokument](#2-so-arbeitest-du-mit-diesem-dokument)
3. [Was du hochladen musst](#3-was-du-hochladen-musst)
4. [Welches Objekt entsteht wie (Werkzeugkette)](#4-welches-objekt-entsteht-wie-werkzeugkette)
5. [Master-Prompt (immer zuerst einfügen)](#5-master-prompt-immer-zuerst-einfügen)
6. [Die Aufträge 0–14 mit allen Objekten](#6-die-aufträge-014-mit-allen-objekten)
7. [Vorlagen für Bild-KI (Konzeptblätter, Icons)](#7-vorlagen-für-bild-ki-konzeptblätter-icons)
8. [Abnahme: so prüfst du, was Copilot geliefert hat](#8-abnahme-so-prüfst-du-was-copilot-geliefert-hat)

---

## 1. Wichtig vorab

| Punkt | Was das bedeutet |
|---|---|
| **Copilot zeichnet nicht selbst in 3D** | Copilot schreibt Code. Er erzeugt 3D-Modelle, indem er **Blender-Python-Skripte** schreibt (Modelle, UVs, Texturen, Skelett, Export) und die **Godot-Szenen, Shader und Partikel** baut. Für organische Formen (Gesichter, Tiere) brauchst du zusätzlich eine **Bild-KI** (Konzeptblätter) und optional ein **Bild-zu-3D-Werkzeug**. Siehe Abschnitt 4. |
| **Branch muss auf GitHub sein** | Das Godot-Projekt liegt im lokalen Branch `claude/godot-3d-game-project-86b831` und ist noch nicht gepusht. Der Copilot-Coding-Agent auf GitHub sieht nur, was auf GitHub liegt. Vorher pushen oder in VS Code im Agent-Modus lokal arbeiten. |
| **Zwei Kunststil-Stände** | Der Spiel-Branch arbeitet noch mit Low-Poly-Palette (E-020). Der Branch `claude/godot-graphics-roadmap-e443dd` hat den Kunststil auf **detailliert-stilisiert** umgestellt (E-014) und höhere Budgets festgelegt. Dieses Dokument gilt für **E-014** (coole Grafik). Die Palette bleibt als **Farbleitfaden**. Auftrag 0 gleicht die Budgets im Projekt an. |
| **Namen und Pivots bleiben** | Jedes neue Modell ersetzt einen Platzhalter **unter demselben Namen und mit demselben Pivot** (z. B. `kit_holz_wall_2m`). Dann funktionieren Welt, Bauen, Netzwerk und Spielstände ohne Code-Änderung. |
| **Keine Marken, keine Logos** | Keine Logos oder Zeichen von PBS, WOSM, WAGGGS, SBB, Victorinox usw. Keine echten Personen. Kein Nachbau eines bestehenden Spiels – auch nicht als «Stil von …» im Prompt. |
| **Lizenzen** | Jede fremde Datei (Foto, Textur, Modell, Animation) zuerst in `THIRD_PARTY_LICENSES.md` eintragen. Nur eigene Fotos, CC0 oder klar erlaubte Lizenzen. Neue Werkzeuge oder Dienste (Blender, Bild-zu-3D, Mixamo) ins Entscheidungslog. |
| **Premium-Anfragen sparen** | Ein Auftrag = ein Paket mit 3–10 Objekten. Zu grosse Aufträge werden ungenau, zu kleine verschwenden Anfragen. Immer zuerst den Stil-Test (Auftrag 1) abnehmen, bevor der Rest gebaut wird. |

---

## 2. So arbeitest du mit diesem Dokument

1. **Auftrag wählen** (Reihenfolge siehe unten).
2. **Hochladen vorbereiten:** Dateien und Bilder gemäss Abschnitt 3 und der Liste beim Auftrag bereitlegen.
   Referenzbilder in `documentation/grafik/referenzen/<auftrag>/` ins Repository legen und committen, damit der
   Coding-Agent sie sieht.
3. **Prompt zusammensetzen:** Master-Prompt (Abschnitt 5) + Auftrags-Prompt (Abschnitt 6) in **ein**
   GitHub-Issue kopieren. Bilder direkt ins Issue ziehen. Issue an Copilot zuweisen.
   *Alternative in VS Code:* Copilot Chat → Agent-Modus → Dateien mit `#file` anhängen, Bilder ins Chatfenster ziehen.
4. **Ergebnis prüfen** mit der Abnahme-Liste (Abschnitt 8), im Pull Request Rückmeldungen als Kommentar geben.
5. **Mergen**, wenn Tests grün sind und es dir gefällt.

**Empfohlene Reihenfolge:**

| Schritt | Auftrag | Warum |
|---|---|---|
| 1 | 0 – Werkzeuge und Ordner | Ohne Export-Skript und Schaukasten wird jedes Modell anders |
| 2 | 1 – Stil-Test | Ein kleiner Ausschnitt in Zielqualität. **Erst weiter, wenn der Look gefällt** |
| 3 | 2 – Licht, Himmel, Shader | Bringt am meisten «Wow» pro Aufwand |
| 4 | 10 + 11 – Figuren und Animationen | Die Spielerfigur sieht man immer |
| 5 | 3 – Vegetation | Füllt die ganze Welt |
| 6 | 5 – Bausätze | Alle Häuser bestehen daraus |
| 7 | 7 – Orte und Landmarken | Pfadiheim, Lindwil, Alp, See, Schlucht |
| 8 | 6 – Baubare Gebäude, 4 – Sammelstellen | Spielerbauten und Sammeln |
| 9 | 8 – Requisiten, 9 – Gegenstände | Details und Werkzeuge in der Hand |
| 10 | 12 – Tiere, 13 – Effekte, 14 – Icons | Lebendigkeit und Oberfläche |

---

## 3. Was du hochladen musst

### 3.1 Grundpaket G – bei **jedem** Auftrag

| Nr. | Datei | Wozu |
|---|---|---|
| G1 | Abschnitt 5 dieses Dokuments (Master-Prompt) | Stil, Technik, Regeln |
| G2 | `documentation/architecture/produktionsstandards.md` | Massstab, Pivot, Budgets, Kollision, Dateinamen |
| G3 | `documentation/architecture/farbpalette.md` **und** `assets/textures/palette_main.png` | Farbleitfaden: alle Farben müssen in diese Familie passen |
| G4 | **Moodboard** `documentation/grafik/referenzen/moodboard/` (4–8 Bilder) | Zeigt der KI die Stimmung. Siehe 3.3 |
| G5 | Der **Auftrags-Prompt** aus Abschnitt 6 | Objektliste mit Massen |

### 3.2 Zusatzpakete – je nach Objekt (steht beim Auftrag)

| Kürzel | Was | Wie es aussehen muss |
|---|---|---|
| **P** Platzhalter | Die bestehende Szene, z. B. `scenes/buildings/kits/kit_holz/kit_holz_wall_2m.tscn` | Unverändert hochladen. Daraus liest Copilot Name, Grösse, Pivot, Kollision, Farbfelder |
| **R** Referenzfotos | 2–5 Fotos des echten Gegenstands | Eigene Fotos (am besten), oder CC0 mit Quelle. Ein Foto **mit Massstab** (Meter, Person, A4-Blatt). Bei Kleidung: flach hingelegt von vorne und hinten |
| **K** Konzeptblatt | Ansichten von vorne, Seite, hinten, 3/4 auf **einem** Bild | Mit Bild-KI erzeugt (Vorlage in Abschnitt 7) oder von Hand gezeichnet und fotografiert. Neutraler grauer Hintergrund, gleichmässiges Licht, **keine Schatten**, Objekt vollständig sichtbar, keine Perspektivverzerrung |
| **S** Skelett | `assets/models/source/rig_human.blend` bzw. `rig_human.glb` (entsteht in Auftrag 10) | Ab dem zweiten Figuren-Auftrag immer mitgeben |
| **L** Lageplan | Skizze mit Grundriss und Massen (Foto von Hand gezeichnet genügt) + Position aus `documentation/architecture/welt-und-zonen.md` | Bei Gebäuden und Orten |
| **A** Bewegungsreferenz | Kurzes Handyvideo (5–10 s) oder 3–4 Einzelbilder einer Bewegung | Bei Animationen, die nicht selbsterklärend sind (Knoten knüpfen, Paddeln, Zopf flechten) |

### 3.3 Moodboard: so stellst du es zusammen

Lege 4–8 Bilder in `documentation/grafik/referenzen/moodboard/`:

| Bild | Inhalt |
|---|---|
| `01_licht_spaetsommer.jpg` | Eigenes Foto: Voralpen-Tal am späten Nachmittag, warmes Seitenlicht, leichter Dunst |
| `02_holzhaus.jpg` | Eigenes Foto: altes Emmentaler/Toggenburger Holzhaus mit grossem Dach, Schindeln, Geranien |
| `03_wald.jpg` | Eigenes Foto: Mischwald mit Tannen, Farn, Moos, Lichtstrahlen |
| `04_lager.jpg` | Eigenes Foto: Pfadilager mit Blachenzelten, Lagertor aus Rundholz, Feuerstelle (ohne erkennbare Personen und Logos) |
| `05_stil_konzept.png` | Mit Bild-KI erzeugt: eine Szene im gewünschten Stil (Vorlage in Abschnitt 7.1). Nach Abnahme ist das die **Stilreferenz** für alles |
| `06_farben.png` | `palette_main.png` |

> **Nicht hochladen:** Screenshots aus kommerziellen Spielen, Fotos mit erkennbaren Personen (Datenschutz,
> Zielgruppe Kinder), Bilder mit Logos, Bilder ohne geklärte Lizenz.

---

## 4. Welches Objekt entsteht wie (Werkzeugkette)

| Objektart | Weg | Was Copilot macht | Was du machst |
|---|---|---|---|
| Kantige, technische Objekte: Bausatz-Teile, Zäune, Möbel, Brücken, Zelte, Werkzeuge, Steine | **Prozedural in Blender per Python** | Schreibt `tools/blender/<bereich>/make_<name>.py`: baut das Modell aus Parametern, legt UVs in den Texturatlas, exportiert `.glb` mit LOD und Kollision | Blender installieren (Auftrag 0), Skript laufen lassen oder Copilot laufen lassen, Ergebnis ansehen |
| Bäume, Büsche, Gras, Blumen | **Prozedural** (Äste/Blätter-Karten) + Wind-Shader | Skript für Stamm und Blattkarten, Shader für Wind | Referenzfotos der Blätter liefern |
| Texturen (Holz, Stein, Stoff, Rinde) | **Prozedural** in Blender (Shader-Knoten → Backen) oder Bild-KI für kachelbare Texturen | Back-Skript, Trim-Sheet-Aufteilung | Bei Bild-KI: Textur erzeugen (Vorlage 7.3), ins Repository legen |
| Menschen, Gesichter, Tiere | **Konzeptblatt → Bild-zu-3D oder Handmodell → Aufräumen per Skript → Rig → Animation** | Skripte zum Verkleinern (Dreiecke), Ausrichten, Skelett anbinden, Animationen aufbereiten; Godot-Import mit Retargeting | Konzeptblatt erzeugen, optional Bild-zu-3D-Werkzeug bedienen (nach Rückfrage/Lizenzprüfung) |
| Animationen | Blender-Skript (Keyframes) für einfache Bewegungen; für natürliche Bewegungen eine **Animationsbibliothek mit klarer Lizenz** oder eigene Aufnahme | Benennung, Schleifen, Retargeting auf das gemeinsame Skelett, `AnimationTree` | Bewegungsreferenz (A) liefern, Quelle prüfen |
| Licht, Himmel, Nebel, Wasser, Wind, Effekte | **Direkt in Godot** (Shader, `WorldEnvironment`, `GPUParticles3D`) | Alles | Nur ansehen und Rückmeldung geben |
| Icons, Abzeichen, Karten, Wimpel | **Bild-KI** mit fester Vorlage (Abschnitt 7.2) | Import-Einstellungen, Zuordnung zu den Daten in `data/items/` | Bilder erzeugen, auswählen |

---

## 5. Master-Prompt (immer zuerst einfügen)

Kopiere diesen Block unverändert an den Anfang jedes Auftrags.

```text
# Rolle
Du bist Technical Artist und Godot-4-Entwickler im Projekt «Scoutgame – Abenteuer im Tannental»
(kooperatives Open-World-Spiel mit Pfadi-Thema, ab 12 Jahren, Godot 4.x, GDScript).
Projektregeln stehen in CLAUDE.md / claude.md im Repository-Stamm: Doku und Kommentare auf Deutsch mit
Schweizer Rechtschreibung (ss statt ß), Bezeichner und Dateinamen englisch, statische Typen, nur Godot-4-Syntax.

# Ziel-Look (Kunststil «detailliert-stilisiert», Entscheidung E-014)
- Stilisierte Formen mit leicht übertriebenen Proportionen, weiche, gut lesbare Silhouetten,
  sichtbare Handwerksspuren (Fasen an Kanten, leicht schiefe Bretter, Astlöcher).
- Gemalt wirkende Texturen: grosse Farbflächen mit weichen Verläufen, wenig Rauschen, keine Fotostruktur.
  Feine Details gehören in Textur und Normal-Map, nicht in die Geometrie.
- Stimmung: Schweizer Voralpen im Spätsommer, warmes Licht, leichter Dunst, etwas verwildert und vergessen,
  das durch die Spieler wieder lebendig wird. Gemütlich, nie düster, nie gewalttätig.
- Farben: Alle Farbtöne stammen aus der Farbfamilie von assets/textures/palette_main.png
  (Tabelle documentation/architecture/farbpalette.md). Variationen in Helligkeit/Sättigung sind erlaubt,
  neue Farbfamilien nicht.
- Beleuchtung kommt aus der Engine: keine eingebackenen Schatten in Albedo-Texturen
  (leichte Umgebungsverdeckung nur im ORM-Kanal).
- Kopiere keinen Stil, keine Figur und kein Objekt aus bestehenden Spielen, Filmen oder Marken.
  Keine Logos oder Zeichen von PBS, WOSM, WAGGGS, SBB, Victorinox oder anderen Marken. Keine echten Personen.

# Technische Regeln (documentation/architecture/produktionsstandards.md ist verbindlich)
- 1 Einheit = 1 Meter. Y nach oben. Vorderseite zeigt in Godot nach −Z (in Blender −Y, glTF-Export rechnet um).
- Pivot unten in der Mitte der Grundfläche; Türen und Tore an der Angel; Handgegenstände am Griffpunkt.
- Export als glTF 2.0 binär (.glb), ein Objekt pro Datei (ausser Bausatz-Sammeldateien).
  Quellen: assets/models/source/<name>.blend → Export: assets/models/<bereich>/<name>.glb.
  Erzeugungsskripte: tools/blender/<bereich>/make_<name>.py, alle veränderbaren Masse als
  benannte Konstanten oben im Skript, mit deutschem Kommentar.
- Dreiecks-Budgets (LOD 0 / LOD 1 / LOD 2):
  Spielerfigur 15'000/7'000/2'500 · NPC 10'000/5'000/1'500 · Tier gross 8'000/3'000/800 ·
  Tier klein 3'000/1'000/– · Baum 8'000/3'000/Impostor oder 300 · Busch, Stein, Pflanze 1'500/400/– ·
  Bausatz-Teil 200–2'000 · Gebäude gesamt max. 30'000/8'000/1'500 · kleines Requisit 1'000 (ab 40 m ausblenden) ·
  Fahrzeug, Boot 10'000/3'000/600.
  LOD-Distanzen: LOD 0 bis 30 m, LOD 1 bis 100 m. Mesh-LOD beim Godot-Import aktivieren.
- Texturen: Albedo, Normal (OpenGL-Format, Y+), ORM (R=Occlusion, G=Roughness, B=Metallic) als PNG.
  Pro Bausatz EIN gemeinsamer Texturatlas/Trim-Sheet 2048×2048. Einzelobjekte max. 1024 px,
  wichtige Objekte (Pfadiheim, Figuren) max. 2048 px. Texel-Dichte ca. 512 px pro Meter.
- Pro Bausatz EIN Material. Sondermaterialien (Wasser, Glas, Feuer, Laub/Gras mit Wind) nur zentral
  in assets/materials/.
- Kollision: einfache Formen. In Blender eigene Meshes mit Endung -colonly (Box) bzw. -convcolonly (konvex).
  Kein -col auf dem sichtbaren Modell. Kleine Requisiten ohne Kollision.
  Kollisionsebenen: 1 Welt, 2 Spieler, 3 NPCs, 4 Interaktion, 5 Bauzonen, 6 Wasser.
- Interaktive Objekte: Kindknoten InteractionArea (Area3D, Ebene 4, Skript interactable.gd) und Marker3D
  InteractionPoint (bzw. InteractionPoint1, 2 …), dessen −Z zum Objekt zeigt.
- Figuren: Alle Menschen teilen EIN Skelett (max. 60 Knochen) mit den Knochennamen von Godots
  SkeletonProfileHumanoid (Hips, Spine, Chest, UpperChest, Neck, Head, LeftUpperArm …), damit
  Animationen per BoneMap/Retargeting für alle gelten. Gesteuert über AnimationTree.
- Animationen: 30 FPS, an Ort (keine Root-Motion), Schleifen nahtlos und mit Endung _loop benannt
  (Godot setzt beim Import die Schleife), Namen snake_case englisch.
- Dateinamen: Kleinbuchstaben, Unterstrich, englisch (tree_birch.glb, npc_baker.tscn).

# Ersetzen statt neu bauen
- Gibt es schon eine Platzhalter-Szene (.tscn) mit diesem Namen, bleibt die Szene bestehen:
  gleicher Dateiname, gleicher Wurzelknoten, gleicher Pivot, gleiche Grundmasse, gleiche Node-Pfade für
  InteractionArea, InteractionPoint und Kollision. Nur die sichtbaren MeshInstance3D-Knoten werden durch das
  neue Modell ersetzt. Spiellogik, Skripte und Daten in data/ nicht ändern, ausser der Auftrag verlangt es.
- Spielwerte (Grössen für Spielregeln, Zeiten, Preise) gehören nach data/, nie in Code.

# Ablauf und Lieferung
1. Analysiere zuerst die genannten Dateien und nenne kurz die betroffenen Dateien und deinen Plan.
2. Liefere pro Objekt: Erzeugungsskript, .glb, Texturen, angepasste .tscn, Eintrag im Schaukasten
   tests/art/model_showcase.tscn.
3. Führe die Tests aus (GUT, u. a. tests/unit/test_art_standards.gd) und behebe Fehler.
4. Aktualisiere die Dokumentation im selben Schritt (produktionsstandards.md bei neuen Regeln,
   THIRD_PARTY_LICENSES.md bei fremden Dateien) und schreibe im Pull Request eine kurze Erklärung:
   was ist neu, welche Werte kann man im Skript ändern, wie sieht man das Ergebnis an.
5. Mache kleine Commits pro Objekt.
```

---

## 6. Die Aufträge 0–14 mit allen Objekten

Legende Spalten: **Name** = Dateiname ohne Endung · **Mass** = ungefähre Grösse B × T × H in Metern ·
**Dr.** = Dreiecks-Budget LOD 0 · **Hochladen** = Zusatzpakete aus 3.2 (Grundpaket G immer).
Ein ✱ bedeutet: Platzhalter existiert schon und wird ersetzt.

### Auftrag 0 – Werkzeuge, Ordner, Schaukasten

**Hochladen:** G, dazu `data/art/polygon_budgets.tres`, `tests/unit/test_art_standards.gd`,
`scripts/world/palette_mesh.gd`, `tests/art/kit_showcase.tscn`, `project.godot`.

```text
Auftrag 0: Bereite das Projekt auf detaillierte Modelle vor.
1. Lege die Ordner an: assets/models/{characters,animals,nature,buildings,kits,props,items,vehicles,landmarks},
   assets/models/source/, assets/textures/{kits,nature,characters,props,ui}, tools/blender/.
2. Schreibe tools/blender/common/export_glb.py: gemeinsame Funktionen für alle Erzeugungsskripte
   (Einheiten metrisch, Massstab 1.0, Pivot setzen, Achsen für Godot, Kollisionsobjekte benennen,
   Texturen backen, glTF-Export). Kommandozeile: blender -b -P tools/blender/<bereich>/make_<name>.py
3. Schreibe .github/workflows/copilot-setup-steps.yml, das Blender (aktuelle LTS) und Godot 4 (Version
   aus project.godot) headless installiert, damit der Coding-Agent Skripte und Tests ausführen kann.
4. Hebe die Budgets in data/art/polygon_budgets.tres auf die Werte aus dem Master-Prompt (E-014) an,
   Ordner für Ordner. Erweitere test_art_standards.gd: Texturgrösse prüfen (max. 2048, Standard 1024).
5. Baue tests/art/model_showcase.tscn: Drehteller, Referenzfigur 1,70 m, Massstabsgitter 1 m,
   umschaltbares Licht (Mittag, Abend, Nacht mit Laterne), lädt alle .glb aus assets/models/ automatisch.
6. Lege documentation/grafik/modelle-erstellen.md an: Anleitung für Menschen, wie man ein Erzeugungsskript
   ändert, exportiert und im Schaukasten ansieht. Trage Blender ins Entscheidungslog ein.
```

### Auftrag 1 – Stil-Test (Meilenstein M4)

Ein kleiner Ausschnitt (ca. 20 × 20 m beim Pfadiheim) in **Zielqualität**. Danach entscheidest du, ob der
Look stimmt. Erst dann folgen die anderen Aufträge.

**Hochladen:** G, P (alle unten genannten ✱-Szenen), R (Holzhaus, Tanne, Birke), K (Spielerfigur, siehe 7.1),
`scenes/world/tannental.tscn`, `documentation/architecture/welt-und-zonen.md`.

| Name | Was | Mass | Dr. |
|---|---|---|---|
| `tree_pine` ✱ | Weisstanne/Fichte, Stamm mit Rinde, Nadel-Blattkarten | 4 × 4 × 14 | 8'000 |
| `tree_birch` ✱ | Birke, weisse Rinde mit dunklen Querstreifen | 4 × 4 × 10 | 8'000 |
| `grass_tuft` ✱ | Grasbüschel, Blattkarten, Wind | 0,6 × 0,6 × 0,5 | 300 |
| `fern` ✱ | Farn, 6–9 Wedel | 1 × 1 × 0,8 | 800 |
| `rock_small` ✱ | Feldstein, gerundet, Moos oben | 0,8 × 0,6 × 0,4 | 600 |
| `kit_holz_wall_2m` ✱, `kit_holz_wall_window_2m` ✱, `kit_holz_roof_2m` ✱ | Drei Bausatz-Teile + **Trim-Sheet** `kit_holz_atlas` | wie Platzhalter | je ≤ 1'000 |
| `feuerstelle` ✱ | Steinring, verkohlte Scheite, Glut | 1,6 × 1,6 × 0,4 | 2'500 |
| `sitzbank` ✱ | Rustikale Holzbank aus halben Rundhölzern | 1,8 × 0,5 × 0,45 | 1'200 |
| `char_base_teen` | Basisfigur 1,70 m im Pfadihemd, A-Pose, mit `idle_loop` und `walk_loop` | 1,70 m | 15'000 |
| Gelände | Bodenmaterial Gras/Erde/Weg/Fels gemischt über Vertex-Farben | – | – |

```text
Auftrag 1: Stil-Test. Baue die Objekte aus der Tabelle in Zielqualität und eine Szene
tests/art/style_test.tscn (20 × 20 m beim Pfadiheim, Spätsommer-Nachmittag, leichter Dunst,
Wind in Gras und Bäumen). Ersetze die ✱-Platzhalter wie im Master-Prompt beschrieben.
Lege Laub-Wind als zentralen Shader in assets/materials/foliage_wind.gdshader an.
Erzeuge 4 Screenshots (Mittag, Abend, Gegenlicht, Nahaufnahme Figur) nach documentation/grafik/stiltest/
und miss die FPS auf Grafikprofil «Hoch». Schreibe auf, welche Werte den Look am stärksten beeinflussen.
```

### Auftrag 2 – Licht, Himmel, Atmosphäre, Shader

Bringt am meisten Wirkung. Alles ist Code, keine Modelle.

**Hochladen:** G, Moodboard-Bilder Licht, `data/graphics/*.tres`, `scripts/settings/graphics.gd`,
`assets/materials/terrain.tres`, `assets/materials/water.tres`, `documentation/architecture/grafikprofile.md`.

| Name | Was |
|---|---|
| `sky_day_night` | Himmel mit Tag/Nacht (Spieltag = 48 Echtminuten, 32 Tag / 16 Nacht), Sonnen- und Mondbahn, Sterne, Sonnenfarbe über den Tag als Kurve in `data/` |
| `weather_presets` | Sonne, bewölkt, Regen, Gewitter, Nebel: je Lichtfarbe, Nebeldichte, Wolken, Farbkorrektur – als Daten in `data/weather/` |
| `color_grading` | Farbkorrektur-Tabellen (LUT) für Morgen, Mittag, Abend, Nacht, Regen, Nebel |
| `terrain_material` | Boden: Gras, Waldboden, trockenes Gras, Erde/Weg, Fels (an steilen Stellen dreiplanar), Sand am Wasser, Schnee; Mischung über die vorhandenen Vertex-Farben |
| `foliage_wind` | Wind für Laub und Nadeln (Stamm ruhig, Äste und Blätter stärker), Windstärke vom Wetter |
| `grass_wind` | Gras mit Wind und Niederdrücken, wo Figuren gehen |
| `water_lake` | See: Tiefenfarbe, Uferschaum, sanfte Wellen, Spiegelung (Profil-abhängig) |
| `water_stream` | Bach: Fliessrichtung, Strudel an Steinen, Schaum |
| `highlight_outline` | Umriss für das anvisierte Interaktionsobjekt (barrierefrei: Form + Farbe) |
| `build_preview` | Bauvorschau grün/rot, halbtransparent mit Raster |
| `weathering` | Verwitterung (Moos, Schmutz, Feuchtigkeit) als Parameter im Bausatz-Material: «verwildert» ↔ «renoviert» ohne zweites Modell |
| `distant_mountains` | Fernkulisse Grauhorn, Falkenstock, Schneegipfel als vereinfachte Meshes mit Luftperspektive |

```text
Auftrag 2: Baue Licht, Himmel, Wetter und die Shader aus der Tabelle. Alle Werte (Farben, Zeiten, Dichten)
als Ressourcen in data/, nicht im Code. Jedes Grafikprofil (Niedrig bis Ultra) muss stimmig aussehen,
teure Effekte (volumetrischer Nebel, SDFGI, SSR) schaltet nur das Profil ein. Baue eine Testszene
tests/art/atmosphere_test.tscn mit Zeitraffer-Regler und Wetter-Auswahl.
```

### Auftrag 3 – Vegetation

Je Pflanze **3 Varianten** (Grösse, Form) und Laub in der Textur so angelegt, dass später Frühling/Herbst/Winter
nur eine Farbänderung im Material sind.

**Hochladen:** G, P (✱-Szenen), R (Fotos von Blättern/Rinde jeder Art, am besten eigene aus dem Wald),
`data/world/tannental.tres` (Streu-Schichten).

| Name | Was | Mass (H) | Dr. |
|---|---|---|---|
| `tree_pine` ✱, `tree_pine_tall` ✱ | Tanne/Fichte, normal und hoch | 14 / 22 m | 8'000 |
| `tree_birch` ✱ | Birke | 10 m | 8'000 |
| `tree_leaf` ✱ | Buche (Laubbaum im Fuchsenwald) | 16 m | 8'000 |
| `tree_beech_old` | Alte Buche mit **Kerbe** im Stamm (Quest-Landmarke Kapitel 3), breite Krone, Wurzeln | 20 m | 8'000 |
| `tree_maple` | Bergahorn (Alp Sonnenegg, Einzelbaum) | 15 m | 8'000 |
| `tree_larch` | Lärche (höhere Lagen) | 18 m | 8'000 |
| `tree_dead` | Abgestorbene Tanne (stehendes Totholz) | 12 m | 3'000 |
| `log_fallen` | Umgestürzter Baum mit Wurzelteller | 10 m lang | 3'000 |
| `tree_stump` | Baumstrunk, 3 Varianten | 0,5 m | 800 |
| `bush_hazel` ✱ | Haselstrauch | 3 m | 1'500 |
| `bush_round` ✱ | Runder Busch | 1,2 m | 1'500 |
| `bush_blackberry` | Brombeergestrüpp: **2 Zustände** (dicht / zurückgeschnitten), blockiert die Heimtür in Quest 1.4 | 1,5 m | 1'500 |
| `fern` ✱ | Farn | 0,8 m | 800 |
| `grass_tuft` ✱, `grass_tuft_dry` ✱ | Gras grün, trocken | 0,5 m | 300 |
| `flowers_meadow` ✱ | Wiesenblumen (Margerite, Glockenblume, Hahnenfuss) | 0,4 m | 600 |
| `flowers_alpine` | Alpenblumen (Enzian, Alpenrose) | 0,3 m | 600 |
| `reeds` | Schilf am Seeufer | 1,6 m | 800 |
| `water_lily` | Seerosen-Blätter mit Blüte | flach | 300 |
| `moss_patch` | Moospolster auf Boden/Steinen | flach | 200 |
| `mushroom_cluster` | Pilze als Deko (Fliegenpilz nur Deko, nicht sammelbar) | 0,15 m | 400 |
| `sapling` | Setzling mit Schutzpfahl (Quest Renaturieren) | 1 m | 500 |
| `neophyte_balsam` | Drüsiges Springkraut, entfernbar (Quest Renaturieren) | 1,5 m | 800 |
| `rock_small` ✱ | Feldstein | 0,4 m | 600 |
| `rock_large` | Findling | 2,5 m | 1'500 |
| `rock_cliff_kit` | Felswand-Teile (gerade, Ecke, Überhang-Optik) für Schlucht und Felsbänder, kachelbar | 4 × 4 m | je 1'500 |
| `stream_stones` | Bachsteine und Trittsteine | 0,3–0,8 m | 600 |

```text
Auftrag 3: Baue die Vegetation aus der Tabelle prozedural in Blender (Stamm + Blattkarten),
je 3 Varianten, mit LOD 1 und für Bäume einem Impostor/Billboard als LOD 2.
Nutze den zentralen Wind-Shader aus Auftrag 2. Bäume: Kollision nur am Stamm (Zylinder).
Büsche, Gras, Farn, Feldsteine: keine Kollision. Trage die neuen Arten in die Streu-Schichten
von data/world/tannental.tres ein (Fuchsenwald: Tanne, Buche, Farn, Moos; Wiese: Gras, Blumen;
Seeufer: Schilf; über 35 m: trockenes Gras, Lärche, Alpenblumen).
```

### Auftrag 4 – Sammelstellen

Jede Sammelstelle hat **zwei Zustände**: «voll» und «abgesammelt» (5 Minuten später wieder voll), dazu einen
dezenten Glanz-Effekt, damit man sie findet.

**Hochladen:** G, P (`scenes/world/common/gather_*.tscn`), `scripts/world/gather_point.gd`, `data/gathering/*.tres`, R.

| Name | Was | Zustand «abgesammelt» | Dr. |
|---|---|---|---|
| `gather_totholz` ✱ | Haufen Äste und Totholz | wenige Zweige | 1'000 |
| `gather_steinhaufen` ✱ | Steine im Bachbett / Geröll | flacher Rest | 1'000 |
| `gather_beerenstrauch` ✱ | Strauch mit roten Beeren | Strauch ohne Beeren | 1'500 |
| `gather_brennnesseln` ✱ | Brennnessel-Gruppe (Fasern) | abgeschnittene Stängel | 1'000 |
| `gather_mushrooms` | Speisepilze nach Regen (Eierschwamm, Steinpilz) | leer, Moos | 600 |
| `gather_herbs` | Kräuter (Thymian, Minze, Schafgarbe) | kurz geschnitten | 600 |

```text
Auftrag 4: Ersetze die Sammelstellen. Beide Zustände als Kindknoten «Full» und «Depleted» in derselben
Szene; gather_point.gd schaltet sie um (nur wenn nötig minimal anpassen, nichts an der Spiellogik ändern).
Dazu ein kleiner Partikel-Effekt beim Sammeln (Blätter, Holzsplitter, Steinstaub je nach Art).
```

### Auftrag 5 – Bausätze (Kits)

Alle Häuser und Spielerbauten bestehen aus diesen Teilen. Ein **Trim-Sheet pro Bausatz** (2048 × 2048).
Verwittert/renoviert über den Shader-Parameter aus Auftrag 2, nicht über zweite Modelle.

**Hochladen:** G, P (alle Szenen in `scenes/buildings/kits/`), `scenes/buildings/kit_demo_hut.tscn`, R (Holzhaus,
Bruchsteinmauer, Pionierbau mit Rundholz und Seilbund), Abschnitt 3 der Produktionsstandards (Zusammensetzen).

| Bausatz | Teile (alle ✱, Namen behalten) | Atlas |
|---|---|---|
| `kit_holz` | `wall_1m`, `wall_2m`, `wall_4m`, `wall_door_2m`, `wall_window_2m`, `corner`, `floor_2x2`, `beam_2m`, `gable_4m`, `roof_2m`, `roof_ridge_2m`, `roof_shingle_2m` | `kit_holz_atlas`: Bretter hell/mittel/dunkel/verwittert, Balken, Schindeln, Fensterrahmen, Beschläge, Schnitzereien |
| `kit_pionier` | `log_2m`, `log_4m`, `lashing`, `stake`, `tarp_3x3` | `kit_pionier_atlas`: Rinde, Schnittfläche, Seil, Blache |
| `kit_zaun` | `post`, `fence_2m`, `gate_2m` | nutzt `kit_holz_atlas` |
| `kit_stein` | `wall_2m`, `plinth_2m`, `chimney`, `stairs`, `platform_4m`, `fountain` | `kit_stein_atlas`: Bruchstein, behauener Stein, Mörtel, Moos |

**Neue Teile** (nur diese, weil sie für Baupläne fehlen):

| Name | Was | Mass |
|---|---|---|
| `kit_holz_door` | Türblatt separat, Pivot an der Angel (zum Öffnen) | 1,0 × 2,1 |
| `kit_holz_shutter` | Fensterladen, Pivot an der Angel | 0,5 × 1,0 |
| `kit_holz_railing_2m` | Geländer | 2 × 1 |
| `kit_holz_ladder_3m` | Leiter (Baumhaus, Hochsitz) | 0,5 × 3 |
| `kit_holz_post_4m` | Hoher Pfosten (Aussichtsturm, Baumhaus) | 0,3 × 4 |
| `kit_holz_flowerbox` | Blumenkiste mit Geranien | 1 × 0,3 |
| `kit_pionier_tripod` | Dreibein aus Rundholz (Lagerküche, Lagertor) | 2,5 m hoch |
| `kit_pionier_rope_span` | Spannseil zwischen zwei Punkten, Länge per Parameter | – |

```text
Auftrag 5: Ersetze alle Bausatz-Teile durch detaillierte Modelle mit je einem Trim-Sheet pro Bausatz.
Masse, Raster (2 m), Pivots und Node-Struktur exakt wie in den Platzhaltern, damit kit_demo_hut.tscn und
alle Gebäude in scenes/world/tannental/zone_*.tscn ohne Änderung besser aussehen. Kanten mit Fasen,
Bretter leicht unregelmässig. Baue zusätzlich die neuen Teile aus der zweiten Tabelle.
Prüfe die Beispielhütte und eine Zone im Schaukasten.
```

### Auftrag 6 – Baubare Gebäude und Lagerbauten (Baupläne)

Jeder Bau hat **Bauetappen** als Kindknoten (`Stage1_Foundation`, `Stage2_Walls`, `Stage3_Roof`, bei Bedarf mehr)
und einen **Baustellen-Look** (Gerüst, Materialstapel), solange er unfertig ist. Möglichst aus Bausatz-Teilen.

**Hochladen:** G, P (`scenes/buildings/*.tscn`, `scenes/interactables/workbench.tscn`), `data/buildings/*.tres`,
`scripts/building/build_placer.gd`, R, L.

| Name | Was | Mass | Dr. gesamt |
|---|---|---|---|
| `sitzbank` ✱ | Sitzbank (1 Etappe) | 1,8 × 0,5 | 1'200 |
| `feuerstelle` ✱ | Feuerstelle mit Sitzsteinen, 6 InteractionPoints | 4 × 4 | 3'000 |
| `workbench` ✱ | Werkbank mit Schraubstock, Werkzeugwand, 2 InteractionPoints | 2 × 0,8 × 0,9 | 3'000 |
| `sewing_table` | Nähtisch (Station für Stoff, Wimpel, Kleidung) | 1,4 × 0,7 | 2'000 |
| `tent_2p` | Zweipersonen-Zelt aus Blachen; **2 Zustände**: gut abgespannt / schlecht abgespannt (flattert) | 2,2 × 1,6 × 1,2 | 3'000 |
| `tent_group` | Gemeinschaftszelt im Stil der Schweizer Lager-Rundzelte (Mittelmast, Blachen) | Ø 8 × 6 | 12'000 |
| `shelter` | Unterstand: Pultdach auf 4 Pfosten | 3 × 2 × 2,5 | 4'000 |
| `forest_hut` | Waldhütte mit Tür, 2 Fenstern, Kamin, Schlafplatz innen | 4 × 4 | 15'000 |
| `treehouse` | Baumhaus auf Plattform, Leiter, Geländer (passt an `tree_beech_old`/`tree_leaf`) | 4 × 4 auf 4 m | 20'000 |
| `lookout_tower` | Aussichtsturm aus Holz, 3 Ebenen, Treppen | 4 × 4 × 10 | 20'000 |
| `camp_gate` | Lagertor aus Rundholz mit Seilbünden und Querbalken für Abteilungsnamen | 5 × 1,5 × 5 | 6'000 |
| `camp_kitchen` | Lagerküche: Dreibein mit Kessel, Arbeitstisch, Abwaschstelle, Holzbeige | 4 × 3 | 8'000 |
| `flagpole` | Fahnenmast (Abteilungsfahne als Stofftextur mit Wind, Farben frei wählbar) | 8 m hoch | 1'500 |
| `pennant_line` | Wimpelleine zwischen zwei Punkten, Farben frei | Länge Parameter | 500 |
| `chest_personal` | Persönliche Truhe (Deckel animiert öffnen) | 1 × 0,5 × 0,6 | 1'000 |
| `storage_rack` | Abteilungs-Materiallager: Regal mit Kisten und Holzstapel | 3 × 1 × 2,2 | 4'000 |
| `picnic_table` | Picknicktisch mit Bänken | 2 × 1,8 | 1'500 |
| `woodpile` | Holzbeige (Füllstand in 3 Stufen) | 2 × 0,8 × 1,2 | 1'500 |
| `suspension_bridge` | **Hängebrücke über die Schlucht** (Gemeinschaftsprojekt): Brückenköpfe, Tragseile, Laufbretter, Geländer – Zustände *zerstört*, *Etappen 1–4*, *fertig mit Festschmuck* | Länge 40 m (Parameter) | 30'000 |

```text
Auftrag 6: Baue die Baupläne aus der Tabelle. Wo möglich aus Bausatz-Teilen zusammensetzen, Sonderteile
modellieren. Jede Etappe ein eigener Kindknoten, damit build_placer.gd sie nacheinander einblendet
(bestehende Logik nicht ändern, nur Struktur gemäss data/buildings/*.tres). Fahnen und Wimpel nutzen einen
Stoff-Shader mit zwei Farbparametern (Abteilungsfarben) und Wind. Interaktionspunkte gemäss Standard.
```

### Auftrag 7 – Orte und Landmarken

**Hochladen:** G, P (`scenes/world/tannental/zone_*.tscn`), L (Lageplan je Ort aus `welt-und-zonen.md` und
`02-welt-und-geschichte.md`), R (Emmentaler Haus, Dorfbrunnen, Alpstall, Bootssteg, Hochsitz, Wegweiser).

**Pfadiheim «Falkennest»** – wichtigstes Gebäude, Texturen bis 2048 px.

| Name | Was |
|---|---|
| `scout_hut_falkennest` | Altes zweistöckiges Holzhaus am Waldrand, grosses Satteldach mit Schindeln, Laube, Kamin, Fahnenmast, Holzschild «Falkennest» (eigene Schrift, kein Logo). **Zwei Zustände** über Verwitterungs-Parameter und Zusatzteile: *verwildert* (Story-Instanz: Moos, kaputte Fensterläden, Brombeeren vor der Tür, verklemmte Tür) und *renoviert* (öffentliche Welt: Blumenkisten, Wimpel, Licht in den Fenstern) |
| `scout_hut_interior` | Innenraum: Gemeinschaftsraum mit Tisch und Bänken, Kachelofen, Regal mit Lagerbüchern, Wand mit Fotos und Wimpeln (Platz für Abteilungs-Deko), Estrich-Treppe |

**Dorf Lindwil** – Stil: Voralpen-Holzhäuser mit grossen Dächern, Lauben, Geranien, Bruchstein-Sockel.

| Name | Was |
|---|---|
| `lw_bakery` | Bäckerei Gisler mit Schaufenster, Backstube hinten, Holzofen, Brezel-Schild (eigenes Design) |
| `lw_shop` | Dorfladen mit Gemüsekisten vor dem Eingang |
| `lw_town_hall` | Gemeindehaus mit Uhr (eigenes Zifferblatt, keine Bahnhofsuhr-Kopie) und Anschlagbrett |
| `lw_inn` | Dorfbeiz «Zur Linde» mit Gartenwirtschaft, Lichterkette |
| `lw_care_home` | Altersheim (Eule wohnt hier), Garten mit Bänken |
| `lw_house_aunt` | Haus der Grosstante (Start), mit begehbarem **Estrich** (Kiste mit Lagerbuch) |
| `lw_house_imhof` | Haus von Frau Imhof, viele Blumen |
| `lw_house_a`, `lw_house_b`, `lw_house_c` | Drei Wohnhaus-Varianten aus Bausatz-Teilen |
| `lw_fountain` | Dorfbrunnen (✱ `kit_stein_fountain`) mit fliessendem Wasser |
| `lw_market_stall` | Marktstand (Mittwoch/Samstag), Stoffdach in Farbvarianten |
| `lw_hotel_gubler` | Kleines Hotel von Herrn Gubler |

**Bahnhof und Bahn**

| Name | Was |
|---|---|
| `station_building` | Kleines Stationsgebäude aus Holz, Wartehalle, Perron, Bank, Fahrplan-Tafel (erfunden) |
| `rail_track_kit` | Gleis gerade/Kurve, Schwellen, Prellbock |
| `train_regional` | Fiktiver Regionalzug «Tannentalbahn» (2 Wagen, eigene Farben, keine echte Bahn) – Fahrzeug-Budget |

**Fuchsenwald und Wanderwege**

| Name | Was |
|---|---|
| `hunting_stand` | Alter Hochsitz mit Leiter (Position −203/−69) |
| `fox_den` | Fuchsbau am Hang mit Eingängen und Erdhaufen (−260/40) |
| `cairn` | Steinmann (Wegzeichen Kapitel 3), 3 Varianten |
| `trail_sign` | Gelber Wanderwegweiser mit Pfeilen (eigene Gestaltung, Texte aus Daten) |
| `trail_mark_paint` | Wegmarkierung als Farbe an Stein/Baum (weiss-rot-weiss, gelbe Raute) als Decal |
| `wayside_cross` | Wegkreuz am Startpunkt (0/6) |
| `bench_view` | Ruhebank am Aussichtspunkt |
| `viewpoint_adlerkanzel` | Aussichtsplattform mit Geländer und Panoramatafel |
| `footbridge_stream` | Kleiner Holzsteg über den Bach |

**Alp Sonnenegg**

| Name | Was |
|---|---|
| `alp_farmhouse` | Bauernhaus der Familie Zbinden mit tief gezogenem Dach |
| `alp_barn` | Stall mit Heuboden, Tor, Futterkrippen innen |
| `alp_dairy` | Käserei mit Kupferkessi, Käselaibe im Regal |
| `alp_farm_shop` | Hofladen (Selbstbedienung) |
| `alp_trough` | Holz-Brunnentrog |
| `alp_fence` | Weidezaun (nutzt `kit_zaun`) + Weidegatter |

**Spiegelsee** (in den Weltdaten derzeit «Birkensee»)

| Name | Was |
|---|---|
| `lake_jetty` | Bootssteg mit Leiter |
| `boat_rental` | Bootsverleih-Häuschen, Paddel an der Wand |
| `swim_area` | Badeplatz: Sprungbrett, Badefloss, Liegewiese-Bänke |
| `volleyball_court` | Beachvolleyball-Feld mit Netz |

**Schlucht**

| Name | Was |
|---|---|
| `gorge_walls` | Felswände aus `rock_cliff_kit`, Wasserfall-Ansatz, Nebel unten |
| `bridge_ruins` | Reste der alten Hängebrücke (gerissene Seile, hängende Bretter) – Ausgangszustand für `suspension_bridge` |

```text
Auftrag 7: Baue die Orte aus den Tabellen. Häuser so weit möglich aus den Bausätzen (Auftrag 5),
Sonderteile modellieren. Behalte die Lage der bestehenden Gebäude in den Zonen-Szenen
(Welt-Koordinaten, siehe welt-und-zonen.md). Ein Ort pro Commit. Max. 30'000 Dreiecke pro Gebäude,
Innenräume nur dort, wo die Tabelle es sagt. Schilder: Schrift als Textur, Texte nie fest im Modell,
wenn sie im Spiel vorkommen (dann Label3D oder Daten).
```

### Auftrag 8 – Requisiten und Interaktionsobjekte

**Hochladen:** G, P (`scenes/interactables/*.tscn`), `scripts/interaction/interactable.gd`, R.

| Name | Was | Dr. |
|---|---|---|
| `lantern` ✱ | Sturmlaterne, Glas, Flamme (leuchtet) | 1'000 |
| `info_sign` ✱ | Infotafel aus Holz mit Dach | 1'000 |
| `torch_wall` | Fackelhalter | 500 |
| `bulletin_board` | Anschlagbrett (Kalender der Abteilung) | 800 |
| `mailbox` | Briefkasten | 500 |
| `crate`, `barrel`, `bucket`, `sack` | Kiste, Fass, Eimer, Sack (Mehl/Wolle) | je 600 |
| `milk_can` | Milchkanne | 400 |
| `cowbell_rack` | Kuhglocken am Gestell (Deko Alp) | 800 |
| `hay_bale` | Heuballen/Heuhaufen | 600 |
| `wheelbarrow` | Schubkarre | 1'000 |
| `pitchfork`, `rake`, `broom` | Heugabel, Rechen, Besen (an Wand lehnend) | je 300 |
| `sawhorse` | Sägebock (Sägerei-Job) mit Holzstück | 800 |
| `sawmill` | Kleine Sägerei: Blockband, Bretterstapel | 8'000 |
| `oven_bakery` | Holzofen und Teigtisch (Bäckerei-Job) | 2'500 |
| `archery_target` | Zielscheibe auf Strohballen + Schiesslinie | 800 |
| `orienteering_post` | OL-Posten (orange-weisse Stofflaterne, Zange) | 400 |
| `football_goal` | Kleines Fussballtor | 800 |
| `climbing_wall` | Kletterwand mit Griffen (markierte Kletterstelle) | 3'000 |
| `climb_ledge_marker` | Markierung für Felsband-Kletterstellen (Farbe + Form) | 200 |
| `treasure_chest` | Schatzkiste (Schatzsuche), Deckel animiert | 1'000 |
| `trash_items` | Abfall für die Waldputzete: Dose, Flasche, Plastiksack, Papier (je 2 Varianten) | je 200 |
| `trash_bins` | Abfalltrennung: 3 Behälter (Farbe + Symbol) | 1'200 |
| `umbrella_stand` | Unterstand-Schirm (Markt, Gartenwirtschaft) | 600 |
| `armchair` | Sessel (Altersheim, Eule) | 1'000 |
| `photo_frames` | Bilderrahmen für Heimwand (Bild als austauschbare Textur) | 200 |
| `canoe` | Kanadier für 2 (Sitzpositionen als Marker) | 4'000 |
| `rowboat` | Ruderboot | 5'000 |
| `paddle` | Stechpaddel | 300 |
| `cable_car_cabin` | Kleine Bergbahn-Kabine (optional, Ausbau) | 6'000 |

```text
Auftrag 8: Baue die Requisiten. Interaktive Objekte bekommen InteractionArea und InteractionPoint(s)
gemäss Standard; Boote bekommen zusätzlich Marker3D «Seat1», «Seat2». Kleine Requisiten ohne Kollision
und mit Ausblenden ab 40 m. Bewegliche Teile (Deckel, Türen) mit Pivot am Gelenk und kurzer Animation
open/close im glb.
```

### Auftrag 9 – Gegenstände (Hand, Boden, Inventar)

Jeder Gegenstand braucht drei Darstellungen: **in der Hand** (Pivot am Griff, passt an den Knochen `RightHand`),
**am Boden** (liegend, Pivot unten) und ein **Inventar-Icon** (Auftrag 14). Budget je 1'000 Dreiecke.

**Hochladen:** G, `data/items/*.tres`, `scripts/data_types/item_data.gd`, S (sobald vorhanden), R.

| Gruppe | Gegenstände (✱ = schon in `data/items/`) |
|---|---|
| Materialien | `holz` ✱ (Scheit-Bündel), `bretter` ✱, `stein` ✱, `fasern` ✱, `seil` ✱ (Bund), `stoff` (Ballen), `naegel` (Schachtel), `farbe` (Farbtopf, Farbe per Parameter) |
| Lebensmittel | `beeren` ✱ (Schälchen), `mehl`, `milch` (Flasche), `gemuese` (Korb), `kraeuter` (Bund), `pilze` (Eierschwamm, Steinpilz), `kekse` (Säckchen, Dankeschön), `zopf` (Bäckerei-Job) |
| Fische (Auswahl, Ausbau auf 25) | `fish_trout`, `fish_perch`, `fish_pike`, `fish_whitefish`, `fish_char` – je mit Schwimm-Wackeln per Vertex-Shader |
| Werkzeuge | `wanderstock` ✱, `zeltpflock` ✱, `hebel_ast` (Ast-Hebel aus Quest 1.4), `gartenschere`, `hammer`, `saege`, `kompass` (Nadel beweglich), `karte` (aufklappbar), `lagerbuch` (altes Buch mit Fotos und Skizzen, aufklappbar), `taschenlampe` (Licht), `taschenmesser` (ohne Marken-Kreuz), `angelrute` (Schnur per Code), `bogen`, `pfeil`, `kamera` (alte Sucherkamera), `kochtopf`, `kochloeffel`, `trinkflasche`, `schlafsack` (gerollt) |
| Licht | `fackel` ✱ (mit Feuer-Effekt), `laterne_hand` |
| Musik | `gitarre`, `mundharmonika` |
| Pfadi | `halstuch` (Krawatte gefaltet, Farben per Parameter), `wimpel`, `postkarte`, `dankeskarte`, `abzeichen` (Aufnäher rund) |

```text
Auftrag 9: Baue die Gegenstände in drei Darstellungen (Hand, Boden, Icon-Pose für Auftrag 14).
Hand-Pivot exakt am Griffpunkt, Ausrichtung so, dass sie am Knochen RightHand ohne Korrektur sitzt;
lege dafür eine Testszene mit der Basisfigur an. Erweitere item_data.gd nur um Felder für die drei
Darstellungen (Modellpfade), falls noch nicht vorhanden, und trage sie in data/items/ ein.
```

### Auftrag 10 – Figuren: Basis, Gesichter, Kleidung, NPCs

**Hochladen:** G, P (`scenes/player/player_visual.tscn`, `scenes/npc/npc.tscn`, `data/npcs/*.tres`),
**K pro Figur** (Konzeptblatt in A-Pose, siehe 7.1), R (Kleidung flach fotografiert), S (ab dem zweiten Auftrag).

**Technik für alle Figuren**

| Regel | Wert |
|---|---|
| Skelett | Eines für alle Menschen, Knochennamen nach Godot `SkeletonProfileHumanoid`, max. 60 Knochen, Datei `rig_human` |
| Grundpose | A-Pose (Arme 45° nach unten), Füsse flach, Blick nach vorne |
| Körper | `char_base_teen` (1,70 m, zwei Körperformen über Blend-Shape *schmal/breit*), `char_base_adult` (1,75 m), `char_base_child` (1,25 m, gleiche Knochennamen, Proportionen eines Kindes) |
| Gesicht | 6 Gesichtsformen; Blend-Shapes: `blink`, `smile`, `sad`, `surprised`, `thinking`, `mouth_open` (Sprechen), `eyes_closed` (Schlafen) – für die Stimmung |
| Haut, Haare | Hautton und Haarfarbe über Material-Parameter (Farbfelder `haut_1`–`haut_6`, `haare_*`), **ein** Mesh pro Frisur |
| Kleidung | Modular, jedes Teil ein eigenes Mesh auf demselben Skelett; Körperteile unter der Kleidung werden über eine Maske ausgeblendet (kein Durchstechen) |
| Slots | `kopf` (Hut/Mütze), `haare`, `oberteil`, `unterteil`, `schuhe`, `ruecken` (Rucksack), `hals` (Krawatte), `accessoire` |
| Abzeichen | Feste UV-Felder am Hemd (linker/rechter Ärmel, Brusttasche) für Aufnäher-Texturen 128 px |
| Halstuch | Shader mit 2 Farbparametern (Grundfarbe, Rand) = Abteilungsfarben; Krawattenknoten aus Leder als eigenes Teil |
| Befestigungspunkte | `BoneAttachment3D` an `RightHand`, `LeftHand`, `Chest` (Rücken), `Head` |

**Kleidung – Startsatz (ca. 40 Teile, je Teil 2–3 Farbvarianten über Material)**

| Slot | Teile |
|---|---|
| Oberteil | `pfadihemd_kurz`, `pfadihemd_lang` (beige, Schulterklappen, 2 Brusttaschen), `tshirt`, `tshirt_lager` (eigenes Lagermotiv), `pulli_strick`, `faserpelz`, `regenjacke`, `windjacke`, `baeckerschuerze` (Job-Belohnung), `gilet` |
| Unterteil | `wanderhose_lang`, `wanderhose_kurz`, `jeans`, `trainerhose`, `wanderrock`, `latzhose` |
| Schuhe | `wanderschuhe`, `turnschuhe`, `gummistiefel`, `sandalen` |
| Kopf | `cap`, `sonnenhut`, `wollmuetze`, `stirnband`, `pfadihut_breit`, `regenhut` |
| Haare | 10 Frisuren (kurz, mittel, lang, Zopf, Rossschwanz, Locken, Undercut, Dutt, Afro, Glatze) |
| Rücken | `rucksack_klein` (30 Plätze), `rucksack_mittel`, `rucksack_gross` (45 Plätze, mit Mätteli und Tasse) |
| Hals | `krawatte` (Halstuch) + `krawattenknoten` |
| Accessoires | `brille`, `sonnenbrille`, `uhr`, `armband_geflochten`, `trinkflasche_gurt`, `fernglas` |

**NPCs (alle erfunden, ca. 15 benannte im MVP)**

| Name | Figur | Kennzeichen |
|---|---|---|
| `npc_eule` ✱ | Margrit «Eule» Brunner, hochbetagt, ehemalige Abteilungsleiterin | Kurzes graues Haar, Brille, altes Halstuch, Strickjacke violett, Gehstock; schelmischer Blick |
| `npc_great_aunt` | Grosstante des Spielers | Schürze, Gartenhandschuhe, freundlich |
| `npc_imhof` | Frau Imhof, ältere Dame | Blumenbluse, Handtasche, Hut |
| `npc_gisler` | Bäcker Gisler | Bäckerkleidung, Schürze mit Mehl, kräftig, Schnauz |
| `npc_rueegg` ✱ | Förster Rüegg | Grüne Arbeitskleidung, Hut, Fernglas, Notizbuch |
| `npc_zbinden_father`, `npc_zbinden_mother`, `npc_zbinden_kid` | Bauernfamilie Alp Sonnenegg | Edelweisshemd-ähnliches Muster (eigenes Design), Gummistiefel, Kopftuch |
| `npc_gubler` | Herr Gubler, Hotelier | Gilet, gebügelte Hose, ordentlich, nicht böse wirkend |
| `npc_luca`, `npc_ayla` | Jugendliche Begleiter | Pfadihemd, unterschiedliche Stile, ausdrucksstark |
| `npc_shopkeeper`, `npc_station_master`, `npc_innkeeper`, `npc_boat_renter`, `npc_carer` | Dorfbewohner mit Funktion | je eine erkennbare Berufskleidung |
| `npc_hiker_a`, `npc_hiker_b`, `npc_villager_a`–`c` | Hintergrundfiguren | aus Kleidungsteilen kombiniert, keine eigenen Modelle |
| `npc_wolf_kid_1`–`6` | NPC-Wolfsrudel (1,10–1,40 m) | aus `char_base_child` + Kleidungsteilen, Krawatte |
| `npc_beaver_kid_1`–`4` | Bibergruppe (jünger) | wie oben, kleiner |

```text
Auftrag 10: Baue das gemeinsame Skelett rig_human, die drei Basiskörper, Gesichter mit Blend-Shapes,
den Kleidungs-Startsatz und die NPCs aus den Tabellen. Nutze die angehängten Konzeptblätter als Vorlage.
Spielerfigur und NPCs werden aus Teilen zusammengesetzt: Lege dafür eine Ressource CharacterLook in
scripts/data_types/ an (Körper, Gesicht, Haut, Haare, Haarfarbe, Kleidung je Slot, Halstuch-Farben)
und eine Szene character_visual.tscn, die daraus die Figur baut. player_visual.tscn und npc.tscn nutzen sie;
Node-Pfade, die Netzwerk und Spiel brauchen, bleiben gleich. Das Aussehen jedes NPC steht in data/npcs/.
```

### Auftrag 11 – Animationen (Menschen)

Alle Animationen auf `rig_human`, an Ort, 30 FPS. Ober- und Unterkörper getrennt mischbar
(Oberkörper-Schicht für Tragen, Fackel halten, Winken beim Gehen).

**Hochladen:** G, S, A (Bewegungsreferenz für alle nicht selbsterklärenden Bewegungen),
`scripts/player/player.gd`, `scripts/player/remote_player.gd`, `scripts/npc/npc.gd`.

| Gruppe | Animationen |
|---|---|
| Fortbewegung | `idle_loop`, `idle_look_around`, `idle_stretch`, `walk_loop`, `run_loop`, `jump_start`, `jump_air_loop`, `jump_land`, `fall_loop`, `land_soft` (weiches Landen statt Fallschaden), `swim_idle_loop`, `swim_loop`, `climb_idle_loop`, `climb_up_loop`, `climb_top`, `ladder_loop` |
| Sammeln und Arbeiten | `interact_use`, `pick_up_ground`, `gather_bush`, `gather_wood`, `gather_stone`, `gather_nettle`, `cut_branches`, `hammer_loop`, `saw_loop`, `tie_knot_loop`, `craft_workbench_loop`, `sew_loop`, `place_tent_peg`, `raise_flag`, `carry_idle_loop` + `carry_walk_loop` (Oberkörper), `push_open` (Tür, Truhe), `wash_hands` |
| Kochen und Lager | `cook_stir_loop`, `sit_ground_loop` (am Feuer), `sit_down`, `sit_bench_loop`, `stand_up`, `lie_down`, `sleep_loop`, `wake_up`, `play_guitar_loop`, `play_harmonica_loop`, `sing_loop` |
| Freizeit | `read_map_loop`, `compass_check`, `take_photo`, `fishing_cast`, `fishing_wait_loop`, `fishing_reel_loop`, `fishing_catch`, `bow_draw`, `bow_hold_loop`, `bow_release`, `paddle_left_loop`, `paddle_right_loop`, `kick_ball`, `volley_hit` |
| Halten (Oberkörper) | `hold_torch_loop`, `hold_lantern_loop`, `hold_item_loop`, `hold_staff_walk_loop` (Wanderstock) |
| Sozial | `give_item`, `receive_item`, `talk_gesture_a_loop`, `talk_gesture_b_loop`, `listen_nod_loop` |
| Emotes | `emote_wave`, `emote_scout_salute` (Pfadigruss), `emote_thumbs_up`, `emote_dance_loop`, `emote_clap`, `emote_cheer`, `emote_shrug`, `emote_point`, `emote_laugh`, `emote_think`, `emote_follow_me` |
| NPC-spezifisch | `elder_walk_cane_loop`, `elder_sit_armchair_loop` (Eule, Imhof), `baker_knead_loop`, `baker_braid_loop`, `forester_inspect_tree`, `forester_point`, `farmer_milk_loop`, `farmer_pitchfork_loop`, `sweep_loop`, `market_sell_loop`, `umbrella_walk_loop`, `bench_eat_loop`, `kid_run_play_loop`, `kid_jump_excited`, `kid_sit_circle_loop` |

```text
Auftrag 11: Erstelle die Animationen aus der Tabelle auf dem Skelett rig_human, als AnimationLibrary
(assets/models/characters/anim_human_<gruppe>.glb). Baue einen AnimationTree für Spieler, Mitspieler
und NPCs: Fortbewegung als BlendSpace1D (Geschwindigkeit aus player_config), Sprung-/Schwimm-/Kletter-
Zustände als StateMachine, Oberkörper-Schicht per Filter für Halten/Tragen/Emotes, Aktionen als OneShot.
Mitspieler (remote_player.gd) zeigen dieselben Animationen über die bereits synchronisierten Zustände;
fehlt dafür ein Zustand im Netzwerk, schlage die Ergänzung vor statt sie still einzubauen.
Prüfe Kinder- und Erwachsenenkörper: Animationen müssen per Retargeting auf allen drei Körpern sitzen.
```

### Auftrag 12 – Tiere

**Hochladen:** G, K pro Tier (Seitenansicht + Draufsicht), R (eigene Tierfotos), A (Video einer Bewegung, z. B.
grasende Kuh).

| Name | Tier | Grösse | Dr. | Animationen |
|---|---|---|---|---|
| `animal_cow` | Kuh mit Glocke | gross | 8'000 | `idle_loop`, `walk_loop`, `graze_loop`, `lie_down`, `lie_idle_loop`, `stand_up`, `moo`, `tail_flick` |
| `animal_goat` | Ziege (entlaufene Ziege, Quest) | klein | 3'000 | `idle_loop`, `walk_loop`, `run_loop`, `graze_loop`, `jump`, `bleat`, `headbutt_play` |
| `animal_sheep` | Schaf (Wolle) | klein | 3'000 | `idle_loop`, `walk_loop`, `graze_loop`, `lie_idle_loop` |
| `animal_chicken` | Huhn (Alp) | klein | 1'500 | `idle_loop`, `walk_loop`, `peck_loop`, `flutter` |
| `animal_deer` | Reh (scheu, Dämmerung) | gross | 8'000 | `idle_alert_loop`, `walk_loop`, `run_flee_loop`, `graze_loop`, `ear_twitch`, `look_up` |
| `animal_fox` | Fuchs | klein | 3'000 | `idle_loop`, `sneak_loop`, `trot_loop`, `run_loop`, `sit_loop`, `sniff`, `enter_den` |
| `animal_dog_blaess` | Hund «Bläss» (Dorf, Quest) – Mischling, weisse Blesse | klein | 3'000 | `idle_loop`, `walk_loop`, `run_loop`, `sit_loop`, `lie_loop`, `wag_loop`, `sniff_loop`, `bark`, `beg` |
| `animal_duck` | Stockente (See) | klein | 1'500 | `swim_idle_loop`, `swim_loop`, `dive`, `walk_loop`, `fly_short` |
| `animal_hedgehog` | Igel (Lagerereignis) | klein | 1'000 | `walk_loop`, `sniff`, `curl_up`, `uncurl` |
| `animal_squirrel` | Eichhörnchen | klein | 1'000 | `idle_loop`, `run_loop`, `climb_loop`, `eat_loop` |
| `animal_marmot` | Murmeltier (Alp, höher) | klein | 1'500 | `idle_loop`, `stand_watch_loop`, `whistle`, `run_loop` |
| `animal_bird_small` | Singvogel (Amsel, Meise) | klein | 400 | `idle_loop`, `hop`, `fly_loop` (Schwarm per Code) |
| `animal_eagle` | Steinadler über dem Grat | gross | 3'000 | `glide_loop`, `flap_loop` |
| Fische | siehe Auftrag 9 | – | – | Vertex-Shader statt Skelett |

```text
Auftrag 12: Baue die Tiere aus der Tabelle, je mit eigenem einfachem Skelett pro Tierart (Vierbeiner
teilen sich wenn möglich ein Grundskelett), Animationen an Ort mit _loop-Endung. Lege eine
wiederverwendbare Szene animal.tscn mit einfachem AnimationTree (Idle/Gehen/Rennen/Aktion) an.
Verhalten (scheu, folgen, grasen) gehört NICHT in diesen Auftrag – nur Modelle, Animationen und Szene.
```

### Auftrag 13 – Effekte (VFX)

Alles mit `GPUParticles3D` und Shadern; Dichte folgt dem Grafikprofil.

**Hochladen:** G, Moodboard, `assets/materials/blockout_fire.tres`, `assets/materials/blockout_lantern_glow.tres`,
`scripts/ui/world_effects.gd`, `data/graphics/*.tres`.

| Name | Effekt |
|---|---|
| `vfx_campfire` | Lagerfeuer: Flammen, Glut, Funken, Rauch, flackerndes Licht (3 Grössen: klein, Lagerfeuer, Kochfeuer) |
| `vfx_torch`, `vfx_lantern` | Fackel- und Laternenflamme mit Licht |
| `vfx_chimney_smoke` | Kaminrauch (Windrichtung) |
| `vfx_build_dust`, `vfx_wood_chips`, `vfx_leaves_burst`, `vfx_stone_dust` | Bauen und Sammeln |
| `vfx_build_complete` | Etappe fertig: Staubwolke + kleines Funkeln |
| `vfx_water_splash`, `vfx_water_ripples`, `vfx_paddle_trail`, `vfx_waterfall_mist` | Wasser |
| `vfx_rain`, `vfx_rain_splashes`, `vfx_lightning`, `vfx_fog_wisps` | Wetter |
| `vfx_fireflies`, `vfx_dust_motes`, `vfx_pollen`, `vfx_falling_leaves`, `vfx_bird_flock` | Lebendige Natur |
| `vfx_gather_hint` | Dezentes Glitzern an persönlichen Sammelpunkten (abschaltbar) |
| `vfx_quest_marker` | Quest-Markierung (Form + Farbe, barrierefrei), Nah- und Fernansicht |
| `decal_footprints_human`, `decal_tracks_deer`, `decal_tracks_fox`, `decal_paw_dog` | Spuren lesen (Decals) |
| `vfx_tent_flutter` | Flatternde Plane bei schlecht abgespanntem Zelt |
| `vfx_level_up`, `vfx_badge_earned` | Belohnungsmomente (freundlich, kurz) |

```text
Auftrag 13: Baue die Effekte aus der Tabelle als Szenen in scenes/vfx/. Ersetze die Blockout-Materialien
für Feuer und Laterne. Jeder Effekt hat einen Parameter für die Dichte, den das Grafikprofil setzt.
Keine blinkenden Effekte mit mehr als 3 Blitzen pro Sekunde (Barrierefreiheit).
```

### Auftrag 14 – Icons und 2D-Grafik

Mit **Bild-KI** erzeugen (Vorlage 7.2), Copilot übernimmt Import und Zuordnung.

**Hochladen:** G, `assets/ui/game_theme.tres`, `data/items/*.tres`, die ausgewählten Bilder.

| Gruppe | Inhalt | Format |
|---|---|---|
| Inventar-Icons | Alle Gegenstände aus Auftrag 9 | 256 × 256 PNG, transparent |
| Fähigkeiten | 10: Naturkenntnisse, Orientierung, Handwerk, Kreativität, Teamfähigkeit, Kochen, Erste Hilfe, Überleben in der Natur, Organisation, Baukunst | 256 × 256 |
| Abzeichen | ca. 50 runde Aufnäher-Abzeichen im Stickerei-Look (frei erfunden, **keine** echten Pfadi-Abzeichen oder Logos) | 256 × 256 + 128 px für das Hemd |
| Spielsymbole | Batzen (erfundene Münze), Energie, Wetter, Tageszeit, Kompassrose, Quest-Arten, Karten-Markierungen (Form + Farbe), Emote-Rad | 128 × 128 |
| Karten und Bücher | Handgezeichnete Talkarte für das Lagerbuch, Lagerbuch-Seiten (Knotenskizzen, alte Fotos ohne echte Personen), Kartenansicht mit Höhenlinien | 2048 × 2048 |
| Wimpel und Fahnen | 12 Vorlagen-Muster für Abteilungswimpel (Farben später wählbar) | 512 × 512, Graustufen-Maske |
| Schilder | Holzschild «Falkennest», Ladenschilder, Wegweiser-Beschriftung (eigene Schrift) | 512–1024 |

```text
Auftrag 14: Importiere die angehängten Icons und 2D-Grafiken nach assets/ui/ und assets/textures/,
setze die Import-Einstellungen (verlustfrei für Icons, Mipmaps für 3D-Texturen), verknüpfe die Icons in
data/items/ und den übrigen Daten. Prüfe, dass alle Icons gleich gross wirken (Rand, Lichtrichtung)
und melde Ausreisser.
```

---

## 7. Vorlagen für Bild-KI (Konzeptblätter, Icons)

Bild-KIs verstehen Englisch am besten. Ersetze `<…>`. Ein Objekt pro Bild. Erzeuge 4 Varianten und wähle die
beste. **Gewähltes Bild** mit Namen `<objektname>_concept.png` in `documentation/grafik/referenzen/<auftrag>/` ablegen.

### 7.1 Konzeptblatt für ein 3D-Modell

```text
Character/object turnaround sheet of <OBJECT DESCRIPTION>, for a stylized 3D game set in the Swiss
pre-Alps in late summer. Four orthographic views side by side on one image: front, left side, back,
three-quarter. Same scale in all views, full object visible, no perspective distortion.
Style: stylized proportions, soft readable shapes, hand-painted textures with large color areas,
subtle wood grain and fabric detail, warm natural colors (earthy browns, moss greens, warm beige,
muted red), no outlines.
Plain neutral grey background (#808080), flat even studio lighting, no cast shadows, no text, no logos,
no watermark.
```

Zusatz für **Menschen**:

```text
Standing in A-pose (arms 45 degrees down, palms facing the body), feet flat and shoulder-width apart,
neutral friendly face, mouth closed, hair not covering the face, realistic teen proportions
(height 1.70 m), modest clothing, fictional person.
```

Zusatz für **Tiere**:

```text
Standing in a neutral side pose, all four legs visible and straight, mouth closed, tail relaxed,
plus a separate top view.
```

Beispiel `<OBJECT DESCRIPTION>` für Eule: *an elderly Swiss woman around 85 years old, short grey hair, round
glasses, mischievous smile, purple knitted cardigan, faded red neckerchief, long skirt, sturdy walking shoes,
wooden walking cane*.

### 7.2 Inventar-Icon

```text
Game inventory icon of <ITEM>, single object centered, three-quarter view from slightly above,
hand-painted stylized look, soft shading, light from top-left, subtle dark rim for readability,
warm natural colors, transparent background, square 1:1, no text, no logos, no border.
```

Immer dieselbe Vorlage für alle Icons verwenden, damit sie zusammenpassen.

### 7.3 Kachelbare Textur (z. B. Holz, Bruchstein)

```text
Seamless tileable texture of <MATERIAL>, top-down orthographic, hand-painted stylized look,
large readable shapes, gentle color variation, no lighting, no shadows, no perspective,
square 2048 x 2048.
```

Normal- und ORM-Karten danach von Copilot per Skript aus der Albedo ableiten lassen (oder in Blender backen).

### 7.4 Stil-Konzeptbild für das Moodboard

```text
Concept art of a cozy old wooden scout hut at the edge of a fir forest in a fictional Swiss pre-Alpine
valley, late summer afternoon, warm low sunlight, light haze, wild flowers and ferns, a stone fire ring
with benches, mountains in the distance. Stylized 3D game look with soft shapes and hand-painted textures,
rich atmosphere and light, calm and inviting mood. No people, no text, no logos.
```

---

## 8. Abnahme: so prüfst du, was Copilot geliefert hat

| Prüfpunkt | Wie |
|---|---|
| Sieht es gut aus? | `tests/art/model_showcase.tscn` starten: Mittag, Abend, Nacht durchschalten, nah und fern |
| Massstab | Neben der 1,70-m-Referenzfigur plausibel? Tür 1 × 2,1 m, Sitzhöhe 0,45 m |
| Pivot | Steht unten mittig auf dem Boden, Vorderseite zeigt nach −Z |
| Platzhalter ersetzt | Welt starten: Gebäude, Bäume, Sammelstellen am gleichen Ort und benutzbar |
| Budgets und Dateinamen | GUT-Tests grün, besonders `test_art_standards.gd` |
| Farben | Passt zum Farbleitfaden, keine knalligen Fremdfarben, keine Magenta-Flächen |
| Kollision | Figur läuft nicht durch Wände, bleibt nicht an Gras hängen |
| Interaktion | «[E] Benutzen» erscheint, Figur steht am Interaktionspunkt richtig |
| Animation | Schleifen ohne Ruck, Füsse rutschen beim Gehen nicht, Hand hält Gegenstände richtig |
| Leistung | Grafikprofil «Hoch» auf dem eigenen PC flüssig; im Pull Request FPS vorher/nachher |
| Veränderbar | Im Erzeugungsskript stehen die Masse oben als benannte Werte mit Kommentar |
| Lizenzen und Marken | Neue fremde Dateien in `THIRD_PARTY_LICENSES.md`, keine Logos, keine echten Personen |
| Doku | Pull Request erklärt, was neu ist und welche Werte man ändern kann |

Gefällt etwas nicht, schreibe im Pull Request **konkret**, was anders sein soll («Dach 20 % steiler»,
«Rinde dunkler, mehr Moos unten», «Gesicht freundlicher, grössere Augen») und hänge bei Bedarf ein Bild an.
