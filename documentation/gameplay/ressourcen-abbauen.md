# Ressourcen abbauen: Bäume fällen und Steine ausgraben

Stand: 2026-12-28, Entscheide [E-047](../architecture/entscheidungen.md) und E-128. Grosse Bäume brauchen Beil oder Säge und etwas
Geschick, kleine bricht man von Hand ab. Je grösser der Baum, desto länger dauert es und desto mehr Holz gibt es.

## So spielt es sich

**Grosser Baum:** Vor den Baum stehen und [E] drücken. Ohne Beil oder Säge geht nichts, der Hinweis sagt, was fehlt. Wer beides hat,
wechselt mit [Q]; das Spiel merkt sich die Wahl.

- **Beil:** Ein Strich fährt auf einem Balken hin und her. [E] im grünen Feld ist ein voller Schlag, am gelben Rand zählt er weniger,
  daneben gar nicht. Nach jedem Schlag liegt das Feld woanders. Die Figur steht dabei breitbeinig.
- **Säge:** Die Säge geht hin und her. Beim **Ziehen** [E] halten, beim **Stossen** loslassen. Wer immer drückt, klemmt.

Dann fällt der Baum von dir weg um. Der Stamm bleibt liegen und wird auf dieselbe Art zerlegt, das gibt den grössten Teil des Holzes.
Übrig bleibt ein Strunk, dort wächst ein neuer Baum. Weggehen oder 8 Sekunden nichts tun legt das Werkzeug weg, der Fortschritt bleibt.

**Bäumchen:** [E] gedrückt halten. Mit jedem Ruck biegt sich das Stämmchen weiter, beim letzten bricht es auf Kniehöhe und kippt weg. Ein
gesplitterter Stummel bleibt. Das gilt auch für die jungen Tannen (Schicht «Jungwuchs»), in jedem Grafikprofil (E-152). Bäumchen stehen verstreut in den Wäldern, und auch
ein nachgewachsener Baum lässt sich in den ersten beiden Grössen von Hand holen.

**Stein:** [E] gedrückt halten, bis er zerfällt. Nach 10 Minuten ist er wieder da.

| | Ertrag | Schläge von Hand | mit Werkzeug | kommt wieder |
|---|---|---|---|---|
| Baum fällen | 1 Holz × Grösse | geht nicht | 6 × Grösse (Beil oder Säge) | siehe unten |
| Stamm zerlegen | 4 Holz × Grösse | geht nicht | 5 × Grösse (Beil oder Säge) | – |
| Dürren Baum fällen, dann zerlegen | 1 + 3 Holz × Grösse | geht nicht | 5 + 4 × Grösse (Beil oder Säge) | nach 40 Min. |
| Bäumchen abbrechen | 1 Holz | 3 | – | nach 15 Min. |
| Feldstein ausgraben | 2 Steine | 12 | 6 (Pickel) | nach 10 Min. |
| Totholz zerlegen (Sammelstelle) | 2 Holz | 6 | 3 | nach 5 Min. |
| Steinhaufen ausgraben (Sammelstelle) | 2 Steine | 8 | 4 | nach 5 Min. |

«Grösse» ist die Grösse des Baums im Quadrat (`size_power`): Ein Baum, der 1,2-mal so hoch ist wie üblich, braucht 1,44-mal so viele
Schläge und gibt 1,44-mal so viel Holz. Mindestens ein Holz gibt es immer.

### Werkzeugstufen

Beil, Säge und Pickel gibt es in drei Stufen. Die bessere entsteht an der Werkbank aus der vorherigen, im Rucksack trägt sie Sterne.
Benutzt wird immer das beste Werkzeug. Es nützt sich nicht ab.

| Stufe | Schlagkraft | Mehr Material | Handwerk | Zutaten ausser dem alten Werkzeug |
|---|---|---|---|---|
| Einfach (Beil, Pickel aus 2 Holz und 3 Steinen) | 1 | – | 2 | – |
| Gut (ein Stern) | 1,35 | 20 % | 3 | 4 Holz, 4 Steine, 4 Nägel |
| Meister (zwei Sterne) | 1,8 | 40 % | 5 | 6 Holz, 3 Harz, 1 Bergkristall |

Beeren und Brennnesseln pflückt man weiterhin mit einem Griff.

### Wachstum

| Zeit nach dem Fällen | Grösse | Ertrag |
|---|---|---|
| 0–5 Min. | Strunk (oder liegen gelassener Stamm) | – |
| ab 5 Min. | 1: 20 % | nichts (von Hand ausreissen) |
| ab 10 Min. | 2: 40 % | 1 Holz (von Hand abbrechen) |
| ab 15 Min. | 3: 70 % | rund zwei Drittel |
| ab 20 Min. | 4: ausgewachsen | voll |

**Bäume, die stehen bleiben:** Einzelne von Hand gesetzte Bäume (z. B. der Ahorn mit dem Baumhaus) lassen sich nicht fällen. [E] sagt, warum
(`scripts/interaction/kept_tree.gd`, Feld `message` in der Szene).

Unter Gebäuden und Figuren wächst nichts nach. Das Spiel versucht es jede Minute wieder.

## Werte ändern

| Was | Wo |
|---|---|
| Ertrag, Schläge, Werkzeug, Zeiten, Wachstumsgrössen | `data/harvest/baum.tres`, `jungbaum.tres`, `jungtanne.tres`, `feldstein.tres` |
| Wie weit sich ein Bäumchen biegt, wo es bricht, was stehen bleibt | `sway`, `snap_height`, `snapped_stump` im Arbeitsschritt von `jungbaum.tres` |
| Wie stark die Grösse zählt | `size_power` in `data/harvest/baum.tres` (0 = gar nicht) |
| Treffbalken und Sägerhythmus | `data/balancing/work_game.tres` |
| Leichter machen (Tempo, breiteres Feld) | `work_speed`, `work_width` in `data/balancing/accessibility.tres`, Schalter in den [Bedienungshilfen](bedienungshilfen.md) |
| Werkzeugstufen | `tools/data/make_tool_levels.py` (erzeugt Gegenstände und Rezepte) |
| Totholz und Steinhaufen | `data/gathering/totholz.tres`, `steinhaufen.tres` |
| Tempo der Schläge | `hit_interval_seconds` in `data/balancing/rules.tres` |
| Kosten von Beil und Pickel | `data/recipes/beil.tres`, `pickel.tres` |
| Welche Pflanzen abbaubar sind | Feld `harvest` der Pflanzenschicht in `data/world/tannental.tres` |

Eine neue Ressource braucht keinen Code: Datei in `data/harvest/` anlegen und bei der Pflanzenschicht eintragen.
Ohne `fallen_step` fällt nichts um (wie beim Stein), ohne `growth` steht das Objekt sofort wieder ganz da.

## So funktioniert es

```
[E] → HarvestField zeigt den nächsten Baum als Ziel → Player.work_on: mit Beil oder Säge beginnt das WorkGame, sonst schlägt die Figur
  → der Schlag sitzt → Client.harvest(Kennung, Güte, Werkzeug)
  → Server.request_harvest prüft: nah genug? Werkzeug im Rucksack? Platz? nicht zu schnell? Güte höchstens 1
      → HarvestField.hit zählt die Schläge → fertig: Material in den Rucksack, neue Phase
          → WorldSync schickt die Phase an alle → dort fällt der Baum ebenfalls
```

| Datei | Aufgabe |
|---|---|
| `scripts/data_types/harvest_data.gd`, `harvest_step.gd`, `growth_stage.gd` | Die einstellbaren Werte |
| `scripts/world/harvest/harvest_field.gd` | Zustand aller Bäume und Steine, Schläge, Nachwachsen, Fallen |
| `scripts/world/harvest/harvest_spot.gd` | Ein geladener Baum oder Stein: Zeichnung und Kollision |
| `scripts/world/harvest/work_game.gd` | Treffbalken und Sägerhythmus (läuft nur bei der eigenen Figur) |
| `scripts/ui/work_display.gd` | Balken und Hinweise dazu |
| `scripts/data_types/work_game_config.gd` | Die Werte dafür |
| `scripts/multiplayer/server.gd` (`request_harvest`) | Prüfung und Ertrag |

Die Landschaft wird auf jedem Rechner gleich berechnet. Deshalb hat jeder Baum eine feste Kennung aus Pflanzenschicht
und Rasterzelle, und es genügt, die **Abweichungen** zu merken (`harvested` in `world.json`). Ein unberührter Wald
braucht keinen Speicherplatz. **Achtung:** Wer in `tannental.tres` den `seed` oder den Abstand einer Baumschicht
ändert, verschiebt die Bäume. Gefällte Stellen in alten Spielständen passen dann nicht mehr.

## Bekannte Grenzen

- Bäume und Steine teilen sich alle Spieler, wie die Sammelstellen. Die eigenen Sammelpunkte pro Spieler aus dem
  Konzept gibt es noch nicht.
- Wie viel Holz pro Minute hereinkommt, hängt jetzt vom Treffen und von der Grösse ab. Ob das zu den Baukosten passt, zeigt der Spieltest.
- Die Güte eines Schlags meldet der Client. Schummeln bringt höchstens lauter Volltreffer, mehr lässt der Server nicht zu.
- Bretter und Zeltpflöcke lassen sich nicht mehr verkaufen, sonst gäbe es unbegrenzt Batzen aus dem Wald.
- Geräusche und Schlagbewegung: siehe [Geräusche](geraeusche.md).

## Tests

`tests/integration/test_harvest.gd` (Fällen, Zerlegen, Grösse, Werkzeugstufen, Treffspiel, Bäumchen, Wachsen, Speichern, Schummeln), `test_game_data.gd` (Daten
vollständig), `tests/network/two_instances.ps1` (Stein über das Netz ausgraben). Ansehen: Bildertour mit
`-- --nur=abbauen`. Im Spieltest-Modus lässt F9 alles sofort nachwachsen.
