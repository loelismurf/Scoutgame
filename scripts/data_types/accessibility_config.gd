# Werte zur Barrierefreiheit: Schriftgrössen und was «Entspannte Minispiele» ändert. Datei: data/balancing/accessibility.tres.
class_name AccessibilityConfig
extends Resource

## Auswahl für die Grösse von Schrift und Fenstern (1 = normal).
@export var text_sizes: Array[float] = [1.0]

@export_group("Entspannte Minispiele")
## Angeln: Spannung ändert sich langsamer (Faktor).
@export var fish_speed: float = 1.0
## Angeln: guter Bereich der Spannung und so viel länger wartet der Biss (Faktor).
@export var fish_good_tension: Vector2 = Vector2(0.3, 0.8)
@export var bite_time: float = 1.0
## Lieder: Tempo und grösseres Zeitfenster (Faktoren).
@export var song_speed: float = 1.0
@export var song_window: float = 1.0
## Bogen: Zittern und ruhige Zeit (Faktoren).
@export var bow_sway: float = 1.0
@export var bow_steady: float = 1.0
## Fällen und Sägen: Tempo und grösseres Zielfeld (Faktoren).
@export var work_speed: float = 1.0
@export var work_width: float = 1.0
## Feuer: Glut ändert sich langsamer (Faktor), guter Bereich.
@export var fire_speed: float = 1.0
@export var fire_good_glow: Vector2 = Vector2(0.45, 0.8)
