# Produktionsstandards für Spielinhalte (Baukasten)

Verbindliche Regeln für 3D-Modelle, Gebäude und Weltobjekte. Sie sorgen dafür, dass Inhalte zusammenpassen,
auf dem Ziel-PC der Mittelklasse flüssig laufen (E-013) und von Mensch und KI nach demselben Muster
erstellt werden können. Kunststil: detailliert-stilisiert (E-014).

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

## 4. Materialien, Texturen und Farbleitfaden

| Regel | Wert |
|---|---|
| Stil | Stilisierte Formen, gemalt wirkende Texturen; feine Details gehören in die Textur, nicht in die Geometrie |
| Farbleitfaden | `assets/textures/palette_main.png` mit benannten Farbfeldern: Holz (hell/mittel/dunkel/verwittert), Stein, Gras, Laub (4 Jahreszeiten), Wasser, Dächer, Stoffe (Abteilungsfarben), Haut, Haare, Metall. Alle Texturen verwenden diese Farbtöne |
| Texturatlas | Pro Bausatz **ein** gemeinsamer Atlas (Trim-Sheet), 2'048 × 2'048 px |
| Einzelobjekte | Standard max. 1'024 px; wichtige Objekte (Pfadiheim, Figuren) max. 2'048 px |
| Kanäle | Albedo, Normal, ORM (Occlusion/Roughness/Metallic in einer Textur gepackt) |
| Materialien | Pro Bausatz **ein** gemeinsames Material; Sondermaterialien (Wasser, Glas, Feuer, Laub und Gras mit Wind) nur zentral in `assets/materials/` |
| Beleuchtung | Keine eingebackenen Schatten in Texturen (leichte Umgebungsverdeckung im ORM erlaubt); Licht kommt aus der Engine |

Farbleitfaden und erster Atlas werden beim Stil-Test festgelegt und als Bild mit Feldnamen in diesem Ordner
dokumentiert.

## 5. Polygon-Budgets (Dreiecke) und LOD

Startwerte, werden im Stil-Test überprüft.

| Objekttyp | LOD 0 (nah) | LOD 1 | LOD 2 / Fernansicht |
|---|---|---|---|
| Spielerfigur | 15'000 | 7'000 | 2'500 |
| NPC | 10'000 | 5'000 | 1'500 |
| Tier (gross / klein) | 8'000 / 3'000 | 3'000 / 1'000 | 800 / – |
| Baum | 8'000 | 3'000 | Impostor/Billboard oder 300 |
| Busch, Stein, Pflanze | 1'500 | 400 | – (ausblenden) |
| Bausatz-Teil | 200–2'000 | – | Gebäude als Ganzes vereinfacht |
| Gebäude (zusammengesetzt) | max. 30'000 | 8'000 | 1'500 |
| Kleines Requisit (Kiste, Eimer, Werkzeug) | 1'000 | – | ausblenden ab 40 m |
| Fahrzeug, Boot | 10'000 | 3'000 | 600 |

**LOD-Distanzen (Startwerte):** LOD 0 bis 30 m, LOD 1 bis 100 m, LOD 2 bis Sichtweite des Grafikprofils.
Umsetzung mit Godot `visibility_range` und automatischem Mesh-LOD beim Import, Vegetation mit
`MultiMeshInstance3D`.

**Figuren:** Alle menschlichen Figuren teilen **ein gemeinsames Skelett** (max. 60 Knochen), damit
Animationen (Gehen, Rennen, Sammeln, Bauen …) für alle Figuren gelten. Gesteuert über einen `AnimationTree`.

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
2. Textur im Bausatz-Atlas oder unter der Grössengrenze, Farbleitfaden eingehalten (Abschnitt 4)?
3. Unter dem Polygon-Budget, LOD vorhanden (Abschnitt 5)?
4. Einfache Kollision (Abschnitt 6)?
5. Interaktionspunkt gesetzt, falls interaktiv (Abschnitt 7)?
6. Dateiname und Ordner korrekt, Lizenz eingetragen (Abschnitt 8)?

Ein Testskript in `tests/` prüft automatisch Polygonzahlen, Materialanzahl und Dateinamen aller Modelle.
