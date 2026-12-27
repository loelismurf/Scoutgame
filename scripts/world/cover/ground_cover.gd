# Dichter Kleinkram am Boden rund um die Kamera: Gras, Klee, Blümchen, Kiesel, Zweige, Laub (CoverLayer).
#
# Der Boden ist in Flecken von 16 × 16 m geteilt. Jede Sorte hat EINE Liste zufälliger Stellen (MultiMesh), die alle Flecken
# benutzen; wo ein Stück steht und ob es dort wächst, rechnet die Grafikkarte aus den Karten der Zone (CoverMap,
# ground_cover.gdshader). Darum kostet Laufen fast nichts: Es werden nur Flecken umgehängt.
# Reines Aussehen: Auf dem Server ohne Bild und im Test ohne Fenster passiert nichts.
class_name GroundCover
extends Node3D

const PATCH_SIZE: float = 16.0
## Nach so vielen Metern Weg wird geprüft, welche Flecken nah genug sind.
const CHECK_STEP: float = 4.0
## Unter diesem Bewuchs lohnt sich ein Fleck nicht.
const LEAST_GROWTH: float = 0.012
## Jede Sorte gibt es in mehreren Dichten. Ein Fleck nimmt die kleinste, die für seinen Bewuchs reicht: Auf einer Wiese rechnet
## die Grafikkarte dann nicht Tausende Kiesel, die dort gar nicht liegen.
const GROWTH_LEVELS: Array[float] = [0.06, 0.15, 0.3, 0.6, 1.0]
## Ein weit entfernter Fleck enthält nur den Anteil der Stücke, die dort noch zu sehen sind.
const FAR_SHARES: Array[float] = [0.35, 0.65, 1.0]
## Ab dieser Entfernung (Meter) genügen einfachere Halme und Kiesel.
const SIMPLE_FROM: float = 8.0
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
	var low: float = 0.0
	var high: float = 0.0
	## Pro Fleck der stärkste Bewuchs (Wiese, Wald, steinig), Zeile für Zeile.
	var peaks: PackedVector3Array = []
	var patches_per_side: int = 0


var streamer: WorldStreamer
## So weit reicht der Kleinkram (Meter, Grafikprofil). 0 = aus.
var distance: float = 60.0:
	set(value):
		if value != distance:
			distance = value
			clear()
## Wie früh der Kleinkram mit der Entfernung dünner wird (GraphicsProfile.cover_thinning).
var thinning: float = 0.0:
	set(value):
		if value != thinning:
			thinning = value
			for zone: ZoneCover in _zones.values():
				for material: ShaderMaterial in zone.materials:
					material.set_shader_parameter(&"thinning", thinning)
			clear()
## Dichte: 1 = wie in data/world/cover/ angegeben (Grafikprofil: Bewuchs × Kleinkram).
var density: float = 1.0:
	set(value):
		density = clampf(value, 0.0, MAX_DENSITY)
		for mesh: MultiMesh in _meshes.values():
			mesh.visible_instance_count = _visible_count(mesh)

var _layers: Array[CoverLayer] = []
var _meshes: Dictionary[Vector4i, MultiMesh] = {}  # (Sorte, Dichtestufe, einfach?, Anteil in der Ferne) → Stellen; entsteht beim ersten Gebrauch
var _zones: Dictionary[Vector2i, ZoneCover] = {}
var _patches: Dictionary[Vector2i, Array] = {}  # Fleck → MultiMeshInstance3D pro Sorte (null = zu weit weg)
var _last_patch: Vector2i = Vector2i.MAX
var _last_check: Vector2 = Vector2.INF
var _is_dirty: bool = true
var _blocker_timer: float = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for file: String in ResourceLoader.list_directory(LAYER_FOLDER):
		_layers.append(load(LAYER_FOLDER + file) as CoverLayer)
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
	for patch: Array in _patches.values():
		_free_patch(patch)
	_patches.clear()
	_is_dirty = true


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or distance <= 0.0:
		return
	_finish_zones()
	var here := Vector2(camera.global_position.x, camera.global_position.z)
	if here.distance_squared_to(_last_check) > CHECK_STEP * CHECK_STEP or _is_dirty:
		_last_check = here
		_last_patch = Vector2i((here / PATCH_SIZE).floor())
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
	for key: Vector2i in _patches.keys():
		if _zone_of_patch(key) == zone:
			_free_patch(_patches[key])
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
	_find_peaks(cover, images.cover)
	cover.images = images


# Der stärkste Bewuchs in jedem Fleck, gelesen aus einem verkleinerten Bild (ein Bildpunkt pro 2 m).
static func _find_peaks(cover: ZoneCover, picture: Image) -> void:
	const METERS: int = 2
	var side: int = roundi(picture.get_width() / CoverMap.PIXELS_PER_METER)
	var small: Image = picture.duplicate()
	while small.get_width() > side / METERS:  # immer halbieren, so zählt jeder Bildpunkt mit
		small.resize(small.get_width() / 2, small.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	cover.patches_per_side = roundi(side / PATCH_SIZE)
	cover.peaks.resize(cover.patches_per_side * cover.patches_per_side)
	var bytes: PackedByteArray = small.get_data()
	var width: int = small.get_width()
	var pixels: int = int(PATCH_SIZE) / METERS
	for y: int in small.get_height():
		for x: int in width:
			var at: int = (y * width + x) * 4
			var patch: int = mini(y / pixels, cover.patches_per_side - 1) * cover.patches_per_side + mini(x / pixels, cover.patches_per_side - 1)
			cover.peaks[patch] = cover.peaks[patch].max(Vector3(bytes[at], bytes[at + 1], bytes[at + 2]) / 255.0)


## So stark wächst diese Sorte an der besten Stelle des Flecks (0 = gar nicht). Leere Flecken werden gar nicht erst gezeichnet.
func _growth_in(layer: CoverLayer, key: Vector2i, zone: Vector2i) -> float:
	var spot := Vector2i((Vector2(key) * PATCH_SIZE - streamer.world_data.zone_rect(zone).position) / PATCH_SIZE)
	var side: int = _zones[zone].patches_per_side
	if spot.x < 0 or spot.y < 0 or spot.x >= side or spot.y >= side:
		return 1.0
	return _zones[zone].peaks[spot.y * side + spot.x].dot(Vector3(layer.in_meadow, layer.in_forest, layer.on_stones))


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
	var numbers: PackedFloat32Array = heights.get_data().to_float32_array()
	cover.low = INF
	cover.high = -INF
	for index: int in range(0, numbers.size(), 7):
		cover.low = minf(cover.low, numbers[index])
		cover.high = maxf(cover.high, numbers[index])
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
		material.set_shader_parameter(&"thinning", thinning)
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
	var steps: int = ceili(distance / PATCH_SIZE) + 1
	var wanted: Dictionary[Vector2i, float] = {}
	for x: int in range(_last_patch.x - steps, _last_patch.x + steps + 1):
		for z: int in range(_last_patch.y - steps, _last_patch.y + steps + 1):
			var corner := Vector2(x, z) * PATCH_SIZE
			var away: float = here.clamp(corner, corner + Vector2.ONE * PATCH_SIZE).distance_to(here)
			if away < distance:
				wanted[Vector2i(x, z)] = away
	for key: Vector2i in _patches.keys():
		if not wanted.has(key):
			_free_patch(_patches[key])
			_patches.erase(key)
	for key: Vector2i in wanted:
		var zone: Vector2i = _zone_of_patch(key)
		if not streamer.world_data.zone_rect(zone).has_point((Vector2(key) + Vector2(0.5, 0.5)) * PATCH_SIZE):
			continue  # ausserhalb der Welt
		if not _zones.has(zone):
			_request_zone(zone)
			continue
		if _zones[zone].materials.is_empty():
			continue
		if not _patches.has(key):
			var empty: Array = []
			empty.resize(_layers.size())
			_patches[key] = empty
		for index: int in _layers.size():
			# Etwas Vorrat, denn bis zur nächsten Prüfung läuft die Kamera CHECK_STEP Meter weit.
			var is_near: bool = wanted[key] < distance * _layers[index].reach + CHECK_STEP * 1.5
			var node: MultiMeshInstance3D = _patches[key][index]
			if not is_near:
				if node != null:
					node.queue_free()
					_patches[key][index] = null
				continue
			var growth: float = _growth_in(_layers[index], key, zone)
			if growth <= LEAST_GROWTH:
				continue
			if node == null:
				node = _add_patch(key, index, _zones[zone])
				_patches[key][index] = node
			# Bis zur nächsten Prüfung kommt die Kamera höchstens CHECK_STEP Meter (und etwas) näher.
			var share: float = share_at((wanted[key] - CHECK_STEP * 1.5) / (distance * _layers[index].reach), thinning)
			node.multimesh = _mesh_for(index, growth, wanted[key] > SIMPLE_FROM, share)


func _add_patch(key: Vector2i, index: int, zone: ZoneCover) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.material_override = zone.materials[index]
	node.position = Vector3(key.x * PATCH_SIZE, 0.0, key.y * PATCH_SIZE)
	node.custom_aabb = AABB(Vector3(-0.5, zone.low - 0.5, -0.5), Vector3(PATCH_SIZE + 1.0, zone.high - zone.low + 2.0, PATCH_SIZE + 1.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	return node


static func _free_patch(patch: Array) -> void:
	for node: Variant in patch:
		if node != null:
			(node as Node).queue_free()


func _zone_of_patch(key: Vector2i) -> Vector2i:
	return streamer.world_data.zone_of(Vector3((key.x + 0.5) * PATCH_SIZE, 0.0, (key.y + 0.5) * PATCH_SIZE))


func _visible_count(mesh: MultiMesh) -> int:
	return int(mesh.instance_count * density / MAX_DENSITY)


## Anteil der Stücke, die in dieser Entfernung (0–1 der Reichweite) noch zu sehen sind. Gleiche Formel wie «room» im Shader.
static func share_at(far: float, thin: float) -> float:
	return clampf((1.175 - far) / (0.35 + thin * 0.5), 0.0, 1.0)


# Die Stellen für eine Sorte: Dichtestufe passend zum Bewuchs, aus der Ferne mit einfacherer Form.
func _mesh_for(index: int, growth: float, simple: bool, share: float) -> MultiMesh:
	var level: int = 0
	while level < GROWTH_LEVELS.size() - 1 and GROWTH_LEVELS[level] < growth:
		level += 1
	var far_level: int = 0
	while far_level < FAR_SHARES.size() - 1 and FAR_SHARES[far_level] < share:
		far_level += 1
	var key := Vector4i(index, level, int(simple and CoverMeshes.has_simple(_layers[index].shape)), far_level)
	if not _meshes.has(key):
		_meshes[key] = _scatter_mesh(_layers[index], key)
	return _meshes[key]


# Zufällige Stellen in einem Fleck, für alle Flecken dieselben. Gemischt, damit «visible_instance_count» überall ausdünnt.
# INSTANCE_CUSTOM.x sagt, ab welchem Bewuchs ein Stück erscheint; eine Dichtestufe enthält nur Stücke bis zu ihrem Wert.
# INSTANCE_CUSTOM.y sagt, bis zu welcher Entfernung es zu sehen ist; für ferne Flecken fehlen die übrigen ganz.
func _scatter_mesh(layer: CoverLayer, key: Vector4i) -> MultiMesh:
	var level: float = GROWTH_LEVELS[key.y]
	var share: float = FAR_SHARES[key.w]
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = CoverMeshes.build(layer.shape, key.z == 1)
	mesh.instance_count = int(layer.per_square_meter * PATCH_SIZE * PATCH_SIZE * MAX_DENSITY * level * share)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + key.x
	for number: int in mesh.instance_count:
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(layer.size.x, layer.size.y))
		mesh.set_instance_transform(number, Transform3D(basis, Vector3(rng.randf(), 0.0, rng.randf()) * PATCH_SIZE))
		mesh.set_instance_custom_data(number, Color(rng.randf() * level, rng.randf() * share, rng.randf(), rng.randf()))
	mesh.visible_instance_count = _visible_count(mesh)
	return mesh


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
