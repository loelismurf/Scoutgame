# Eine Leiter zum Hinauf- und Hinunterklettern (z. B. am Baumhaus).
#
# Aufbau in der Szene (siehe scenes/buildings/baumhaus.tscn):
#   Leiter (dieses Skript)
#     ├ Weg/…      Marker3D-Punkte von unten nach oben; die Figur klettert von Punkt zu Punkt
#     ├ Unten      Interactable am Fuss der Leiter
#     └ Oben       Interactable oben auf der Plattform
#
# Geklettert wird in player.gd (climb_along); das Tempo steht in data/balancing/player.tres (climb_speed).
class_name Ladder
extends Node3D

@onready var _path: Node3D = $Weg
@onready var _bottom: Interactable = $Unten
@onready var _top: Interactable = $Oben


func _ready() -> void:
	_bottom.user_move = &""
	_top.user_move = &""
	_bottom.interacted.connect(_climb.bind(false))
	_top.interacted.connect(_climb.bind(true))


## Punkte der Leiter in der Welt, von unten nach oben (downwards = von oben nach unten).
func path_points(downwards: bool) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for marker: Node in _path.get_children():
		points.append((marker as Node3D).global_position)
	if downwards:
		points.reverse()
	return points


func _climb(user: Node3D, downwards: bool) -> void:
	if user is Player:
		(user as Player).climb_along(path_points(downwards))
