# Die Hängebrücke über die Tannbachschlucht: ein Bau des ganzen Tals (BuildProject mit Etappen aus data/buildings/haengebruecke.tres).
# Der Ursprung liegt am westlichen Brückentor. Solange die erste Etappe fehlt, hängt dort noch die alte Ruine («Vorher»).
# Seile und Bretter legt das Skript zwischen den beiden Ufern aus; so passt die Brücke genau ins Gelände.
class_name SuspensionBridge
extends BuildProject

const SECTION_MODEL: PackedScene = preload("res://assets/models/buildings/suspension_bridge_section.glb")
const ROPES_MODEL: PackedScene = preload("res://assets/models/buildings/suspension_bridge_ropes.glb")

## So weit vor dem Tor beginnt die Rampe.
const RAMP_LENGTH: float = 0.9

## Abstand der beiden Brückentore in Metern (nach Osten, +x).
@export var span: float = 19.6
## So viele Meter hängt die Brücke in der Mitte durch.
@export var sag: float = 0.5
## Wo die Ruine in der Welt steht (Ursprung des Modells, GORGE_ORIGIN in tools/world/terrain_shape.py).
@export var ruins_origin: Vector3 = Vector3.ZERO
## So hoch liegt das erste Brett über dem Boden, und so weit ist es vom Tor weg.
@export var step_height: float = 0.35
@export var post_gap: float = 0.6

@onready var _ropes: Node3D = $Seile
@onready var _planks: StaticBody3D = $Bretter


func _ready() -> void:
	($Vorher as Node3D).global_position = ruins_origin
	_lay_out()
	super()


func refresh() -> void:
	super()
	if not is_node_ready() or get_building() == null:
		return
	var finished: int = 99 if is_done() else int(get_project().get("stage", 0))
	_set_present($Vorher as Node3D, finished == 0)
	_set_present(_ropes, finished == 2)  # danach sind die Seile Teil der Bretter-Stücke


## Der Punkt am anderen Ufer, wo man die Brücke verlässt (Welt-Koordinaten).
func far_end() -> Vector3:
	return ($Pfosten/Ost as Node3D).global_position


func _lay_out() -> void:
	var east: Node3D = $Pfosten/Ost
	east.position = Vector3(span, 0.0, 0.0)
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	if world != null:
		east.global_position = world.ground_position(east.global_position)
	var start := Vector3(post_gap, step_height, 0.0)
	var end := east.position + Vector3(-post_gap, step_height, 0.0)
	var length: float = start.distance_to(end)
	_lay(_ropes, ROPES_MODEL, start, end, maxi(roundi(length / RopeBridge.ROPES_LENGTH), 2))
	var points: Array[Vector3] = _lay(_planks, SECTION_MODEL, start, end, maxi(roundi(length / RopeBridge.PLANK_GAP), 2))
	for index: int in points.size() - 1:
		_add_floor(points[index], points[index + 1])
	_add_ramp(Vector3(-RAMP_LENGTH, -0.05, 0.0), start)     # vom Boden auf das erste Brett und wieder hinunter
	_add_ramp(end, east.position + Vector3(RAMP_LENGTH, -0.05, 0.0))


# Legt «count» Stücke in einem Bogen von start nach end. Gibt die Punkte dazwischen zurück.
func _lay(parent: Node3D, model: PackedScene, start: Vector3, end: Vector3, count: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for index: int in count + 1:
		var share: float = float(index) / count
		points.append(start.lerp(end, share) + Vector3.DOWN * sag * 4.0 * share * (1.0 - share))
	var scene: Node = model.instantiate()
	var mesh: Mesh = (scene.get_node("Model") as MeshInstance3D).mesh
	scene.free()
	var pieces := MultiMesh.new()
	pieces.transform_format = MultiMesh.TRANSFORM_3D
	pieces.mesh = mesh
	pieces.instance_count = count
	for index: int in count:
		var along: Vector3 = points[index + 1] - points[index]
		var stretch: float = along.length() / mesh.get_aabb().size.x
		var turn := Basis(Vector3.BACK, atan2(along.y, along.x))
		pieces.set_instance_transform(index, Transform3D(turn.scaled_local(Vector3(maxf(stretch, 0.96), 1.0, 1.0)), (points[index] + points[index + 1]) * 0.5))
	var instance := MultiMeshInstance3D.new()
	instance.name = "Stuecke"
	instance.multimesh = pieces
	parent.add_child(instance)
	return points


# Schräges Brett vom Boden zum ersten Stück der Brücke.
func _add_ramp(from: Vector3, to: Vector3) -> void:
	var board := PaletteMesh.new()
	var box := BoxMesh.new()
	box.size = Vector3(from.distance_to(to), 0.06, 1.15)
	board.mesh = box
	board.swatch = &"holz_dunkel"
	board.transform = Transform3D(Basis(Vector3.BACK, atan2(to.y - from.y, to.x - from.x)), (from + to) * 0.5)
	_planks.add_child(board)
	_add_floor(from, to)


# Begehbar: ein flaches Stück zwischen zwei Punkten, dazu links und rechts ein unsichtbares Geländer.
func _add_floor(from: Vector3, to: Vector3) -> void:
	var tilt: float = atan2(to.y - from.y, to.x - from.x)
	var length: float = from.distance_to(to)
	for part: Array in [[Vector3(0, -0.02, 0), Vector3(length + 0.06, 0.1, 1.3)], [Vector3(0, 0.55, 0.7), Vector3(length, 1.1, 0.08)], [Vector3(0, 0.55, -0.7), Vector3(length, 1.1, 0.08)]]:
		var piece := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[1]
		piece.shape = box
		piece.transform = Transform3D(Basis(Vector3.BACK, tilt), (from + to) * 0.5) * Transform3D(Basis(), part[0])
		_planks.add_child(piece)
