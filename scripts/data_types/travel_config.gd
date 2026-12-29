# Werte für die Reisebefehle im Chat (/haus, /lindwil, /besuch, /zurück), TravelService. Datei: data/balancing/travel.tres.
class_name TravelConfig
extends Resource

## Erst nach dieser Aufgabe, damit man den ersten Weg selbst geht (leer = sofort).
@export var after_quest: String = "main_1_1"
## So lange wartet man zwischen zwei Reisen.
@export_range(0.0, 600.0, 5.0, "suffix:s") var pause_seconds: float = 60.0
## Reist man aus mindestens dieser Entfernung ab, merkt sich das Spiel die Stelle für «/zurück».
@export_range(100.0, 10000.0, 100.0, "suffix:m") var way_back_distance: float = 800.0
## So weit neben der besuchten Person kommt man an.
@export_range(0.5, 5.0, 0.1, "suffix:m") var visit_distance: float = 1.4
## So weit vor dem eigenen Gartentor kommt man an.
@export_range(0.5, 5.0, 0.1, "suffix:m") var gate_distance: float = 1.5

@export_group("Orte (x = Osten, y = Süden, Blickrichtung in Grad)")
## Dorfplatz von Lindwil.
@export var village_place: Vector2 = Vector2.ZERO
@export var village_yaw: float = 0.0
## Tante Vrenis Haus: Hier wohnt man, bis man ein eigenes Haus hat.
@export var first_home_place: Vector2 = Vector2.ZERO
@export var first_home_yaw: float = 0.0
