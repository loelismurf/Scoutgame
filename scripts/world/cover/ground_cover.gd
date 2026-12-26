# Dichter Kleinkram am Boden rund um die Kamera: Gras, Klee, Blümchen, Kiesel, Zweige, Laub (CoverLayer).
#
# Der Boden ist in Flecken geteilt (16 × 16 m; 8 × 8 m für Sorten, die nur nah zu sehen sind). Jede Sorte hat EINE Liste
# zufälliger Stellen (MultiMesh), die alle Flecken benutzen; wo ein Stück steht und ob es dort wächst, rechnet die Grafikkarte
# aus den Karten der Zone (CoverMap, ground_cover.gdshader). Darum kostet Laufen fast nichts: Es werden nur Flecken umgehängt.
#
# Am Rand der Sichtweite blendet der Shader die meisten Stücke aus. Damit die Grafikkarte sie gar nicht erst rechnet, gibt es
# jede Liste in LEVELS Stufen: Stufe 0 hat alle Stücke, die letzte nur jene, die am weitesten zu sehen sind.
# Reines Aussehen: Auf dem Server ohne Bild und im Test ohne Fenster passiert nichts.
class_name GroundCover
extends Node3D

const PATCH_SIZE: float = 16.0
const SMALL_PATCH_SIZE: float = 8.0
## Sorten mit kleinerer Reichweite (Meter) liegen in kleinen Flecken.
const SMALL_PATCH_REACH: float = 24.0
## Nach so vielen Metern Weg wird geprüft, welche Flecken nah genug sind.
const CHECK_STEP: float = 2.0
const LEVELS: int = 4
## So stark streut die Grenze, an der ein Stück verschwindet (wie «0.35» in ground_cover.gdshader).
const FADE_SPREAD: float = 0.35
## Unter diesem mittleren Bewuchs lohnt sich ein Fleck nicht.
const LEAST_GROWTH: float = 0.012
const SHADER: Shader = preload("res://assets/materials/ground_cover.gdshader")
const DETAIL: Texture2D = preload("res://assets/textures/models/micro_detail.png")
const LAYER_FOLDER: String = "res://data/world/cover/"
## Dichter als so vielfach wird es nie (GraphicsProfile.cover_density).
const MAX_DENSITY: float = 3.0
const MAX_BLOCKERS: int = 16
const MAX_WALKERS: int = 4
const WALKER_REACH: float = 0.55
## So oft wird nachgeschaut, ob neue Gebäude im Gras stehen (Sekunden).
const BLOCKER_SECONDS: float = 0.5


# Karten und Materialien einer Zone.
class ZoneCover:
	var materials: Array[ShaderMaterial] = []
	var task: int = -1
	var images: Dictionary = {}
	## Tiefster und höchster Punkt pro kleinem Fleck, zeilenweise. Eine knappe Hülle spart viel: Was nicht im Bild ist, fällt weg.
	var lows: PackedFloat32Array = []
	var highs: PackedFloat32Array = []
	## Pro Fleck ein Bildpunkt: mittlerer Bewuchs (Wiese, Wald, steinig).
	var patches: Image


var streamer: WorldStreamer
## So weit reicht der Kleinkram (Meter, Grafikprofil). 0 = aus.
var distance: float = 60.0:
	set(value):
		if value != distance:
			distance = value
			clear()
## Dichte: 1 = wie in data/world/cover/ angegeben (Grafikprofil: Bewuchs × Kleinkram).
var density: float = 1.0:
	set(value):
		density = clampf(value, 0.0, MAX_DENSITY)
		_apply_density()

var _layers: Array[CoverLayer] = []
var _meshes: Array[Array] = []  # pro Sorte eine MultiMesh je Stufe
var _numbers: Array[Array] = []  # pro Sorte und Stufe: Nummern der Stücke in der ganzen Liste
var _zones: Dictionary[Vector2i, ZoneCover] = {}
var _patches: Dictionary[Vector3i, MultiMeshInstance3D] = {}  # Fleck (x, z, Sorte)
var _last_check: Vector2 = Vector2.INF
var _is_dirty: bool = true
var _blocker_timer: float = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for file: String in ResourceLoader.list_directory(LAYER_FOLDER):
		_layers.append(load(LAYER_FOLDER + file) as CoverLayer)
	_scatter_all()
	streamer.zone_loaded.connect(_on_zone_loaded)
	streamer.zone_unloaded.connect(_on_zone_unloaded)


func _exit_tree() -> void:
	for zone: ZoneCover in _zones.values():
		if zone.task >= 0:
			WorkerThreadPool.wait_for_task_completion(zone.task)


## Stück pro Quadratmeter auf einer Wiese direkt vor der Kamera (für Tests und Doku).
static func pieces_per_square_meter() -> float:
	var total: float = 0.0
	for file: String in ResourceLoader.list_directory(LAYER_FOLDER):
		var layer: CoverLayer = load(LAYER_FOLDER + file)
		total += layer.per_square_meter * layer.in_meadow
	return total


## Rechnet der Bewuchs noch an einer Zone, oder muss er noch Flecken auslegen? (für das Ladebild)
func is_busy() -> bool:
	if not is_processing() or distance <= 0.0:
		return false
	return _is_dirty or _zones.values().any(func(zone: ZoneCover) -> bool: return zone.task >= 0)


## Alles wegräumen; im nächsten Bild entsteht es neu.
func clear() -> void:
	for node: MultiMeshInstance3D in _patches.values():
		node.queue_free()
	_patches.clear()
	if not _layers.is_empty():
		_scatter_all()  # die Grösse der Flecken hängt von der Sichtweite ab
	for zone: ZoneCover in _zones.values():
		for index: int in zone.materials.size():
			zone.materials[index].set_shader_parameter(&"reach", distance * _layers[index].reach)
	_is_dirty = true


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or distance <= 0.0:
		return
	_finish_zones()
	var here := Vector2(camera.global_position.x, camera.global_position.z)
	if here.distance_squared_to(_last_check) > CHECK_STEP * CHECK_STEP or _is_dirty:
		_last_check = here
		_is_dirty = false
		_update_patches(here)
	_update_walkers()
	_blocker_timer -= delta
	if _blocker_timer <= 0.0:
		_blocker_timer = BLOCKER_SECONDS
		_update_blockers(here)


# --------------------------------------------------------------------------------------------
# Zonen: Karten rechnen (im Hintergrund), sobald die Zone in die Nähe kommt
# --------------------------------------------------------------------------------------------

func _on_zone_loaded(_zone: Vector2i) -> void:
	_is_dirty = true


func _on_zone_unloaded(zone: Vector2i) -> void:
	if not _zones.has(zone):
		return
	if _zones[zone].task >= 0:
		WorkerThreadPool.wait_for_task_completion(_zones[zone].task)
	_zones.erase(zone)
	for key: Vector3i in _patches.keys():
		if _zone_of_patch(key) == zone:
			_patches[key].queue_free()
			_patches.erase(key)
	_is_dirty = true


func _request_zone(zone: Vector2i) -> void:
	var result: Dictionary = streamer.zone_result(zone)
	if result.is_empty():
		return
	var cover := ZoneCover.new()
	_zones[zone] = cover
	var sampler: TerrainSampler = streamer.sampler
	cover.task = WorkerThreadPool.add_task(_build_images.bind(cover, sampler, result), false, "Bodenbewuchs")


# Läuft in einem Nebenfaden.
static func _build_images(cover: ZoneCover, sampler: TerrainSampler, result: Dictionary) -> void:
	var images: Dictionary = CoverMap.build(sampler.for_thread(), result)
	var small: Image = (images.cover as Image).duplicate()
	var target: int = roundi(small.get_width() / CoverMap.PIXELS_PER_METER / PATCH_SIZE)
	while small.get_width() > target:  # immer halbieren, so zählt jeder Bildpunkt mit
		small.resize(small.get_width() / 2, small.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	cover.patches = small
	_measure_heights(cover, images.heights)
	cover.images = images


# Tiefster und höchster Punkt in jedem kleinen Fleck. Jeder zweite Bildpunkt genügt, den Rest deckt der Rand der Hülle.
static func _measure_heights(cover: ZoneCover, heights: Image) -> void:
	var width: int = heights.get_width()
	var cells: int = cover.patches.get_width() * roundi(PATCH_SIZE / SMALL_PATCH_SIZE)
	var numbers: PackedFloat32Array = heights.get_data().to_float32_array()
	cover.lows.resize(cells * cells)
	cover.highs.resize(cells * cells)
	for z: int in cells:
		for x: int in cells:
			var low: float = INF
			var high: float = -INF
			for row: int in range(z * width / cells, mini((z + 1) * width / cells + 2, width), 2):
				for column: int in range(x * width / cells, mini((x + 1) * width / cells + 2, width), 2):
					var height: float = numbers[row * width + column]
					low = minf(low, height)
					high = maxf(high, height)
			cover.lows[z * cells + x] = low
			cover.highs[z * cells + x] = high


## Kann diese Sorte in diesem Fleck überhaupt wachsen? Leere Flecken werden gar nicht erst gezeichnet.
func _can_grow(layer: CoverLayer, key: Vector3i, zone: Vector2i) -> bool:
	var spot := Vector2i(((_middle_of(key) - streamer.world_data.zone_rect(zone).position) / PATCH_SIZE).floor())
	var image: Image = _zones[zone].patches
	if spot.x < 0 or spot.y < 0 or spot.x >= image.get_width() or spot.y >= image.get_height():
		return true
	var ground: Color = image.get_pixelv(spot)
	return ground.r * layer.in_meadow + ground.g * layer.in_forest + ground.b * layer.on_stones > LEAST_GROWTH


func _finish_zones() -> void:
	for zone: Vector2i in _zones:
		var cover: ZoneCover = _zones[zone]
		if cover.task < 0 or not WorkerThreadPool.is_task_completed(cover.task):
			continue
		WorkerThreadPool.wait_for_task_completion(cover.task)
		cover.task = -1
		_make_materials(zone, cover)
		cover.images = {}
		_is_dirty = true
		_blocker_timer = 0.0
		return


func _make_materials(zone: Vector2i, cover: ZoneCover) -> void:
	var heights: Image = cover.images.heights
	var height_map := ImageTexture.create_from_image(heights)
	var cover_map := ImageTexture.create_from_image(cover.images.cover)
	var data: WorldData = streamer.world_data
	var ground := data.terrain_material as ShaderMaterial
	for layer: CoverLayer in _layers:
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"detail_texture", DETAIL)
		material.set_shader_parameter(&"height_map", height_map)
		material.set_shader_parameter(&"cover_map", cover_map)
		material.set_shader_parameter(&"zone_origin", data.zone_rect(zone).position)
		material.set_shader_parameter(&"zone_size", data.zone_size)
		material.set_shader_parameter(&"likes", Vector3(layer.in_meadow, layer.in_forest, layer.on_stones))
		material.set_shader_parameter(&"patchiness", layer.patchiness)
		material.set_shader_parameter(&"reach", distance * layer.reach)
		material.set_shader_parameter(&"grows_tall", layer.grows_tall)
		material.set_shader_parameter(&"sway", layer.sway)
		material.set_shader_parameter(&"color_a", layer.color_a)
		material.set_shader_parameter(&"color_b", layer.color_b)
		var petals: PackedColorArray = []
		for index: int in 4:
			petals.append(layer.petals[index % layer.petals.size()] if not layer.petals.is_empty() else Color.WHITE)
		material.set_shader_parameter(&"petals", petals)
		material.set_shader_parameter(&"dry_height", data.high_ground_height)
		material.set_shader_parameter(&"snow_height", data.snow_height)
		if ground != null:
			for shared: StringName in [&"macro_noise", &"macro_size", &"macro_strength"]:
				material.set_shader_parameter(shared, ground.get_shader_parameter(shared))
		cover.materials.append(material)


# --------------------------------------------------------------------------------------------
# Flecken
# --------------------------------------------------------------------------------------------

func _update_patches(here: Vector2) -> void:
	var kept: Dictionary[Vector3i, bool] = {}
	for index: int in _layers.size():
		var side: float = _patch_size(index)
		var reach: float = distance * _layers[index].reach
		# Etwas Vorrat, denn bis zur nächsten Prüfung läuft die Kamera CHECK_STEP Meter weit.
		var limit: float = minf(reach * 1.1 + CHECK_STEP, distance)
		var first := Vector2i(((here - Vector2.ONE * limit) / side).floor())
		var last := Vector2i(((here + Vector2.ONE * limit) / side).floor())
		for x: int in range(first.x, last.x + 1):
			for z: int in range(first.y, last.y + 1):
				var corner := Vector2(x, z) * side
				var away: float = here.clamp(corner, corner + Vector2.ONE * side).distance_to(here)
				var key := Vector3i(x, z, index)
				if away < limit and _show_patch(key, _level_for((away - CHECK_STEP) / reach)):
					kept[key] = true
	for key: Vector3i in _patches.keys():
		if not kept.has(key):
			_patches[key].queue_free()
			_patches.erase(key)


# Legt den Fleck aus, wenn die Zone bereit ist und dort etwas wächst. Gibt zurück, ob er liegt.
func _show_patch(key: Vector3i, level: int) -> bool:
	var node: MultiMeshInstance3D = _patches.get(key)
	if node == null:
		var zone: Vector2i = _zone_of_patch(key)
		if not streamer.world_data.zone_rect(zone).has_point(_middle_of(key)):
			return false  # ausserhalb der Welt
		if not _zones.has(zone):
			_request_zone(zone)
			return false
		if _zones[zone].materials.is_empty() or not _can_grow(_layers[key.z], key, zone):
			return false
		node = _add_patch(key, zone)
		_patches[key] = node
	node.multimesh = _meshes[key.z][level]
	return true


func _add_patch(key: Vector3i, zone_key: Vector2i) -> MultiMeshInstance3D:
	var zone: ZoneCover = _zones[zone_key]
	var side: float = _patch_size(key.z)
	var corner := Vector2(key.x, key.y) * side
	var node := MultiMeshInstance3D.new()
	node.material_override = zone.materials[key.z]
	node.position = Vector3(corner.x, 0.0, corner.y)
	var heights: Vector2 = _heights_of(zone, corner - streamer.world_data.zone_rect(zone_key).position, side)
	node.custom_aabb = AABB(Vector3(-0.5, heights.x - 1.0, -0.5), Vector3(side + 1.0, heights.y - heights.x + 3.0, side + 1.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return node


# Tiefster und höchster Punkt eines Flecks; corner in Metern ab der Ecke der Zone.
func _heights_of(zone: ZoneCover, corner: Vector2, side: float) -> Vector2:
	var cells: int = roundi(sqrt(zone.lows.size()))
	var result := Vector2(INF, -INF)
	var from := Vector2i((corner / SMALL_PATCH_SIZE).round())
	var count: int = roundi(side / SMALL_PATCH_SIZE)
	for x: int in range(from.x, from.x + count):
		for z: int in range(from.y, from.y + count):
			var cell: int = clampi(z, 0, cells - 1) * cells + clampi(x, 0, cells - 1)
			result = Vector2(minf(result.x, zone.lows[cell]), maxf(result.y, zone.highs[cell]))
	return result


func _patch_size(index: int) -> float:
	return SMALL_PATCH_SIZE if distance * _layers[index].reach < SMALL_PATCH_REACH else PATCH_SIZE


func _middle_of(key: Vector3i) -> Vector2:
	return (Vector2(key.x, key.y) + Vector2(0.5, 0.5)) * _patch_size(key.z)


## Welche Stufe genügt, wenn die nächste Stelle des Flecks bei diesem Anteil der Reichweite liegt?
static func _level_for(share: float) -> int:
	return clampi(floori((1.0 - visible_part(share)) * LEVELS), 0, LEVELS - 1)


## Anteil der Stücke, die der Shader dort noch zeigt (die mit der kleinsten zweiten Zufallszahl).
static func visible_part(share: float) -> float:
	return clampf(0.5 + (1.0 - share) / FADE_SPREAD, 0.0, 1.0)


func _zone_of_patch(key: Vector3i) -> Vector2i:
	var middle: Vector2 = _middle_of(key)
	return streamer.world_data.zone_of(Vector3(middle.x, 0.0, middle.y))


func _scatter_all() -> void:
	_meshes.clear()
	_numbers.clear()
	for index: int in _layers.size():
		_scatter(_layers[index], index)
	_apply_density()


# Zufällige Stellen in einem Fleck, für alle Flecken dieselben. Gemischt, damit «visible_instance_count» überall ausdünnt.
func _scatter(layer: CoverLayer, index: int) -> void:
	var side: float = _patch_size(index)
	var shape: ArrayMesh = CoverMeshes.build(layer.shape)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + index
	var places: Array[Transform3D] = []
	var chances: Array[Color] = []
	for number: int in int(layer.per_square_meter * side * side * MAX_DENSITY):
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(layer.size.x, layer.size.y))
		places.append(Transform3D(basis, Vector3(rng.randf(), 0.0, rng.randf()) * side))
		chances.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var meshes: Array[MultiMesh] = []
	var numbers: Array[PackedInt32Array] = []
	for level: int in LEVELS:
		var part: float = 1.0 - float(level) / LEVELS
		var chosen: PackedInt32Array = []
		for number: int in places.size():
			if chances[number].g <= part:
				chosen.append(number)
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_custom_data = true
		mesh.mesh = shape
		mesh.instance_count = chosen.size()
		for spot: int in chosen.size():
			mesh.set_instance_transform(spot, places[chosen[spot]])
			mesh.set_instance_custom_data(spot, chances[chosen[spot]])
		meshes.append(mesh)
		numbers.append(chosen)
	_meshes.append(meshes)
	_numbers.append(numbers)


# Alle Stufen zeigen dieselben Stücke: jene, deren Nummer in der ganzen Liste klein genug ist.
func _apply_density() -> void:
	for index: int in _meshes.size():
		var count: int = int((_numbers[index][0] as PackedInt32Array).size() * density / MAX_DENSITY)
		for level: int in LEVELS:
			(_meshes[index][level] as MultiMesh).visible_instance_count = (_numbers[index][level] as PackedInt32Array).bsearch(count)


# --------------------------------------------------------------------------------------------
# Figuren biegen das Gras, Gebäude lassen keines wachsen
# --------------------------------------------------------------------------------------------

func _update_walkers() -> void:
	var walkers: PackedVector4Array = []
	for group: StringName in [Player.LOCAL_GROUP, Npc.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var place: Vector3 = (node as Node3D).global_position
			var camera: Vector3 = get_viewport().get_camera_3d().global_position
			if walkers.size() < MAX_WALKERS and place.distance_squared_to(camera) < 400.0:
				walkers.append(Vector4(place.x, place.y, place.z, WALKER_REACH))
	walkers.resize(MAX_WALKERS)
	_set_on_moving_layers(&"walkers", walkers)


func _set_on_moving_layers(parameter: StringName, value: Variant) -> void:
	for zone: ZoneCover in _zones.values():
		for index: int in zone.materials.size():
			if _layers[index].sway > 0.0:
				zone.materials[index].set_shader_parameter(parameter, value)


func _update_blockers(here: Vector2) -> void:
	var blockers: Array[Vector4] = []
	for container: Node in get_tree().get_nodes_in_group(BuildRules.CONTAINER_GROUP):
		for node: Node in container.get_children():
			var building := node as Node3D
			if building == null or building is HomePiece or building is HomePlot or not node.has_meta(&"building_id"):
				continue
			var data: BuildingData = GameData.get_building(String(node.get_meta(&"building_id")))
			var place := Vector2(building.global_position.x, building.global_position.z)
			if data != null and place.distance_to(here) < distance + 10.0:
				blockers.append(Vector4(place.x, place.y, minf(data.footprint.x, data.footprint.y) * 0.5, 0.0))
	blockers.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		return Vector2(a.x, a.y).distance_squared_to(here) < Vector2(b.x, b.y).distance_squared_to(here))
	var count: int = mini(blockers.size(), MAX_BLOCKERS)
	var list: PackedVector4Array = PackedVector4Array(blockers.slice(0, count))
	list.resize(MAX_BLOCKERS)
	for zone: ZoneCover in _zones.values():
		for material: ShaderMaterial in zone.materials:
			material.set_shader_parameter(&"blockers", list)
			material.set_shader_parameter(&"blocker_count", count)
