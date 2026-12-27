# Orientierung: Minikarte und Wegweiser zum nächsten Dorf

Unten rechts liegt eine runde Minikarte. Mit **N** zeigt sie den Weg zum nächsten Dorf. Entscheid: E-064.

## Bedienung

| Aktion | Tastatur/Maus | Gamepad | Eingabebelegung |
|---|---|---|---|
| Nächstes Dorf zeigen (ein/aus) | N, Haus-Knopf an der Minikarte oder «Nächstes Dorf zeigen» auf der Karte (M) | rechten Stick drücken | `next_village` |
| Minikarte ein- und ausblenden | H (auch im Fenster «Grafik») | – | `toggle_minimap` |
| Umsehen, ohne zu gehen (freier Mauszeiger) | V, rechte Maustaste dreht die Kamera | – | `toggle_free_look` |
| Vollbild ein- und ausschalten | F11 oder Alt+Enter (auch im Fenster «Grafik») | – | `toggle_fullscreen` |
| Minikarte näher / weiter | Bild hoch / Bild runter (beim Bauen: Geschoss wechseln), Num + / −, Knöpfe + und − | – | `minimap_zoom_in`, `minimap_zoom_out` |

- Fünf Zoomstufen: 45, 90, 180, 360 und 720 m vom Mittelpunkt bis zum Rand. Norden ist immer oben.
- Der Wegweiser erscheint orange an vier Stellen: als Zeichen in der Welt, auf dem Kompassband, am Rand der Minikarte und auf der
  grossen Karte. Unter der Minikarte stehen Name, Entfernung und Richtung.
- Dörfer, in denen man noch nie war, heissen «Unbekanntes Dorf». Steht man in einem Dorf, zeigt der Wegweiser das nächste andere.
- Die Minikarte zeigt Aufgabenziele mit denselben Regeln wie die grosse Karte. Bei Kompass-Rätseln bleibt das Ziel darum verborgen.

## Aufbau

| Datei | Aufgabe |
|---|---|
| `scripts/ui/minimap.gd` | Zeichnet die Minikarte neu, wenn sich die Figur darauf sichtbar bewegt hat, sonst fünfmal pro Sekunde (`REDRAW_SECONDS`); das Kartenbild rechnet ein Hintergrund-Thread |
| `scripts/map/village_guide.gd` | Sucht das nächste Dorf und zeigt es an |
| `data/map/minimap.tres` (`MinimapConfig`) | Alle Werte |

Beides ist reine Anzeige, der Server weiss nichts davon.

## Werte ändern (`data/map/minimap.tres`)

| Ich möchte … | Feld |
|---|---|
| eine grössere Minikarte | `size` |
| andere Zoomstufen | `radii`, `start_zoom` |
| ein schärferes Bild | `resolution` (rechnet länger) |
| weiter suchen | `search_distance` |
| dass der Pfeil später umspringt | `switch_margin` |
| ein Dorf von Hand eintragen | `fixed_villages` |

Test: `tests/integration/test_minimap.gd`.
