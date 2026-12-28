# Ein Kanu auf dem Wasser: folgt der steuernden Figur, schaukelt und hält bis zu zwei Paddelnde (PaddlerFigure).
# Reine Darstellung. Einsteigen fragt den Server (Client.boat).
class_name Canoe
extends Node3D

const MODEL: PackedScene = preload("res://assets/models/vehicles/canoe.glb")
## Sitze im Modell (Höhe der Hüfte): hinten steuert man, vorne sitzt die zweite Person.
const SEATS: Array[Vector3] = [Vector3(0.0, 0.42, 1.18), Vector3(0.0, 0.42, -1.14)]
const DRAUGHT: float = 0.03
const BOB: float = 0.018
const REACH: float = 2.6
const LEAN_PER_TURN: float = 0.05

var boat_id: String = ""
## Fahrt durchs Wasser (m/s) und Drehung (Bogenmass/s), geglättet. Danach richten sich die Paddel.
var speed: float = 0.0
var turning: float = 0.0

var _driver: PlayerVisual
var _paddlers: Array[PaddlerFigure] = [null, null]
var _interactable: Interactable
var _hull: Node3D
var _time: float = randf() * 10.0


static func create(id: String) -> Canoe:
	var canoe := Canoe.new()
	canoe.boat_id = id
	canoe.name = "Kanu_" + id.left(8)
	return canoe


func _ready() -> void:
	process_physics_priority = 10  # nach den Figuren
	_hull = MODEL.instantiate()
	add_child(_hull)
	for body: Node in _hull.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = 0  # sonst stiesse es die eigene Figur weg
	_interactable = Interactable.new()
	_interactable.name = "Interactable"
	_interactable.position.y = 0.5
	_interactable.user_move = &""
	_interactable.prompt_text = tr("Ins Kanu steigen")
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = REACH
	_interactable.add_child(shape)
	_interactable.interacted.connect(func(_user: Node3D) -> void: Client.boat("board", [boat_id]))
	add_child(_interactable)


## entry: Eintrag aus Client.get_boat_world(); leer = das Kanu verschwindet.
func show_entry(entry: Dictionary, driver: PlayerVisual, passenger: PlayerVisual) -> void:
	_seat(0, driver)
	_seat(1, passenger)
	_driver = driver
	if entry.is_empty():
		return
	var place: WorldPosition = WorldPosition.from_list(entry["position"])
	if not global_position.is_finite() or global_position.distance_to(place.scene()) > 8.0 or driver == null:
		_follow(Transform3D(Basis(Vector3.UP, entry["yaw"]), place.scene()))
		reset_physics_interpolation()
	if driver == null:
		WorldPosition.pin(self, place)
	else:
		remove_meta(WorldPosition.PLACE_META)  # es fährt; wo es steht, sagt die Figur
	_interactable.enabled = entry["passenger"] == 0


func _seat(index: int, visual: PlayerVisual) -> void:
	var paddler: PaddlerFigure = _paddlers[index]
	if paddler != null and is_instance_valid(paddler):
		if paddler.visual == visual:
			return
		paddler.leave()
	_paddlers[index] = PaddlerFigure.seat(visual, self, index) if visual != null else null


func _physics_process(delta: float) -> void:
	_time += delta
	var before: Transform3D = global_transform
	if _driver != null and is_instance_valid(_driver) and _driver.is_inside_tree():
		_follow(Transform3D(Basis(Vector3.UP, _driver.global_rotation.y), _driver.global_position))
	var moved: Vector3 = global_position - before.origin
	if moved.length() < 3.0:
		var weight: float = 1.0 - exp(-5.0 * delta)
		speed = lerpf(speed, -moved.dot(global_basis.z) / delta, weight)
		turning = lerpf(turning, angle_difference(before.basis.get_euler().y, global_rotation.y) / delta, weight)
	_hull.position.y = -DRAUGHT + BOB * 0.5 * sin(_time * 1.3)
	_hull.rotation = Vector3(0.012 * sin(_time * 0.9), 0.0, 0.02 * sin(_time * 1.1) + turning * LEAN_PER_TURN)


func _follow(target: Transform3D) -> void:
	global_transform = target


## Lage des Rumpfs mit Schaukeln, für die Paddelnden.
func hull_transform() -> Transform3D:
	return global_transform * _hull.transform


func has_two() -> bool:
	return _paddlers[0] != null and _paddlers[1] != null
