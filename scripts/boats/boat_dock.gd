# Ein Kanu-Verleih am See: Schild, Mietstelle und die Bojen des Rundkurses. Steht in scenes/world/tannental.tscn (Interactables).
# Orte sind Welt-Koordinaten (x, z). Preis und Tempo: data/balancing/boats.tres.
class_name BoatDock
extends Node3D

const GROUP: StringName = &"boat_docks"
const REACH: float = 2.4
## Farbe allein sagt nie, wohin es geht: Die nächste Boje trägt zusätzlich eine Fahne.
const BUOY_SWATCH: StringName = &"markierung_weiss"
const NEXT_SWATCH: StringName = &"stoff_orange"

@export var dock_id: String = ""
@export var lake_name: String = ""
## Hier liegt das Kanu nach dem Mieten, und in diese Richtung schaut es (Grad).
@export var launch: Vector2 = Vector2.ZERO
@export var launch_degrees: float = 0.0
## Hier steigt man aus: x und z auf dem Steg, y = Höhe über dem Wasser.
@export var step_off: Vector3 = Vector3.ZERO
## Bojen des Rundkurses, der Reihe nach.
@export var course: PackedVector2Array = PackedVector2Array()

var _buoys: Array[Node3D] = []


static func find(tree: SceneTree, id: String) -> BoatDock:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as BoatDock).dock_id == id:
			return node as BoatDock
	return null


func _ready() -> void:
	add_to_group(GROUP)
	var sign_board := PlaceNameSign.new()
	sign_board.text = tr("Kanu-Verleih %s") % tr(lake_name)
	add_child(sign_board)
	var interactable := Interactable.new()
	interactable.name = "Interactable"
	interactable.position.y = 1.0
	interactable.prompt_text = tr("Kanu mieten (%d Batzen)") % GameData.boats.rent_price
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = REACH
	interactable.add_child(shape)
	interactable.interacted.connect(func(_user: Node3D) -> void: Client.boat("rent", [dock_id]))
	add_child(interactable)
	Client.boat_world_changed.connect(_mark_next)
	_place_buoys.call_deferred()


func launch_position() -> Vector3:
	return WorldPosition.scene_of(Vector3(launch.x, _water_level(), launch.y))


func launch_yaw() -> float:
	return deg_to_rad(launch_degrees)


func step_off_position() -> Vector3:
	return WorldPosition.scene_of(Vector3(step_off.x, _water_level() + step_off.y, step_off.z))


func _water_level() -> float:
	var world: GameWorld = GameWorld.of(self)
	var level: float = world.water_level_at(WorldPosition.scene_of(Vector3(launch.x, 0.0, launch.y))) if world != null else -INF
	return level if is_finite(level) else global_position.y


func _place_buoys() -> void:
	for index: int in course.size():
		var buoy := Node3D.new()
		buoy.name = "Boje%d" % (index + 1)
		add_child(buoy)
		buoy.global_position = WorldPosition.scene_of(Vector3(course[index].x, _water_level(), course[index].y))
		var ball := SphereMesh.new()
		ball.radius = 0.42
		ball.height = 0.84
		buoy.add_child(_part("Kugel", ball, Vector3(0, 0.12, 0), BUOY_SWATCH))
		var pole := CylinderMesh.new()
		pole.top_radius = 0.03
		pole.bottom_radius = 0.03
		pole.height = 1.6
		buoy.add_child(_part("Stab", pole, Vector3(0, 1.1, 0), &"holz_mittel"))
		var flag := PrismMesh.new()
		flag.size = Vector3(0.6, 0.8, 0.03)
		var cloth: PaletteMesh = _part("Fahne", flag, Vector3(0.42, 1.6, 0), NEXT_SWATCH)
		cloth.rotation.z = -PI * 0.5
		cloth.visible = false
		buoy.add_child(cloth)
		var number := Label3D.new()
		number.text = str(index + 1)
		number.position.y = 2.25
		number.font_size = 96
		number.pixel_size = 0.006
		number.outline_size = 24
		number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		number.visibility_range_end = 90.0
		buoy.add_child(number)
		_buoys.append(buoy)
	_mark_next()


func _part(part_name: String, mesh: Mesh, at: Vector3, swatch: StringName) -> PaletteMesh:
	var part := PaletteMesh.new()
	part.name = part_name
	part.mesh = mesh
	part.position = at
	part.swatch = swatch
	return part


# Die nächste Boje des eigenen Kanus bekommt Farbe und Fahne.
func _mark_next() -> void:
	var boat: Dictionary = Client.get_own_boat()
	var next: int = -1
	if boat.get("dock", "") == dock_id and not course.is_empty():
		next = maxi(int(boat["next"]), 0) % course.size()
	for index: int in _buoys.size():
		(_buoys[index].get_node(^"Kugel") as PaletteMesh).swatch = NEXT_SWATCH if index == next else BUOY_SWATCH
		(_buoys[index].get_node(^"Fahne") as Node3D).visible = index == next
