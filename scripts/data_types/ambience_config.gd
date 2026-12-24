# Werte für die Klänge der Umgebung (data/balancing/ambience.tres): wie laut Wind, Regen, Bach und See sind
# und wie oft ein Vogel ruft.
class_name AmbienceConfig
extends Resource

@export_group("Wind")
@export_range(0.0, 1.0, 0.05) var wind_in_valley: float = 0.25
@export_range(0.0, 1.0, 0.05) var wind_in_storm: float = 0.7
## Ab dieser Höhe weht es am stärksten.
@export_range(10.0, 300.0, 5.0, "suffix:m") var windy_height: float = 90.0

@export_group("Tiere")
## Pause zwischen zwei Vogelrufen im Wald (von – bis Sekunden). Auf offenem Land rufen sie seltener.
@export var bird_pause: Vector2 = Vector2(2.0, 8.0)
@export_range(1.0, 10.0, 0.5) var open_land_pause_factor: float = 2.0
## In der Morgen- und Abenddämmerung singen sie so viel öfter.
@export_range(1.0, 5.0, 0.1) var dawn_factor: float = 1.8
@export var owl_pause: Vector2 = Vector2(18.0, 50.0)
## Wie weit weg die Tiere rufen (von – bis Meter).
@export var bird_distance: Vector2 = Vector2(10.0, 34.0)
## Vogelart → wie oft im Verhältnis zu den anderen: im Wald und auf offenem Land.
@export var forest_birds: Dictionary[StringName, float] = {}
@export var open_land_birds: Dictionary[StringName, float] = {}
@export_range(0.0, 1.0, 0.05) var crickets: float = 0.6

@export_group("Wasser")
## So weit weg hört man Bach und Seeufer noch.
@export_range(5.0, 100.0, 1.0, "suffix:m") var water_search_distance: float = 32.0
