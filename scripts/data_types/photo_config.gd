# Werte für den Fotomodus. Datei: data/balancing/photo.tres.
class_name PhotoConfig
extends Resource

@export_group("Kamera")
## So weit darf sich die Kamera von der Figur entfernen (Meter).
@export var reach: float = 0.0
@export var move_speed: float = 0.0
## Bildwinkel in Grad: kleinster (Tele) und grösster (Weitwinkel).
@export var min_fov: float = 20.0
@export var max_fov: float = 80.0
@export var fov_step: float = 4.0
## Tiefer als so über dem Boden geht die Kamera nicht (Meter).
@export var ground_gap: float = 0.25

@export_group("Tiere erkennen")
## Weiter weg zählt ein Tier nicht (Meter).
@export var animal_distance: float = 0.0
## So gross muss es im Bild sein (Anteil der Bildhöhe).
@export_range(0.0, 1.0, 0.01) var animal_min_size: float = 0.05
## Am Bildrand zählt es nicht (Anteil des Bildes auf jeder Seite).
@export_range(0.0, 0.4, 0.01) var edge: float = 0.05

@export_group("Belohnung und Album")
## Erfahrung für das erste Bild einer Tierart.
@export var first_photo_xp: int = 0
## So viele Bilder passen ins Album.
@export var album_size: int = 100
