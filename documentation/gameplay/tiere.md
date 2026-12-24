# Tiere

Kühe, Ziegen, Schafe, Schweine, Pferde, Hühner und Murmeltiere auf der Alp Sonnenegg, Katzen auf dem Hof und in Lindwil, Enten auf dem Birkensee, Rehe, Fuchs und Eichhörnchen
im Wald, Igel am Pfadiheim und im Dorf, Rotkehlchen an mehreren Orten, zwei Steinadler in der Luft und der Hund «Bläss» in Lindwil.

![Tiere](../grafik/tiere_ergebnis/tiere.jpg)

## Wie sie sich verhalten

- Sie wechseln zwischen **etwas tun** (fressen, schauen, ruhen, rufen) und **ein Stück gehen**, immer im Umkreis ihres Orts.
- **Scheue Tiere** flüchten. Wer stillsteht, darf auf die halbe Distanz heran: So lassen sich Rehe beobachten.
  Rotkehlchen fliegen weg, der Igel rollt sich ein.
- **Bläss** dreht sich zu dir und wedelt, wenn du näher kommst.
- **Streicheln:** Zahme Tiere (Feld `pet_text`) antworten, wenn man sie mit E streichelt.
- **Jungtiere:** Ferkel, Kälber und Fohlen sind dieselbe Art, nur kleiner (`animal_size` an der Herde).
- **Tageszeit:** Rehe (17–10 Uhr) und Fuchs (17–9 Uhr) sind in der Dämmerung und nachts unterwegs, Igel von 19 bis 7 Uhr.
  Tagsüber findet man sie nicht.
- Kühe, Ziegen, Schafe und Bläss sind ein Hindernis, durch kleine Tiere geht man hindurch.

## Aufbau

| Datei | Aufgabe |
|---|---|
| `data/animals/*.tres` (`AnimalData`) | Eine Tierart: Modell, Tempo, Beschäftigungen, Scheu, Tageszeit |
| `scripts/world/animals/animal_herd.gd` | Ort in der Welt: welche Art, wie viele, wie weit sie streifen |
| `scripts/world/animals/animal.gd` | Ein Tier: Beschäftigung, Weg suchen, flüchten, fliegen, streicheln |
| `scripts/world/animals/animal_stand.gd` | Ein Tier, das an seinem Platz steht (Kuh zum Melken, Pferd Nero) |

Die Orte liegen in `scenes/world/tannental.tscn` unter `Tiere`. Tiere entstehen erst, wenn du in die Nähe kommst
(`appear_distance`), und verschwinden, wenn du weit weg bist.

**Mehrspieler:** Tiere sind Teil der Landschaft wie Wind und Wolken (E-053). Jedes Programm bewegt seine eigenen, darum
sieht dein Mitspieler das Reh vielleicht an einer anderen Stelle.

## Werte ändern

| Ich möchte … | Feld in `data/animals/*.tres` |
|---|---|
| dass man näher herankommt | `shy_distance` kleiner (0 = zahm) |
| dass ein Tier mehr liegt oder frisst | `pastimes`: Gewicht von `rest` oder `eat` |
| dass es öfter ruft | `call_chance` |
| dass es zu anderen Zeiten kommt | `from_hour`, `to_hour` |
| mehr Kühe oder ein neuer Ort | Knoten unter `Tiere` in der Welt: `count`, `radius`, Position |

## Noch offen

- **Töne** (Muhen, Bellen, Vogelstimmen): Die Bewegung `call` ist da, es fehlen Tondateien.
- **Aufgaben:** Naturkunde-Album und Fotografieren aus dem Konzept. Aufgaben auf dem Hof gibt es: [Bauernhof](bauernhof.md).
