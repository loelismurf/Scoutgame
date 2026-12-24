# Minispiele: Knoten, Karte und Kompass

Stand: Block C. Konzept: `documentation/konzept/05-quest-system.md` (Lernmissionen) und
`03-spielsysteme.md` (Minispiele).

## 1. Knoten (Knotentafel)

An der **Knotentafel** beim Pfadiheim (`scenes/interactables/knot_table.tscn`, Klasse `KnotTable`) öffnet
sich das Knotenfenster (`KnotPanel`). Links stehen die 8 Knoten der Knotenkunde, rechts das Brett
(`KnotBoard`): Man führt das Seilende Punkt für Punkt – die Anleitung zum aktuellen Schritt steht darüber,
«Tipp» lässt den richtigen Punkt blinken, ein falscher Punkt lässt das Brett wackeln.

| Knoten | Brett | Wofür |
|---|---|---|
| Samariterknoten | zwei Seile | Seile verbinden, Dreieckstuch |
| Achterknoten | frei | Stopper am Seilende |
| Mastwurf | Pfahl | Seil an Pfahl/Baum, Bünde beginnen |
| Spierenstich | zwei Seile | rutschige Seile verbinden |
| Weberknoten | zwei Seile | ungleich dicke Seile |
| Zimmermannsstich | Pfahl | Stämme ziehen |
| Palstek | frei | feste Schlaufe, Rettung |
| Kreuzbund | zwei Stangen | Lagerbauten |

**Server-autoritativ:** Am Ende schickt das Fenster die geführte Reihenfolge
(`Client.tie_knot` → `Server.request_tie_knot`). Der Server prüft: Knotentafel in der Nähe, vorheriger
Knoten gelernt (Reihe), Reihenfolge richtig. Dann zählt er `knot:<id>` und beim ersten Mal
`knots_learned` (Abzeichen «Knotenkönig/in» bei 8), gibt XP (weniger bei häufiger Wiederholung in derselben
Woche, wie bei Jobs) und meldet das Quest-Ereignis `minigame_done` mit `knot:<id>`.

**Neuer Zieltyp `minigame`** (`MinigameObjective`): `minigame_id = "knot:mastwurf"` (bestimmter Knoten) oder
`"knot:*"` (irgendeiner), `amount` = wie oft. Beispiel: Nebenaufgabe «Knotenkunde» der Eule
(`data/quests/side/side_knotenkunde.tres`, nach der Taufe).

## 2. Karte (Taste M)

`MapPanel` hat zwei Ansichten: «Tannental» und «Ganzes Land» (`data/map/world_map.tres`, mit allen Dörfern, E-057). Es zeigt eine Wanderkarte des Tals: Farben wie auf einer Landeskarte (Wiese, Wald, Fels, Schnee,
Wasser), Schummerung mit Licht von Nordwesten, Höhenlinien (jede fünfte dicker), Wege und Bäche, Raster
mit Planquadraten (A–H, 1–8), Massstab, Nordpfeil, Ortsnamen, eigene Position (Pfeil in Blickrichtung) und
die Ziele laufender «Gehe zu»-Aufgaben (rote Kreise, z. B. die Wegzeichen in Kapitel 3). Dazu kommen die
Orte der endlosen Geschichte als kleine Wimpel: unentdeckte nur mit «?», entdeckte und Orte laufender Episoden
mit Namen ([Endlose Geschichte](endlose-geschichte.md)). Blaue Punkte mit Namen zeigen, wo die Figuren gerade sind
(sie gehen nach ihrem [Tagesplan](alltagssysteme.md) umher).

Das Bild wird **aus dem Gelände gezeichnet** (`MapImage.build`, gleiche Daten wie die 3D-Welt), beim
ersten Öffnen im Hintergrund. Ändert sich das Gelände in `data/world/`, stimmt die Karte automatisch.

## 3. Kompass

Mit dem Gegenstand **Kompass** (Belohnung am Ende von Kapitel 2, auch im Dorfladen für 15 Batzen) erscheint
oben in der Mitte ein Kompassband (`CompassStrip`) mit Himmelsrichtungen und Gradzahl der Blickrichtung.
0° = Norden (−z in der Welt), 90° = Osten (+x). Kapitel 3 gibt Peilungen in Grad an
(«Richtung 222°, bis zum Fuchsbau»); ein Test prüft, dass diese Zahlen zur Lage der Wegzeichen passen.

**Peilung einstellen:** Hat das aktuelle «Geh zu …»-Ziel eine Peilung (`compass_bearing` im Ziel, z. B. 222),
zeigt das Band dort eine orange Marke – liegt sie ausserhalb des Bandes, zeigt ein Pfeil am Rand, wohin man sich
drehen muss. **Rätsel ohne Markierung:** Mit `marker_delay_seconds` (beliebiges Quest-Ziel) erscheinen «▼» und
der Kreis auf der Karte erst nach dieser Wartezeit, mit dem Tipp «Das Ziel ist jetzt markiert». Die Zeit zählt
ab dem Moment, in dem das Ziel aktuell wird (nach einem Neustart beginnt sie von vorne). Bildertour:
`-- --nur=kompass`.

## 4. Was man in `data/` verändern kann

- Knoten: `data/knots/*.tres` – Punkte, Texte, Reihenfolge (`order`), XP und Fähigkeiten.
  Startdaten einmalig mit `tools/data/make_knot_data.py` erzeugt (nicht erneut laufen lassen).
- Karte: `data/map/tannental_map.tres` – Ausschnitt, Auflösung, Raster, Höhenlinien-Abstand, Ortsnamen,
  Quest-Ziele an/aus (`show_quest_targets`), Wimpel der endlosen Geschichte an/aus (`show_story_sites`),
  Figuren an/aus (`show_npcs`).
- Kompass: `data/items/kompass.tres` (Preis), Angebot im Dorfladen `data/shops/dorfladen.tres`.
- Kompass-Rätsel: in der Quest-Datei beim Ziel `compass_bearing` (Peilung in Grad, −1 = keine) und
  `marker_delay_seconds` (Wartezeit bis zur Hilfe, 0 = sofort markiert), z. B. `data/quests/main/main_3_2.tres`.
