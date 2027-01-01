# Streiche

An Haustüren klingeln und wegrennen, Zahnpasta auf die Klinke, eine Kuhglocke an den Rücken der Freundin: harmlose Streiche mit Herzklopfen.
Nichts geht kaputt, niemand verliert etwas. Entscheid: E-174.

Ausprobieren: [Testwelt](../tutorials/testwelt.md) → «Streiche». Man steht vor einer Haustür und hat Tannzapfen dabei.

## An einer Haustür

Zur Tür gehen, benutzen (E), Streich aussuchen. Nach ein paar Sekunden kommt jemand heraus und schaut sich um.

| Streich | Braucht | Dauer an der Tür | Jemand kommt nach | Gutmachen |
|---|---|---|---|---|
| Klingeln und wegrennen | nichts | sofort | 2,5 bis 4 s | sich entschuldigen |
| Zahnpasta auf die Klinke | nichts | 3 s | 4 bis 8 s | Klinke putzen |
| Tannzapfen vor die Tür | 6 Tannzapfen | 2 s | 3 bis 5 s | zusammenwischen |

So kann es ausgehen:

- **Entwischt:** Man war weit weg, oder die Verfolgung hat nicht geklappt. 15 XP, und der Streich zählt als geglückt.
- **Meisterstreich:** Man versteckt sich höchstens 14 m von der Tür entfernt und wird nicht gesehen. Gleich viele XP, zählt zusätzlich als Meisterstreich.
- **Erwischt:** Auch das gibt 15 XP. Vor dem nächsten Streich geht man aber zur Tür zurück und macht es wieder gut. Nach 5 Minuten ist es vergessen.

Wird man gesehen, ruft die Person zuerst und rennt dann los. In den ersten 5 Sekunden ist sie etwas schneller als man selbst, danach geht ihr die Puste
aus. Ecken, Hecken und Wald helfen: Sieht sie einen 3 Sekunden lang nicht, gibt sie auf.

Jedes Haus hat danach 3 Minuten Ruhe. Mehrere Streiche hintereinander geben wie jede Wiederholung immer weniger XP.

**Wo:** in Lindwil an vier Wohnhäusern, dazu an den Wohnhäusern der Dörfer, Weiler und Alpen im offenen Land. Läden, das Gasthaus, das Altersheim und das Haus
von Tante Vreni in Lindwil haben keine Streich-Tür.

## In der eigenen Gruppe

Von hinten anschleichen (höchstens 3 m), das Gruppenfenster öffnen und bei der Person «Streich …» wählen:

- **Kuhglocke an den Rücken hängen:** bimmelt bei jedem Schritt.
- **Zettel an den Rücken kleben:** einer von acht festen Sprüchen, zum Beispiel «Bitte winken!».
- **Schnauz ankleben.**

Nach 25 Sekunden merkt die Person, dass etwas nicht stimmt. Im Gruppenfenster kann sie nachsehen, es abnehmen und erfährt, von wem es war. Sonst fällt es nach
3 Minuten von selbst ab. Danach hat sie 5 Minuten Ruhe.

**Wer das nicht will,** schaltet im Gruppenfenster «Meine Gruppe darf mir Streiche spielen» aus. Was gerade an einem hängt, ist dann sofort weg. Blockierte
können einem nie einen Streich spielen.

## Werte ändern

| Datei | Was |
|---|---|
| `data/balancing/pranks.tres` | Tempo, Blickfeld und Ausdauer der Bewohner, XP, Ruhezeiten, wer herauskommt und was sie sagen |
| `data/pranks/*.tres` | je Datei ein Streich: Name, Dauer, Gegenstände, Geräusch, Zettelsprüche |
| `data/prank_residents/*.tres` | Nachbarin und Hauswart; die anderen Bewohner stehen in `data/npcs/` |

- **Zu schwierig?** `fresh_seconds` oder `sight_distance` kleiner, `shout_seconds` grösser. Die Spielfigur rennt 7 m/s.
- **Neuer Streich:** eine Datei in `data/pranks/` kopieren und `id` ändern. `target` sagt, ob er für Haustüren (0) oder Mitspielende (1) ist. Die Sache (`prop`) ist für
  Haustüren ab der Schwelle gebaut (−Z vom Haus weg), für Figuren ab den Füssen einer stehenden Figur. Danach `python tools/i18n/extract_texts.py`.
- **Neue Streich-Tür:** `scenes/pranks/prank_door.tscn` unter das Haus hängen, am Boden vor die Mitte der Tür. Im offenen Land genügen `is_home`, `door_x` und `door_step`
  beim Haus in `data/world/wildland.tres`. Die Zonen in Lindwil schreibt `tools/world/make_world.py` (`HOMES`).

## Aufbau

| Datei | Aufgabe |
|---|---|
| `scripts/pranks/prank_service.gd` | Server: wer darf was, Schulden, Ruhezeiten, was an wem hängt → `Server.pranks` |
| `scripts/pranks/prank_resident.gd` | Server: wer herauskommt, schaut, rennt und wieder hineingeht. Gleiche Grundlage wie im [Fangtest](fangtest.md) (`ChaseFigure`) |
| `scripts/pranks/prank_world.gd` | Zeigt die Bewohner bei allen und hängt die Scherze an die Figuren |
| `scripts/pranks/prank_door.gd`, `prank_wear.gd` | Haustür mit dem, was daran klebt; Scherz an einer Figur |
| `scripts/ui/prank_panel.gd`, `group_panel.gd` | Fenster an der Tür, Liste im Gruppenfenster |

Der Server rechnet Blick, Verfolgung und Ausgang; die anderen Programme zeigen nur die Figur. Im Spielstand steht einzig, ob man Streiche erlaubt. Laufende
Streiche sind nach einem Neustart weg. Beim Abenteuer vom Gastgeber wegrennen, bis das Haus nicht mehr geladen ist, zählt als entwischt.

Modelle: `tools/blender/props/make_pranks.py`. Geräusche: `doorbell`, `toothpaste`, `cone_spill`.

Tests: `tests/integration/test_pranks.gd`, dazu je einer in `test_villages.gd` (offenes Land) und `test_pure_server.gd` (Server ohne Bild) und die Netzwerk-Probe
`tests/network/two_instances.ps1`. Ansehen: Bildertour mit `--nur=streiche`.
