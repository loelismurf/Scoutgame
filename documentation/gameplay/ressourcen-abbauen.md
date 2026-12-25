# Ressourcen abbauen: Bäume fällen und Steine abklopfen

Stand: 2026-12-21, Entscheid [E-047](../architecture/entscheidungen.md). Vorbild ist das frühe Minecraft: hingehen,
draufhauen, Material bekommen. Von Hand geht alles, mit Werkzeug geht es schneller.

## So spielt es sich

**Baum:** [E] gedrückt halten. Nach dem letzten Schlag fällt der Baum von dir weg um und gibt etwas Holz. Der Stamm
bleibt liegen und lässt sich weiter zerlegen, das gibt den grössten Teil des Holzes. Übrig bleibt ein Strunk.
Nach einer Weile wächst dort ein kleiner Baum, der in vier Grössen wieder ausgewachsen ist.

**Stein:** [E] gedrückt halten, bis er zerfällt. Nach 10 Minuten ist er wieder da.

| | Ertrag | Schläge von Hand | mit Werkzeug | kommt wieder |
|---|---|---|---|---|
| Baum fällen | 1 Holz | 16 | 8 (Beil) | siehe unten |
| Stamm zerlegen | 3 Holz | 12 | 6 (Beil oder Säge) | – |
| Feldstein abklopfen | 2 Steine | 12 | 6 (Pickel) | nach 10 Min. |
| Totholz zerlegen (Sammelstelle) | 2 Holz | 6 | 3 | nach 5 Min. |
| Steinhaufen abklopfen (Sammelstelle) | 2 Steine | 8 | 4 | nach 5 Min. |

Ein Schlag dauert 0,7 Sekunden. **Beil** und **Pickel** stellt man an der Werkbank her (je 2 Holz und 3 Steine, ab Handwerk Stufe 2).
Werkzeug nützt sich nicht ab. Beeren und Brennnesseln pflückt man weiterhin mit einem Griff.

### Wachstum

| Zeit nach dem Fällen | Grösse | Ertrag |
|---|---|---|
| 0–5 Min. | Strunk (oder liegen gelassener Stamm) | – |
| ab 5 Min. | 1: 20 % | nichts |
| ab 10 Min. | 2: 45 % | rund ein Drittel |
| ab 15 Min. | 3: 70 % | rund zwei Drittel |
| ab 20 Min. | 4: ausgewachsen | voll |

Unter Gebäuden und Figuren wächst nichts nach. Das Spiel versucht es jede Minute wieder.

## Werte ändern

| Was | Wo |
|---|---|
| Ertrag, Schläge, Werkzeug, Zeiten, Wachstumsgrössen | `data/harvest/baum.tres`, `data/harvest/feldstein.tres` |
| Totholz und Steinhaufen | `data/gathering/totholz.tres`, `steinhaufen.tres` |
| Tempo der Schläge | `hit_interval_seconds` in `data/balancing/rules.tres` |
| Kosten von Beil und Pickel | `data/recipes/beil.tres`, `pickel.tres` |
| Welche Pflanzen abbaubar sind | Feld `harvest` der Pflanzenschicht in `data/world/tannental.tres` |

Eine neue Ressource braucht keinen Code: Datei in `data/harvest/` anlegen und bei der Pflanzenschicht eintragen.
Ohne `fallen_step` fällt nichts um (wie beim Stein), ohne `growth` steht das Objekt sofort wieder ganz da.

## So funktioniert es

```
[E] halten → HarvestField zeigt den nächsten Baum als Ziel → Client.harvest(Kennung)
  → Server.request_harvest prüft: nah genug? Platz im Rucksack? nicht zu schnell?
      → HarvestField.hit zählt die Schläge → fertig: Material in den Rucksack, neue Phase
          → WorldSync schickt die Phase an alle → dort fällt der Baum ebenfalls
```

| Datei | Aufgabe |
|---|---|
| `scripts/data_types/harvest_data.gd`, `harvest_step.gd`, `growth_stage.gd` | Die einstellbaren Werte |
| `scripts/world/harvest/harvest_field.gd` | Zustand aller Bäume und Steine, Schläge, Nachwachsen, Fallen |
| `scripts/world/harvest/harvest_spot.gd` | Ein geladener Baum oder Stein: Zeichnung und Kollision |
| `scripts/multiplayer/server.gd` (`request_harvest`) | Prüfung und Ertrag |

Die Landschaft wird auf jedem Rechner gleich berechnet. Deshalb hat jeder Baum eine feste Kennung aus Pflanzenschicht
und Rasterzelle, und es genügt, die **Abweichungen** zu merken (`harvested` in `world.json`). Ein unberührter Wald
braucht keinen Speicherplatz. **Achtung:** Wer in `tannental.tres` den `seed` oder den Abstand einer Baumschicht
ändert, verschiebt die Bäume. Gefällte Stellen in alten Spielständen passen dann nicht mehr.

## Bekannte Grenzen

- Bäume und Steine teilen sich alle Spieler, wie die Sammelstellen. Die eigenen Sammelpunkte pro Spieler aus dem
  Konzept gibt es noch nicht.
- Holz kommt schneller herein als im [Konzept 7](../konzept/07-belohnung-fortschritt-ressourcen.md) vorgesehen:
  gerechnet rund 10 pro Minute von Hand und 17 mit Beil statt 6. Ob das passt, zeigt der Spieltest.
- Bretter und Zeltpflöcke lassen sich nicht mehr verkaufen, sonst gäbe es unbegrenzt Batzen aus dem Wald.
- Geräusche und Schlagbewegung: siehe [Geräusche](geraeusche.md).

## Tests

`tests/integration/test_harvest.gd` (Fällen, Zerlegen, Wachsen, Speichern, Schummeln), `test_game_data.gd` (Daten
vollständig), `tests/network/two_instances.ps1` (Stein über das Netz abklopfen). Ansehen: Bildertour mit
`-- --nur=abbauen`. Im Spieltest-Modus lässt F9 alles sofort nachwachsen.
