# Pfadiheime und Eigenheime

Stand: 2026-12-29. Entscheidungen: [E-066, E-097, E-125 und E-155](../architecture/entscheidungen.md). Übersicht über alle Bauorte: [Bauen](bauen.md).

## Kurz gesagt

- Heime stehen **überall im Land**, wo das Gelände passt: im Dorf, allein auf einer Wiese oder im Tannental.
- Es gibt **keine festen Bauplätze** und keine Obergrenze pro Dorf, nur einen festen Platzbedarf: Pfadiheim 36 × 36 m, Eigenheim 24 × 24 m.
  Ältere Grundstücke behalten ihre Grösse (28 und 16 m) und wachsen beim nächsten Umzug mit.
- Ein Pfadiheim gibt es **nur mit Abteilung**. Es ist teuer: Alle zahlen in die Vereinskasse ein und bringen Material in die Vereinskiste.
- Jede Abteilung kann **ein** Pfadiheim haben, jede Person **ein** Eigenheim. Umziehen geht jederzeit, alles kommt mit.
- **Zweites Eigenheim (E-155):** Wer sein Heim ganz ausgebaut hat (alle vier Geschosse freigeschaltet), darf ein zweites Grundstück abstecken.
  Es kostet fünfmal so viel Material (`max_home_plots`, `next_plot_factor` in `data/balancing/homes.tres`). Umziehen mit einem bestimmten
  Grundstück: dort im Heim-Fenster, «Ausbau», «Platz suchen». Im Chat führt `/haus` zum ersten und `/haus 2` zum zweiten.
- Gebaut wird frei aus **558 Bauelementen** auf bis zu vier Geschossen: Keller, Erdgeschoss, Obergeschoss, Estrich.

Das Falkennest ist das Übungsheim und Treffpunkt für alle ([Ausbildung](ausbildung-und-kurse.md)).

## Ablauf

1. **Platz suchen.** Hingehen, wo es einem gefällt, Baumenü (B) → «Platz suchen». Die Vorschau zeigt das ganze Grundstück, grün oder rot mit
   Grund («Zu nah am Weg», «Hier ist es zu steil», «Zuerst roden» …). Das Gartentor sucht sich
   von selbst eine Seite mit Weg zur Strasse, R dreht es von Hand.
2. **Abstecken.** Der Boden wird eben, vom Gartentor entsteht ein Weg zur nächsten Strasse, wenn eine in 70 m
   Umkreis liegt. Sonst steht das Heim ohne Weg im Grünen. Bäume und Steine auf der Fläche muss man
   vorher abbauen. Auf dem Grundstück wächst danach nichts mehr nach.
3. **Bauen.** Auf dem eigenen Grundstück öffnet B das Heim-Fenster:

| Seite | Inhalt |
|---|---|
| Bauen | Alle Elemente nach Gruppen, mit Suche, Vorschaubild und Kosten; «Abbauen» |
| Räume | Welche Räume es schon gibt und was für die anderen noch fehlt |
| Ausbau | Nächstes Geschoss freischalten, umziehen, Eigenheim aufgeben |
| Baupläne | Fertige Häuser auf einen Schlag: Kleine Hütte (45 Teile), Eigenheim (132), Pfadiheim mit vier Geschossen (568) |
| Material | Material einlagern |

Klick setzt ein Teil, R dreht, Bild auf / Bild ab wechselt das Geschoss (die Minikarte zoomt so lange nur mit Num + / −), Rechtsklick oder Esc hört auf.

**Ausbaustufen:** Erdgeschoss → Obergeschoss → Keller → Estrich. Das Häkchen erscheint erst, wenn auf dem Geschoss ein Boden ringsum von
Wänden umgeben ist (`HomeRooms.has_storey`), nicht schon beim Freischalten.

## Kosten

| | Eigenheim | Pfadiheim |
|---|---|---|
| Grundstück | 6 Holz, 2 Seile (das zweite: 30 Holz, 10 Seile) | 60 Holz, 40 Bretter, 40 Steine, 20 Nägel, 12 Seile und **400 Batzen** aus der Vereinskasse |
| Jede Ausbaustufe | `stage_costs` | dreimal so viel (`club_stage_factor`) und **150 Batzen** (`club_stage_cash`) |
| Bauteile | wie im Katalog | gleich |

- **Vereinskasse:** Jedes Mitglied zahlt eigene Batzen ein, bei der Vereinskiste, beim Materiallager oder am Pfadiheim. Jede Einzahlung und jede
  Ausgabe steht im Protokoll.
- **Vereinskiste:** steht auf dem gewählten Materiallagerplatz der Abteilung, ab dem Abstecken neben dem Gartentor des Pfadiheims (E-156). Was man hineinlegt, liegt im
  Materiallager. Daraus und aus dem Rucksack wird gebaut.

## Wo es nicht geht

| Grund | Wert zum Verändern (`data/balancing/homes.tres`) |
|---|---|
| Mehr als 6 m Höhenunterschied auf der Fläche | `max_height_difference` |
| Zu nah an Weg oder Bach, im See, an der Schlucht, auf Pflaster | `road_gap`, `falloff` |
| Weniger als 6 m neben Häusern, Figuren, Tafeln, Sammelstellen, anderen Bauten und Lagern (so breit ist die Böschung) | `falloff` |
| Zu nah am Nachbargrundstück oder auf seinem Weg | `plot_gap` |
| In der Dorfmitte oder an Dorfhäusern, auch an geplanten | `center_gap`, `house_gap` |
| Auf dem Laufweg einer Figur (nach ihrem Tagesplan) oder an einem Ort, wo eine Aufgabe wartet | – |

Gemessen an je 150 zufälligen Stellen: Ein Eigenheim passt an 47 % (im Tannental 55 %), ein Pfadiheim an 27 % (im Tannental 42 %).
Bäume sind nicht mitgezählt. Grund für ein Nein ist fast immer das Gefälle.

Mit dem normalen Baumenü (Sitzbank, Feuerstelle …) baut man auf dem eigenen Grundstück oder dem der eigenen Abteilung («Andere Bauten» im
Heim-Fenster), nie auf einem fremden. Von aussen bleiben 6 m Abstand zum Zaun. Orte der endlosen Geschichte rücken an den Rand, wenn dort
inzwischen ein Heim steht.

## Bauregeln

- Böden, Wände, Dächer und Treppen rasten in einem Raster von 2 m ein, Möbel stehen frei (0,25 m, Drehung in 15°).
- Ein Boden braucht eine Wand darunter oder einen Boden daneben, eine Wand einen Boden oder eine Wand, ein Dach eine Wand oder ein Dach.
- Über einer Treppe muss der Boden offen sein. Ein Kellerboden hebt die Grube von selbst aus.
- Vorschau und Server prüfen mit denselben Regeln (`HomeRules`).

## Räume

Ein Raum ist, was Wände und Türen umschliessen. Stehen die passenden Dinge darin, erkennt ihn das Spiel, meldet «Neuer Raum fertig» und
gibt beim ersten Mal Erfahrung. Es gibt 16 Raumarten, darunter Essraum, Küche, Schlafraum, Bad, Werkstatt, Vorratskeller und Estrich.
**Höck- und Sitzungszimmer, Verkleidungsraum und Bilderbuch-Ecke gibt es nur im Pfadiheim** (`"club": true` in `rooms.json`). Die Möbel dazu
(Sitzungstisch, Tafeln, Kostüme, Bilderbücher) stehen im Eigenheim nicht zur Wahl, und der Server lehnt sie ab. Was in alten Spielständen
schon dort steht, bleibt.

Vieles lässt sich benutzen:

| Ding | Wirkung |
|---|---|
| Kleiderschrank, Kostümständer, Spiegel | Aussehen ändern |
| Bücherregal, Bilderbücher | 11 gezeichnete Bilderbücher mit je 4 Seiten |
| Sitzungstisch und Ähnliches | Lager planen |
| Werkbank, Kochstelle, Nähtisch | herstellen |
| Knotentisch, Lagerregal | Knoten üben, Materiallager öffnen |
| Sofa, Bett, Lampe, Tür, Leiter | sitzen, ausruhen, Licht, gehen von selbst auf, klettern |

## Wer darf was

| | Pfadiheim | Eigenheim |
|---|---|---|
| Abstecken und umziehen | Rolle mit `can_choose_plot` (`data/guilds/roles/`) | Besitzer |
| Bauen, abbauen, einrichten, ausbauen | alle Mitglieder | Besitzer |
| Material | Rucksack und Materiallager der Abteilung | Rucksack und Lager des Heims |
| Andere Bauten aufstellen und abbauen | alle Mitglieder | Besitzer |
| Abreissen | nie, nur umziehen | aufgeben, wenn es leer ist |

Abgebautes landet zu 100 % im Lager. Arbeiten am Pfadiheim stehen im Protokoll, Bau, Umzug und neue Räume in der Chronik. Auf dem Schild
steht der Name der Abteilung oder der Spielname, kein Freitext. Besuchen dürfen alle.

## Werte und Inhalte ändern

| Was | Wo |
|---|---|
| Abstände, Gefälle, Obergrenze Bauteile, Kosten der Ausbaustufen, Aufschlag fürs Pfadiheim | `data/balancing/homes.tres` |
| Grösse (`cells`, ein Feld = 2 m) und Kosten (`costs`, `cash_cost`) der Grundstücke | `data/buildings/grundstueck_*.tres` |
| Räume und was sie brauchen | `data/heim/rooms.json` |
| Bilderbücher | `data/heim/books.json` |
| Bauelemente (Name, Kosten, Form, Nutzen) | `tools/data/make_heim_elements.py` → `data/heim/elements/` |
| Fertige Baupläne | `tools/data/make_heim_blueprints.py` → `data/heim/blueprints/` |

**Neues Bauelement:** Zeile in `make_heim_elements.py` ergänzen, dann:

```
python tools/data/make_heim_elements.py
python tools/blender/build_models.py heim_elements --import
python tools/i18n/extract_texts.py
```

Eine neue Form braucht zusätzlich eine Funktion in `tools/blender/lib/heim_shapes.py`.

## Technik

| Teil | Datei (`scripts/building/home/`) |
|---|---|
| Anfragen, Bezahlen, Rechte (Server) | `home_service.gd` |
| Regeln für Bauland und Bauteile | `home_rules.gd` |
| Grundstück (Rasen, Grube, Schild) / Bauteil | `home_plot.gd` / `home_piece.gd` |
| Raster und Steckplätze / Räume erkennen | `home_grid.gd` / `home_rooms.gd` |
| Elemente, Räume, Bücher laden | `home_catalog.gd` |
| Vorschau / Fenster | `home_placer.gd` / `scripts/ui/home_panel.gd`, `book_panel.gd` |

Grundstück und Bauteile sind normale Gebäude in `world.json`; Koop und Speichern laufen über dieselben Wege wie bei der Sitzbank. Das
Gelände kennt Grundstücke als `TerrainLot`: Der `WorldStreamer` baut nur die betroffenen Zonen im Hintergrund neu.

**Tests:** `tests/unit/test_home_data.gd` (auch: in allen 92 Dörfern haben mindestens 2 Pfadiheime und 4 Eigenheime Platz),
`tests/integration/test_homes.gd`, Bilder mit `--nur=bauheim`.

## Noch offen

- Die Baukosten sind geschätzt und noch nicht im Spieltest gemessen.
- Freigabe fürs Mithelfen am Eigenheim.
