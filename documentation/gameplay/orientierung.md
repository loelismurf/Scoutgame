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
- **Wegzeiger zu Aufgaben:** «240 m ▼» in der Farbe der Aufgabe, höchstens drei auf einmal, die Hauptgeschichte zuerst. Die Zahl springt in ruhigen
  Schritten (1, 5 oder 10 m) und liegt auf ganzen Bildpunkten, damit sie beim Rennen scharf bleibt. Unter 8 m verschwindet der Zeiger.
- **«!» über Leuten** heisst: Hier gibt es eine neue Aufgabe. Es steht beim Namen, einen Wegzeiger bekommen nur laufende Aufgaben.
- **Texte über Figuren** (Name, «!», Sprechblase) sieht man bis 22 m, was jemand gerade tut («backt Brot») bis 8 m, hinter Wänden gar nicht. Zum Vergleich:
  Vom Bahnhof, wo ein neues Abenteuer beginnt, sind es 20 m bis zu Herrn Gubler.
- **Schilder und Tafeln** zeigen ihre Schrift nur so weit weg, wie man sie lesen kann: Je grösser die Buchstaben, desto weiter (E-138).
- Dörfer, in denen man noch nie war, heissen «Unbekanntes Dorf». Steht man in einem Dorf, zeigt der Wegweiser das nächste andere.
- Die Minikarte zeigt Aufgabenziele mit denselben Regeln wie die grosse Karte. Bei Kompass-Rätseln bleibt das Ziel darum verborgen.

## Aufbau

| Datei | Aufgabe |
|---|---|
| `scripts/ui/minimap.gd` | Zeichnet die Minikarte neu, wenn sich die Figur darauf sichtbar bewegt hat, sonst fünfmal pro Sekunde (`REDRAW_SECONDS`); das Kartenbild rechnet ein Hintergrund-Thread |
| `scripts/ui/waypoint_layer.gd` | Zeichnet die Wegzeiger als 2D-Ebene unter dem HUD |
| `scripts/ui/figure_text.gd` | Merkt sich, was über einer Figur steht (Node `FigureText` in den Szenen der Figuren) |
| `scripts/ui/figure_text_layer.gd` | Zeichnet diese Texte als 2D-Ebene, prüft Entfernung und Wände |
| `scripts/world/world_label.gd` | Schrift auf Schildern und Tafeln (`WorldLabel` statt `Label3D`) mit Sichtweite nach Schriftgrösse |
| `scripts/quests/quest_markers.gd` | Weiss, welche Aufgabe wohin zeigt (`pointer_targets`) und wer ein «!» trägt (`offers`) |
| `scripts/map/village_guide.gd` | Sucht das nächste Dorf und zeigt es an |
| `data/map/minimap.tres` (`MinimapConfig`) | Werte für Minikarte und Wegzeiger |
| `data/balancing/world_text.tres` (`WorldTextConfig`) | Werte für Texte über Figuren und auf Schildern |

Alles ist reine Anzeige, der Server weiss nichts davon.

## Werte ändern (`data/map/minimap.tres`)

| Ich möchte … | Feld |
|---|---|
| eine grössere Minikarte | `size` |
| andere Zoomstufen | `radii`, `start_zoom` |
| ein schärferes Bild | `resolution` (rechnet länger) |
| weiter suchen | `search_distance` |
| mehr oder weniger Wegzeiger | `pointer_limit`, `pointer_hide_distance` |
| dass die Entfernung öfter wechselt | `pointer_seconds` |
| «!» auf der Minikarte von weiter weg sehen | `offer_map_distance` |
| dass der Pfeil später umspringt | `switch_margin` |
| ein Dorf von Hand eintragen | `fixed_villages` |

## Werte ändern (`data/balancing/world_text.tres`)

| Ich möchte … | Feld |
|---|---|
| Namen und «!» von weiter weg sehen | `figure_distance` |
| von weiter weg sehen, was jemand tut | `activity_distance` |
| grössere Schrift über Figuren | `name_size`, `activity_size`, `speech_size`, `offer_size` |
| schmalere Sprechblasen | `speech_width` |
| Schilder von weiter weg lesen | `sign_reach` (Meter Sichtweite pro Meter Schrifthöhe) |

Neue Schilder: in der Szene ein `Label3D` anlegen und ihm das Skript `world_label.gd` geben, im Code `WorldLabel.new()`.

Tests: `tests/integration/test_minimap.gd`, `tests/integration/test_figure_texts.gd`.
