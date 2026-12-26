# Werte fürs Kanufahren: Miete, Tempo, Rundkurs. Datei: data/balancing/boats.tres.
class_name BoatConfig
extends Resource

@export_group("Miete")
@export var rent_price: int = 0
## So nah muss man beim Verleih stehen, um zu mieten (Meter).
@export var rent_reach: float = 6.0
## So nah am Verleih gibt man das Kanu beim Aussteigen zurück (Meter).
@export var return_reach: float = 12.0
## So nah muss man einem Kanu sein, um einzusteigen (Meter).
@export var board_reach: float = 4.0
## Ein leeres Kanu treibt nach so vielen Minuten zum Verleih zurück.
@export var idle_minutes: float = 10.0

@export_group("Fahren")
@export var speed: float = 0.0
@export var back_speed: float = 0.0
## Zu zweit geht es um so viel schneller.
@export var pair_factor: float = 1.0
@export var acceleration: float = 1.0
## Bremsen durch das Wasser (m/s²), wenn niemand paddelt.
@export var drag: float = 0.5
@export var turn_deg: float = 40.0
@export var turn_smoothing: float = 2.5
## Flacher als so (Meter) geht es nicht weiter.
@export var min_depth: float = 0.4

@export_group("Rundkurs")
## So nah muss man an einer Boje vorbei (Meter).
@export var buoy_radius: float = 6.0
@export var first_lap_xp: int = 0
