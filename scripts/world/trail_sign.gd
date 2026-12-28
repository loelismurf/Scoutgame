# Gelber Wegweiser: Für jedes Ziel ein Pfeil, der in die richtige Richtung zeigt, mit Name und Entfernung.
# Neue Ziele nur im Inspector eintragen – Richtung und Meter rechnet der Wegweiser selbst aus.
class_name TrailSign
extends Node3D

const ARM: PackedScene = preload("res://assets/models/places/trail_sign_arm.glb")
## Höhe des obersten Pfeils und Abstand zum nächsten (Meter).
const TOP: float = 2.24
const SPACING: float = 0.25
## Lage der Schrift auf der Tafel (Mitte der Tafel, siehe make_waymarks.py) und halbe Dicke.
const TEXT_CENTER: Vector3 = Vector3(0.51, 0.0, -0.105)
const TEXT_LIFT: float = 0.021

## Name des Ziels → Ort in der Welt (x, z). Die Reihenfolge bestimmt, welcher Pfeil oben sitzt.
@export var destinations: Dictionary[String, Vector2] = {}
## Dasselbe als Weg von hier aus. Dörfer im offenen Land setzen es selbst, sonst entsteht es aus destinations.
var ways: Dictionary[String, Vector2] = {}


func _ready() -> void:
	var here := Vector2(global_position.x, global_position.z)
	for place: String in destinations:
		ways[place] = WorldPosition.flat_scene_of(destinations[place]) - here
	var index: int = 0
	for place: String in ways:
		_add_arm(place, ways[place], TOP - index * SPACING)
		index += 1


## Richtung (Drehung um die Hochachse) von hier zu einem Ort; der Pfeil zeigt ungedreht nach +X.
static func yaw_towards(from: Vector2, to: Vector2) -> float:
	var way: Vector2 = to - from
	return atan2(-way.y, way.x)


func _add_arm(place: String, way: Vector2, height: float) -> void:
	var arm: Node3D = ARM.instantiate()
	add_child(arm)
	arm.position.y = height
	arm.global_rotation = Vector3(0.0, yaw_towards(Vector2.ZERO, way), 0.0)
	var meters: int = roundi(way.length() / 10.0) * 10
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = "%s  %d m" % [place, meters]
		label.position = TEXT_CENTER + Vector3(0, 0, side * TEXT_LIFT)
		label.rotation.y = 0.0 if side > 0.0 else PI
		label.pixel_size = 0.0022
		label.font_size = 40
		label.outline_size = 0
		label.modulate = Color(0.1, 0.08, 0.05)
		label.double_sided = false
		label.width = 350.0
		label.visibility_range_end = 30.0
		arm.add_child(label)
