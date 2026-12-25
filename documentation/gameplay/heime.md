# Pfadiheime und Eigenheime

Stand: 2026-12-24. Entscheidung: [E-066](../architecture/entscheidungen.md). Übersicht über alle Bauorte: [Bauen](bauen.md).

## Kurz gesagt

- In **jedem Dorf im offenen Land** haben mehrere Pfadiheime und mehrere Eigenheime Platz (Obergrenze pro Dorf: 4 und 12).
- Es gibt **keine festen Bauplätze**, nur einen festen Platzbedarf: Pfadiheim 28 × 28 m, Eigenheim 16 × 16 m.
- Jede Abteilung kann **ein** Pfadiheim haben, jede Person **ein** Eigenheim. Umziehen geht jederzeit, alles kommt mit.
- Gebaut wird frei aus **558 Bauelementen** auf bis zu vier Geschossen: Keller, Erdgeschoss, Obergeschoss, Estrich.

Lindwil ist von Hand gebaut und hat kein Bauland. Das Falkennest ist das Übungsheim und Treffpunkt für alle ([Ausbildung](ausbildung-und-kurse.md)).

## Ablauf

1. **Platz suchen.** In ein Dorf gehen, Baumenü (B) → «Platz suchen». Die Vorschau zeigt das ganze Grundstück, grün oder rot mit
   Grund («Zu nah am Weg», «Hier ist es zu steil», «Zuerst roden» …). R dreht das Gartentor.
2. **Abstecken.** Der Boden wird eben, vom Gartentor entsteht ein Weg zur nächsten Strasse. Bäume und Steine auf der Fläche muss man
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

**Ausbaustufen:** Erdgeschoss → Obergeschoss → Keller → Estrich.

## Bauregeln

- Böden, Wände, Dächer und Treppen rasten in einem Raster von 2 m ein, Möbel stehen frei (0,25 m, Drehung in 15°).
- Ein Boden braucht eine Wand darunter oder einen Boden daneben, eine Wand einen Boden oder eine Wand, ein Dach eine Wand oder ein Dach.
- Über einer Treppe muss der Boden offen sein. Ein Kellerboden hebt die Grube von selbst aus.
- Vorschau und Server prüfen mit denselben Regeln (`HomeRules`).

## Räume

Ein Raum ist, was Wände und Türen umschliessen. Stehen die passenden Dinge darin, erkennt ihn das Spiel, meldet «Neuer Raum fertig» und
gibt beim ersten Mal Erfahrung. Es gibt 16 Raumarten, darunter Höck- und Sitzungszimmer, Verkleidungsraum, Essraum, Küche,
Bilderbuch-Ecke, Schlafraum, Bad, Werkstatt, Vorratskeller und Estrich.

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
| Abreissen | nie, nur umziehen | aufgeben, wenn es leer ist |

Abgebautes landet zu 100 % im Lager. Arbeiten am Pfadiheim stehen im Protokoll, Bau, Umzug und neue Räume in der Chronik. Auf dem Schild
steht der Name der Abteilung oder der Spielname, kein Freitext. Besuchen dürfen alle.

## Werte und Inhalte ändern

| Was | Wo |
|---|---|
| Heime pro Dorf, Abstände, Gefälle, Obergrenze Bauteile, Kosten der Ausbaustufen | `data/balancing/homes.tres` |
| Grösse und Kosten der Grundstücke | `data/buildings/grundstueck_*.tres` |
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
