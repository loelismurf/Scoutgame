# Produktionsstandards für Spielinhalte (Baukasten)

Verbindliche Regeln für 3D-Modelle, Gebäude und Weltobjekte. Sie sorgen dafür, dass Inhalte zusammenpassen,
auf schwachen PCs laufen und von Mensch und KI nach demselben Muster erstellt werden können.

Stand: Entwurf. Die Zahlen werden im Stil-Test (Meilenstein M4) auf dem Referenz-PC überprüft und dann
hier fest eingetragen.

## 1. Masseinheiten und Raster

| Regel | Wert |
|---|---|
| Einheit | **1 Godot-Einheit = 1 Meter** (in Blender: Einheitensystem «Metrisch», Massstab 1.0) |
| Grundraster für Bauteile | **0,5 m**; Wände, Böden und Dächer in Vielfachen von 1 m |
| Feinraster beim Platzieren im Spiel | 0,25 m, Drehung in 15°-Schritten |
| Achsen | Y nach oben; Vorderseite eines Objekts zeigt in Godot nach **−Z** (in Blender nach −Y, der glTF-Export rechnet um) |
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

- Bauteile liegen in `assets/models/kits/<bausatz>/` und als Szenen in `scenes/buildings/kits/`.
- Baubare Gebäude im Spiel bestehen aus denselben Teilen. Bauetappen = Gruppen von Teilen
  (Fundament → Wände → Dach), dadurch entsteht die Etappenanzeige automatisch.
- Neue Teile nur, wenn ein Gebäude mit vorhandenen Teilen nicht machbar ist.

## 4. Material- und Farbpalette

| Regel | Wert |
|---|---|
| Hauptpalette | **Eine Farbpaletten-Textur** `assets/textures/palette_main.png`, 256 × 256 px, in Farbfelder von 16 × 16 px eingeteilt |
| UV-Zuordnung | Jede Fläche eines Modells liegt mit ihren UVs in einem Farbfeld (Low-Poly-Stil ohne Detailtextur) |
| Farbfelder | Benannte Gruppen: Holz (hell/mittel/dunkel/verwittert), Stein, Gras, Laub (4 Jahreszeiten), Wasser, Dächer, Stoffe (Abteilungsfarben), Haut, Haare, Metall |
| Materialien | Pro Bausatz **ein** gemeinsames Material; Sondermaterialien (Wasser, Glas, Feuer, Laub mit Wind) nur zentral in `assets/materials/` |
| Detailtexturen | Ausnahme mit Begründung, max. 512 × 512 px (z. B. Schilder, Wimpel, Logo-Editor) |
| Beleuchtung | Keine eingebackenen Schatten in Texturen; Licht kommt aus der Engine |

Die Palette wird beim Stil-Test festgelegt und als Bild mit Feldnamen in diesem Ordner dokumentiert.

## 5. Polygon-Budgets (Dreiecke) und LOD

| Objekttyp | LOD 0 (nah) | LOD 1 | LOD 2 / Fernansicht |
|---|---|---|---|
| Spielerfigur | 4'000 | 2'000 | 800 |
| NPC | 3'000 | 1'500 | 600 |
| Tier (gross / klein) | 2'500 / 800 | 1'200 / 400 | 400 / – |
| Baum | 1'500 | 600 | Billboard oder 100 |
| Busch, Stein, Pflanze | 300 | 100 | – (ausblenden) |
| Bausatz-Teil | 50–300 | – | Gebäude als Ganzes vereinfacht |
| Gebäude (zusammengesetzt) | max. 6'000 | 2'000 | 400 |
| Kleines Requisit (Kiste, Eimer, Werkzeug) | 200 | – | ausblenden ab 30 m |
| Fahrzeug, Boot | 2'000 | 800 | 200 |

**LOD-Distanzen (Startwerte):** LOD 0 bis 25 m, LOD 1 bis 80 m, LOD 2 bis Sichtweite des Grafikprofils.
Umsetzung mit Godot `visibility_range`, Vegetation mit `MultiMeshInstance3D`.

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
- Ein Objekt pro `.glb`-Datei (ausser Bausatz-Sammeldateien).
- Jede fremde Datei zuerst in [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) eintragen.

## 9. Prüfliste für ein neues Objekt

1. Massstab und Pivot korrekt (Abschnitte 1–2)?
2. Nur Farbfelder der Palette verwendet (Abschnitt 4)?
3. Unter dem Polygon-Budget, LOD vorhanden (Abschnitt 5)?
4. Einfache Kollision (Abschnitt 6)?
5. Interaktionspunkt gesetzt, falls interaktiv (Abschnitt 7)?
6. Dateiname und Ordner korrekt, Lizenz eingetragen (Abschnitt 8)?

Ein Testskript in `tests/` prüft automatisch Polygonzahlen, Materialanzahl und Dateinamen aller Modelle.
