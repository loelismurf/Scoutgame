# Einstellungen der Touch-Steuerung. Datei: data/balancing/touch.tres.
# Grössen in Bildpunkten bei 720 Punkten Bildhöhe. Auf einem 6-Zoll-Handy sind das rund 11 Punkte pro Millimeter.
class_name TouchConfig
extends Resource

@export_group("Stick")
## Durchmesser des Rings und des Knopfs darin.
@export_range(100.0, 400.0, 5.0, "suffix:px") var stick_size: float = 200.0
@export_range(40.0, 200.0, 5.0, "suffix:px") var stick_tip_size: float = 90.0
## Der Stick erscheint dort, wo der Daumen aufsetzt. So gross ist dieses Feld unten links (Anteil des Bildschirms).
@export var stick_area: Vector2 = Vector2(0.36, 0.62)
## Kleinere Ausschläge zählen nicht (Anteil des Rings).
@export_range(0.0, 0.5, 0.01) var stick_deadzone: float = 0.12
## So weit muss der Daumen von der Mitte weg sein, damit die Figur rennt (1 = Rand des Rings).
@export_range(0.5, 3.0, 0.05) var run_from: float = 1.35
## Darunter geht sie wieder. Etwas kleiner als run_from, damit es an der Grenze nicht hin und her springt.
@export_range(0.5, 3.0, 0.05) var run_until: float = 1.15

@export_group("Kamera")
## Drehung pro Bildpunkt, den der Finger wischt.
@export_range(0.02, 1.0, 0.01, "suffix:°") var look_degrees_per_px: float = 0.22
## So viele Bildpunkte müssen sich zwei Finger nähern oder entfernen, damit die Kamera einen Meter weiter oder näher ist.
@export_range(10.0, 300.0, 5.0, "suffix:px") var zoom_px_per_meter: float = 70.0

@export_group("Knöpfe")
@export_range(60.0, 250.0, 2.0, "suffix:px") var interact_size: float = 132.0
@export_range(60.0, 250.0, 2.0, "suffix:px") var jump_size: float = 112.0
## Zusatzknöpfe: Abtauchen, Lampe, Pferd rufen, schneller und langsamer reiten …
@export_range(60.0, 250.0, 2.0, "suffix:px") var extra_size: float = 96.0
@export_range(60.0, 250.0, 2.0, "suffix:px") var menu_size: float = 84.0
## Abstand der Knöpfe zum Rand und untereinander.
@export_range(0.0, 100.0, 2.0, "suffix:px") var margin: float = 28.0
@export_range(0.0, 100.0, 2.0, "suffix:px") var gap: float = 18.0
@export var button_color: Color = Color(0.08, 0.1, 0.08, 0.5)
@export var pressed_color: Color = Color(0.29, 0.42, 0.22, 0.85)
@export var edge_color: Color = Color(1.0, 0.97, 0.88, 0.55)
## So blass ist «Benutzen», wenn gerade nichts in der Nähe ist.
@export_range(0.1, 1.0, 0.05) var idle_alpha: float = 0.45

@export_group("Menü und Fenster")
## Grösse eines Knopfs im aufgeklappten Menü und Abstand dazwischen.
@export var menu_entry_size: Vector2 = Vector2(178.0, 84.0)
@export_range(0.0, 60.0, 2.0, "suffix:px") var menu_gap: float = 12.0
## Knöpfe in Fenstern sind mit Touch höher: So viel Platz bleibt über und unter der Schrift (am PC 6).
@export_range(0.0, 40.0, 1.0, "suffix:px") var window_button_margin: float = 14.0
## So weit muss ein Finger wischen, bis ein Fenster rollt. Darunter gilt es als Tippen.
@export_range(0.0, 60.0, 1.0, "suffix:px") var scroll_deadzone: float = 14.0
## So viele Chatzeilen stehen oben links, solange der Chat zu ist.
@export_range(0, 8) var chat_lines: int = 3
## So viel vom Bildschirm bleibt über der Bildschirmtastatur sicher frei (Anteil der Höhe).
@export_range(0.2, 0.8, 0.05) var above_keyboard: float = 0.45
## Abstand zwischen Textfeld und Bildschirmtastatur.
@export_range(0.0, 60.0, 1.0, "suffix:px") var keyboard_gap: float = 12.0
## Handys sind klein: Bis zu dieser Höhe des Bildschirms (quer gehalten) beginnt das Spiel mit grösserer Schrift.
@export_range(40.0, 200.0, 5.0, "suffix:mm") var small_screen_mm: float = 90.0
@export_range(1.0, 1.5, 0.05) var small_screen_text: float = 1.3

@export_group("Minispiele")
## Bogen: So weit wandert das Visier auf der Scheibe pro Bildpunkt, den der Finger wischt.
@export_range(0.0005, 0.02, 0.0005, "suffix:m") var aim_meters_per_px: float = 0.004
## Höhe der Saiten am Lagerfeuer: vier Saiten (Einfach) und sechs Saiten (Mit Griffen).
@export_range(100.0, 500.0, 5.0, "suffix:px") var song_board_height: float = 260.0
@export_range(100.0, 500.0, 5.0, "suffix:px") var guitar_board_height: float = 310.0
## Knoten: So weit neben einem Punkt trifft der Finger noch (Radien des Punkts).
@export_range(1.0, 6.0, 0.1) var knot_reach: float = 3.0
## Morsen: Grösse eines Zeichens, das man antippt.
@export var morse_sign_size: Vector2 = Vector2(54.0, 60.0)

@export_group("Anzeigen")
## Grösse der Minikarte oben rechts, verglichen mit der Minikarte am PC.
@export_range(0.4, 1.5, 0.05) var minimap_scale: float = 0.75
## Abstand von Minikarte und Menü-Knopf zur Ecke.
@export_range(0.0, 100.0, 2.0, "suffix:px") var corner_margin: float = 12.0
