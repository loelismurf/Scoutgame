# Leben im See: Fischschwärme und Wasserpflanzen im See, der der Kamera am nächsten liegt.
# Reine Darstellung auf jedem Rechner für sich, wird vom EffectLayer angelegt. Gilt für den Birkensee und für alle
# Seen im offenen Land. Der gleiche See sieht immer gleich aus (Zufall aus seinem Ort).
#
# Die Fische sind die Modelle aus tools/blender (assets/models/items/fish_*.glb), viele auf einmal als MultiMesh.
class_name LakeLife
extends Node3D

const FISH_MODELS: Array[PackedScene] = [
	preload("res://assets/models/items/fish_perch.glb"),
	preload("res://assets/models/items/fish_char.glb"),
	preload("res://assets/models/items/fish_whitefish.glb"),
	preload("res://assets/models/items/fish_trout.glb"),
	preload("res://assets/models/items/fish_pike.glb"),
]
const WEED_MATERIAL: ShaderMaterial = preload("res://assets/materials/water_weed.tres")
const CHECK_SECONDS: float = 0.7
## So weit weg vom Ufer verschwindet das Leben im See ganz (Meter).
const REACH: float = 45.0
## Näher weicht ein Fisch einer Figur aus (Meter).
const SHY_DISTANCE: float = 2.5
## Pflanzen werden über mehrere Bilder verteilt gesetzt.
const WEEDS_PER_FRAME: int = 60


## Ein Schwarm: zieht auf einer Bahn um die Seemitte.
class Shoal:
	extends RefCounted
	var mesh: MultiMesh
	var orbit: float
	var depth_share: float
	var phase: float
	var speed: float
	var spread: float
	var offsets: Array[Vector3] = []
	var node: MultiMeshInstance3D


## Schwärme pro See und Fische pro Schwarm.
@export var shoals_per_lake: int = 7
@export var fish_per_shoal: int = 9
## Pflanzen auf 100 m² Seefläche.
@export var weeds_per_100_m2: float = 14.0
## Zwischen diesen Tiefen wachsen Pflanzen (Meter).
@export var weed_depth: Vector2 = Vector2(1.6, 9.0)

var world: GameWorld

var _lake: TerrainHill
var _shoals: Array[Shoal] = []
var _weeds: MultiMesh
var _weed_spots: Array[Transform3D] = []
var _weeds_open: int = 0
var _rng := RandomNumberGenerator.new()
var _timer: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	WorldPosition.stay_at_zero(self)
	WorldPosition.follow(self)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	if _lake == null:
		return
	_lake = _lake.duplicate() as TerrainHill
	_lake.center = WorldPosition.flat_shifted(_lake.center, by)
	for shoal: Shoal in _shoals:
		shoal.node.custom_aabb.position += by
	for i: int in _weed_spots.size():
		_weed_spots[i].origin += by
	_show_weeds()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = CHECK_SECONDS
		_choose_lake()
	if _lake == null:
		return
	if _weeds_open > 0:
		_plant_some()
	_time += delta
	for shoal: Shoal in _shoals:
		_move(shoal)


## Der See, dessen Fische gerade schwimmen (null = keiner in der Nähe).
func current_lake() -> TerrainHill:
	return _lake


func fish_count() -> int:
	return _shoals.size() * fish_per_shoal


func weed_count() -> int:
	return _weed_spots.size()


func _choose_lake() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or world == null:
		return
	var here := Vector2(camera.global_position.x, camera.global_position.z)
	var best: TerrainHill = null
	var best_distance: float = REACH
	if not StoryInstances.is_instance_position(camera.global_position):
		for lake: TerrainHill in world.streamer.sampler.lakes_in(Rect2(here, Vector2.ZERO).grow(REACH)):
			var distance: float = here.distance_to(lake.center) - lake.radius
			if distance < best_distance:
				best = lake
				best_distance = distance
	if best == null or _lake == null or best.center.distance_to(_lake.center) > 1.0:
		if best != _lake:
			_fill(best)


func _fill(lake: TerrainHill) -> void:
	for child: Node in get_children():
		child.queue_free()
	_shoals.clear()
	_weed_spots.clear()
	_weeds_open = 0
	_lake = lake
	if lake == null:
		return
	_rng.seed = hash(Vector2i((lake.center + WorldPosition.origin).round()))
	var amount: float = Graphics.current_profile().effects_amount
	for i: int in ceili(shoals_per_lake * amount):
		_shoals.append(_make_shoal(i))
	_weeds = MultiMesh.new()
	_weeds.transform_format = MultiMesh.TRANSFORM_3D
	_weeds.mesh = make_weed_mesh()
	_weeds_open = int(PI * lake.radius * lake.radius / 100.0 * weeds_per_100_m2 * amount)
	_add(_weeds, "Weeds", WEED_MATERIAL)


func _make_shoal(index: int) -> Shoal:
	var shoal := Shoal.new()
	var model: MeshInstance3D = _first_mesh(FISH_MODELS[index % FISH_MODELS.size()])
	shoal.mesh = MultiMesh.new()
	shoal.mesh.transform_format = MultiMesh.TRANSFORM_3D
	shoal.mesh.mesh = model.mesh
	shoal.mesh.instance_count = fish_per_shoal
	shoal.orbit = _rng.randf_range(0.12, 0.42) * _lake.radius
	shoal.depth_share = _rng.randf_range(0.3, 0.75)
	shoal.phase = _rng.randf() * TAU
	shoal.speed = _rng.randf_range(0.5, 1.0) * (-1.0 if index % 2 == 1 else 1.0)
	shoal.spread = _rng.randf_range(1.1, 2.0)
	for i: int in fish_per_shoal:
		shoal.offsets.append(Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1.4, 1.4)))
	var node: MultiMeshInstance3D = _add(shoal.mesh, "Shoal%d" % index, null)
	shoal.node = node
	node.custom_aabb = AABB(Vector3(_lake.center.x, _lake.water_level - 20.0, _lake.center.y), Vector3.ZERO).grow(_lake.radius)
	model.get_meta(&"root").free()
	return shoal


func _first_mesh(scene: PackedScene) -> MeshInstance3D:
	var root: Node = scene.instantiate()
	var mesh := (root if root is MeshInstance3D else root.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	mesh.set_meta(&"root", root)
	return mesh


func _add(mesh: MultiMesh, node_name: String, material: Material) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	WorldPosition.stay_at_zero(node)  # Fische und Pflanzen rücken in shift_by einzeln nach
	return node


# Der Schwarm zieht im Kreis; jeder Fisch schwänzelt um seinen Platz und weicht der Kamera und damit der Figur aus.
func _move(shoal: Shoal) -> void:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	var angle: float = shoal.phase + _time * shoal.speed / shoal.orbit
	var wobble: float = 1.0 + 0.15 * sin(angle * 3.0 + shoal.phase)
	var center := Vector2.from_angle(angle) * shoal.orbit * wobble + _lake.center
	var ground: float = world.streamer.sampler.height_at(center.x, center.y)
	var water: float = _lake.water_level - ground
	if water < 1.5:
		return
	var middle := Vector3(center.x, _lake.water_level - clampf(water * shoal.depth_share, 0.8, water - 0.6), center.y)
	var heading := Vector3(-sin(angle), 0.0, cos(angle)) * signf(shoal.speed)
	var facing := Basis.looking_at(heading)
	for i: int in shoal.offsets.size():
		var sway: float = _time * 6.0 + i * 1.7
		var own: Vector3 = shoal.offsets[i] * shoal.spread
		own += Vector3(sin(_time * 0.5 + i), sin(_time * 0.37 + i * 2.0) * 0.3, cos(_time * 0.43 + i)) * 0.35
		var place: Vector3 = middle + facing * own
		if player != null:
			var away: Vector3 = place - (player.global_position + Vector3.UP * 0.6)
			if away.length() < SHY_DISTANCE:
				place += away.normalized() * (SHY_DISTANCE - away.length())
		place.y = minf(place.y, _lake.water_level - 0.3)
		shoal.mesh.set_instance_transform(i, Transform3D(facing * Basis(Vector3.UP, sin(sway) * 0.16), place))


func _plant_some() -> void:
	var sampler: TerrainSampler = world.streamer.sampler
	for i: int in mini(WEEDS_PER_FRAME, _weeds_open):
		_weeds_open -= 1
		var spot: Vector2 = _lake.center + Vector2.from_angle(_rng.randf() * TAU) * _lake.radius * sqrt(_rng.randf())
		var turn: float = _rng.randf() * TAU
		var size: float = _rng.randf_range(0.6, 1.5)
		# In Gruppen: Wo das Rauschen tief ist, bleibt der Grund kahl.
		if sampler.edge_noise(spot.x * 2.0 + WorldPosition.origin.x, spot.y * 2.0 + WorldPosition.origin.y) < -0.05:
			continue
		var ground: float = sampler.height_at(spot.x, spot.y)
		var depth: float = _lake.water_level - ground
		if depth < weed_depth.x or depth > weed_depth.y:
			continue
		size = minf(size, (depth - 0.4) / WEED_HEIGHT)
		_weed_spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(spot.x, ground - 0.05, spot.y)))
	if _weeds_open <= 0:
		_weeds.instance_count = _weed_spots.size()
		_show_weeds()


func _show_weeds() -> void:
	for i: int in _weeds.instance_count:
		_weeds.set_instance_transform(i, _weed_spots[i])


const WEED_HEIGHT: float = 1.6
const WEED_BLADES: int = 9
const WEED_PARTS: int = 6


## Ein Büschel aus schmalen Bändern. Vertex-Farbe: Rot = schwingt mit (oben am meisten), Grün = Helligkeit.
static func make_weed_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for blade: int in WEED_BLADES:
		var angle: float = TAU * blade / WEED_BLADES + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-out.z, 0, out.x)
		var height: float = WEED_HEIGHT * rng.randf_range(0.5, 1.0)
		var foot: Vector3 = out * rng.randf_range(0.03, 0.14)
		var bend: float = rng.randf_range(0.1, 0.45)
		var rows: Array[PackedVector3Array] = []
		for part: int in WEED_PARTS + 1:
			var share: float = float(part) / WEED_PARTS
			var width: float = 0.05 * (1.0 - share * share) * (0.6 + 0.4 * sin(share * PI)) + 0.004
			var middle: Vector3 = foot + out * bend * share * share + Vector3.UP * height * share
			rows.append(PackedVector3Array([middle - side * width, middle + side * width]))
		for part: int in WEED_PARTS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var share: float = float(part + corner.x) / WEED_PARTS
				tool.set_color(Color(share * share, 0.45 + 0.55 * share, 0.0))
				tool.set_uv(Vector2(corner.y, share))
				tool.set_normal((out * 0.4 + Vector3.UP).normalized())
				tool.add_vertex(rows[part + corner.x][corner.y])
	return tool.commit()
