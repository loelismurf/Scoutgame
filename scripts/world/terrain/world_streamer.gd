# Lädt die Welt in Zonen: Zonen in der Nähe eines Spielers werden geladen, entfernte wieder entladen.
#
# - Die Zone, in der ein Spieler steht, wird sofort geladen (er soll nie ins Leere fallen),
#   Nachbarzonen im Hintergrund (WorkerThreadPool), höchstens eine fertige Zone pro Bild.
# - Immer geladen: grobe Fernlandschaft (auch Berge ausserhalb der Welt) und Seen.
# - Auf dem Server (auch Solo) zählen alle Spieler, damit Bauregeln überall die Umgebung kennen.
# Spielobjekte (Figuren, Sammelstellen, Bauzonen …) sind NICHT Teil der Zonen – sie bleiben immer geladen.
class_name WorldStreamer
extends Node3D

signal zone_loaded(zone: Vector2i)
signal zone_unloaded(zone: Vector2i)

## Entladen erst, wenn eine Zone so viel weiter weg ist als load_distance (verhindert Hin und Her).
const UNLOAD_MARGIN: float = 64.0
## Fernboden liegt etwas tiefer, damit er nie durch den nahen Boden schimmert.
const FAR_TERRAIN_DROP: float = 0.5
## Zwischenspeicher fertig berechneter Zonen (z. B. für viele Tests nacheinander).
const CACHE_LIMIT: int = 32

@export var world_data: WorldData
## Zonen näher als diese Entfernung (m) werden geladen. Das Grafikprofil setzt den Wert.
@export_range(100.0, 2000.0, 10.0, "suffix:m") var load_distance: float = 400.0
## Dichte von Gras und Blumen (0–1). Das Grafikprofil setzt den Wert.
@export_range(0.0, 1.0, 0.05) var vegetation_density: float = 1.0
## Schatten für Gras und Blumen (teuer, wirkt aber satter).
@export var small_plant_shadows: bool = false
## Sichtweite von Gras und Blumen × Faktor (Grafikprofil).
@export_range(0.1, 3.0, 0.05) var detail_distance_factor: float = 1.0

var sampler: TerrainSampler

var _started: bool = false
var _zones: Dictionary[Vector2i, Node3D] = {}
# Abbaubare Bäume und Steine je geladener Zone (für HarvestField).
var _harvest_spots: Dictionary[Vector2i, Array] = {}
var _far_tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var _path_material_cache: Material = null
var _tasks: Dictionary[Vector2i, int] = {}
var _path_surface: PathSurface
var _results: Dictionary[Vector2i, Dictionary] = {}
var _results_lock: Mutex = Mutex.new()
var _layer_stages: Array[Array] = []  # pro Schicht und Szene: Liste von MeshBaker.Stage
var _trunk_shapes: Dictionary[float, CylinderShape3D] = {}

static var _cache: Dictionary[String, Dictionary] = {}


## Bereitet Höhenberechnung vor (Spielobjekte können danach auf den Boden gesetzt werden).
func prepare() -> void:
	if sampler == null:
		sampler = TerrainSampler.new(world_data)
		_path_surface = PathSurface.new(sampler)


## Startet das Laden. keep_clear: Punkte (x, z, Radius), an denen keine Bäume wachsen sollen.
func start(keep_clear: Array[Vector3]) -> void:
	prepare()
	sampler.keep_clear = keep_clear
	_layer_stages.clear()
	for layer: ScatterLayer in world_data.scatter_layers:
		var stages: Array = []
		for scene: PackedScene in layer.scenes:
			stages.append(MeshBaker.bake(scene))
		_layer_stages.append(stages)
	_build_far_landscape()
	_build_lakes()
	_started = true
	_update()


func _process(_delta: float) -> void:
	if _started:
		_update()


func _exit_tree() -> void:
	for zone: Vector2i in _tasks:
		if _tasks[zone] >= 0:
			WorkerThreadPool.wait_for_task_completion(_tasks[zone])
	_tasks.clear()


## Höhe des begehbaren Bodens an (x, z), auch wenn die Zone gerade nicht geladen ist.
func height_at(x: float, z: float) -> float:
	prepare()
	return ZoneBuilder.surface_height(sampler, x, z)


## So viel höher als der begehbare Boden liegt hier die Wegfläche oder das Pflaster (0 = keins von beiden).
func path_lift_at(x: float, z: float) -> float:
	prepare()
	return _path_surface.lift_at(x, z)


## Punkt auf den Boden gesetzt (plus «lift» Meter).
func ground_position(position: Vector3, lift: float = 0.0) -> Vector3:
	return Vector3(position.x, height_at(position.x, position.z) + lift, position.z)


func is_loaded_at(position: Vector3) -> bool:
	return _zones.has(world_data.zone_of(position))


func loaded_zones() -> Array[Vector2i]:
	return _zones.keys()


## Abbaubare Bäume und Steine einer geladenen Zone.
func harvest_spots_of(zone: Vector2i) -> Array:
	return _harvest_spots.get(zone, [])


## Lädt die Zone an dieser Stelle sofort (z. B. nach einem Sprung an einen anderen Ort).
func ensure_loaded_at(position: Vector3) -> void:
	var zone: Vector2i = world_data.zone_of(position)
	if not _zones.has(zone):
		_finish_zone(zone, _take_result_now(zone))


func set_load_distance(meters: float) -> void:
	load_distance = meters
	for zone: Node3D in _zones.values():
		for multimesh: MultiMeshInstance3D in zone.find_children("*", "MultiMeshInstance3D", true, false):
			_apply_visibility(multimesh)


## Neue Bewuchs-Dichte: geladene Zonen werden neu aufgebaut.
func set_vegetation_density(value: float) -> void:
	if is_equal_approx(value, vegetation_density):
		return
	vegetation_density = value
	for zone: Vector2i in _zones.keys():
		_unload_zone(zone)


func _update() -> void:
	var focus: Array[Vector3] = _focus_positions()
	for position: Vector3 in focus:
		ensure_loaded_at(position)
	var count: int = world_data.zone_count()
	for x: int in count:
		for z: int in count:
			var zone: Vector2i = Vector2i(x, z)
			var distance: float = _distance_to_zone(focus, zone)
			if distance <= load_distance and not _zones.has(zone) and not _tasks.has(zone):
				_start_task(zone)
			elif distance > load_distance + UNLOAD_MARGIN and _zones.has(zone):
				_unload_zone(zone)
	_finish_one_task()


func _focus_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(Player.LOCAL_GROUP):
		result.append((node as Node3D).global_position)
	if Network.is_server():
		for player_id: int in Server.get_player_ids():
			var node: Node3D = Server.get_player_node(player_id)
			if node != null and node.is_inside_tree():
				result.append(node.global_position)
	if result.is_empty() and get_viewport().get_camera_3d() != null:
		result.append(get_viewport().get_camera_3d().global_position)
	return result


func _distance_to_zone(focus: Array[Vector3], zone: Vector2i) -> float:
	var rect: Rect2 = world_data.zone_rect(zone)
	var best: float = INF
	for position: Vector3 in focus:
		var point: Vector2 = Vector2(position.x, position.z)
		var closest: Vector2 = point.clamp(rect.position, rect.end)
		best = minf(best, point.distance_to(closest))
	return best


func _cache_key(zone: Vector2i) -> String:
	return "%s|%d|%d|%.2f" % [world_data.resource_path, zone.x, zone.y, vegetation_density]


func _start_task(zone: Vector2i) -> void:
	var scene_path: String = _zone_scene_path(zone)
	if ResourceLoader.exists(scene_path):
		ResourceLoader.load_threaded_request(scene_path)
	if _cache.has(_cache_key(zone)):
		_store_result(zone, _cache[_cache_key(zone)])
		_tasks[zone] = -1
		return
	var density: float = vegetation_density
	_tasks[zone] = WorkerThreadPool.add_task(func() -> void:
		_store_result(zone, ZoneBuilder.build(sampler, zone, true, density)), false, tr("Zone %s") % zone)


func _store_result(zone: Vector2i, result: Dictionary) -> void:
	_results_lock.lock()
	_results[zone] = result
	_results_lock.unlock()


func _take_result_now(zone: Vector2i) -> Dictionary:
	if _tasks.has(zone) and _tasks[zone] >= 0:
		WorkerThreadPool.wait_for_task_completion(_tasks[zone])
	_tasks.erase(zone)
	_results_lock.lock()
	var result: Dictionary = _results.get(zone, {})
	_results.erase(zone)
	_results_lock.unlock()
	if result.is_empty():
		result = _cache.get(_cache_key(zone), {})
	if result.is_empty():
		result = ZoneBuilder.build(sampler, zone, true, vegetation_density)
	return result


func _finish_one_task() -> void:
	for zone: Vector2i in _tasks.keys():
		var task: int = _tasks[zone]
		if task >= 0 and not WorkerThreadPool.is_task_completed(task):
			continue
		_finish_zone(zone, _take_result_now(zone))
		return


func _finish_zone(zone: Vector2i, result: Dictionary) -> void:
	if _cache.size() >= CACHE_LIMIT:
		_cache.erase(_cache.keys()[0])
	_cache[_cache_key(zone)] = result
	var node: Node3D = _create_zone_node(zone, result)
	add_child(node)
	_zones[zone] = node
	if _far_tiles.has(zone):
		_far_tiles[zone].visible = false
	zone_loaded.emit(zone)


func _unload_zone(zone: Vector2i) -> void:
	if _zones.has(zone):
		_zones[zone].queue_free()
		_zones.erase(zone)
		_harvest_spots.erase(zone)
	if _far_tiles.has(zone):
		_far_tiles[zone].visible = true
	zone_unloaded.emit(zone)


func _zone_scene_path(zone: Vector2i) -> String:
	return world_data.zone_scene_pattern.format({"x": zone.x, "z": zone.y})


func _create_zone_node(zone: Vector2i, result: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Zone_%d_%d" % [zone.x, zone.y]
	var terrain: Dictionary = result.terrain
	root.add_child(_mesh_node("Terrain", _array_mesh(terrain), world_data.terrain_material))
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Collision"
	var ground: CollisionShape3D = CollisionShape3D.new()
	var faces: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	faces.set_faces(terrain.vertices)
	ground.shape = faces
	body.add_child(ground)
	var trunk_shapes: Dictionary[String, CollisionShape3D] = {}
	for i: int in result.colliders.size():
		var trunk: Vector4 = result.colliders[i]
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = _trunk_shape(trunk.w)
		shape.position = Vector3(trunk.x, trunk.y + ZoneBuilder.TRUNK_HEIGHT * 0.5, trunk.z)
		body.add_child(shape)
		if not result.collider_ids[i].is_empty():
			trunk_shapes[result.collider_ids[i]] = shape
	root.add_child(body)
	var paths: Dictionary = result.paths
	if not (paths.ground.vertices as PackedVector3Array).is_empty():
		var path_node: MeshInstance3D = _mesh_node("Paths", _array_mesh(paths.ground), _path_material())
		path_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # sonst dunkler Strich am Rand
		root.add_child(path_node)
	if not (paths.palette.vertices as PackedVector3Array).is_empty():
		root.add_child(_mesh_node("Rails", _array_mesh(paths.palette), PaletteMesh.PALETTE_MATERIAL))
	if not (paths.water.vertices as PackedVector3Array).is_empty():
		root.add_child(_mesh_node("Streams", _array_mesh(paths.water), world_data.water_material))
	_harvest_spots[zone] = _add_scatter(root, result, trunk_shapes)
	var scene_path: String = _zone_scene_path(zone)
	if ResourceLoader.exists(scene_path):
		var scene: PackedScene = ResourceLoader.load_threaded_get(scene_path) as PackedScene \
			if ResourceLoader.load_threaded_get_status(scene_path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE \
			else load(scene_path) as PackedScene
		if scene != null:
			root.add_child(scene.instantiate())
	return root


# Setzt den Bewuchs einer Zone. Gibt die abbaubaren Objekte (HarvestSpot) zurück.
func _add_scatter(root: Node3D, result: Dictionary, trunk_shapes: Dictionary[String, CollisionShape3D]) -> Array:
	var spots: Array[HarvestSpot] = []
	var scatter: Dictionary = result.scatter
	for key: String in scatter:
		var parts: PackedStringArray = key.split(":")
		var layer: ScatterLayer = world_data.scatter_layers[int(parts[0])]
		var transforms: Array = scatter[key]
		# Der Node steht in der Mitte seines Blocks: Die Sichtweite wird ab dieser Stelle gemessen.
		var center: Vector3 = Vector3.ZERO
		for transform: Transform3D in transforms:
			center += transform.origin
		center /= transforms.size()
		var ids: PackedStringArray = result.spot_ids.get(key, PackedStringArray())
		var first_spot: int = spots.size()
		for i: int in ids.size():
			var spot := HarvestSpot.new()
			spot.id = ids[i]
			spot.data = layer.harvest
			spot.scene = layer.scenes[int(parts[1])]
			spot.transform = transforms[i]
			spot.shape = trunk_shapes.get(ids[i])
			spots.append(spot)
		for stage: MeshBaker.Stage in _layer_stages[int(parts[0])][int(parts[1])]:
			var multimesh: MultiMesh = MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = stage.mesh
			multimesh.instance_count = transforms.size()
			for i: int in transforms.size():
				multimesh.set_instance_transform(i, (transforms[i] as Transform3D).translated(-center))
			var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
			instance.name = "%s_%s_%d" % [layer.name, key.replace(":", "_"), int(stage.begin)]
			instance.position = center
			instance.multimesh = multimesh
			instance.set_meta(&"own_distance", layer.visibility_distance)
			instance.set_meta(&"stage_begin", stage.begin)
			instance.set_meta(&"stage_end", stage.end)
			_apply_visibility(instance)
			if layer.follows_vegetation_setting and not small_plant_shadows:
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(instance)
			for i: int in ids.size():  # jede Stufe (nah, Fernbild) zeichnet das Objekt mit
				spots[first_spot + i].add_drawing(multimesh, i, center)
	return spots


# Setzt, von wo bis wo ein Streu-Block sichtbar ist. Der Wechsel nah → Fernbild folgt dem Profil-Faktor;
# nur der äusserste Rand wird weich ausgeblendet (Ausblenden kostet Leistung).
func _apply_visibility(instance: MultiMeshInstance3D) -> void:
	var limit: float = _visibility_for(float(instance.get_meta(&"own_distance", 0.0)))
	var stage_end: float = float(instance.get_meta(&"stage_end", 0.0)) * detail_distance_factor
	instance.visibility_range_begin = float(instance.get_meta(&"stage_begin", 0.0)) * detail_distance_factor
	if stage_end > 0.0 and stage_end < limit:
		instance.visibility_range_end = stage_end
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	else:
		instance.visibility_range_end = limit
		instance.visibility_range_end_margin = 10.0
		instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


# Sichtweite eines Streu-Blocks: eigene Weite der Schicht × Profil-Faktor, sonst die Ladeweite.
func _visibility_for(own_distance: float) -> float:
	if own_distance <= 0.0:
		return load_distance
	return minf(own_distance * detail_distance_factor, load_distance)


func _build_far_landscape() -> void:
	var count: int = world_data.zone_count()
	var ring: int = world_data.far_ring_zones
	for x: int in range(-ring, count + ring):
		for z: int in range(-ring, count + ring):
			var zone: Vector2i = Vector2i(x, z)
			var key: String = "%s|far|%d|%d" % [world_data.resource_path, x, z]
			if not _cache.has(key):
				_cache[key] = ZoneBuilder.build(sampler, zone, false, 0.0)
			var tile: MeshInstance3D = _mesh_node("Far_%d_%d" % [x, z],
				_array_mesh(_cache[key].terrain), world_data.terrain_material)
			tile.position.y = -FAR_TERRAIN_DROP
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(tile)
			_far_tiles[zone] = tile


func _build_lakes() -> void:
	for hill: TerrainHill in world_data.hills:
		if not hill.has_water:
			continue
		var disc: CylinderMesh = CylinderMesh.new()  # nur der Deckel: eine runde Wasserfläche
		disc.top_radius = hill.radius
		disc.height = 0.01
		disc.radial_segments = 48
		disc.rings = 0
		disc.cap_bottom = false
		var lake: MeshInstance3D = _mesh_node("Lake_" + hill.name, disc, world_data.water_material)
		lake.position = Vector3(hill.center.x, hill.water_level, hill.center.y)
		add_child(lake)


func _trunk_shape(radius: float) -> CylinderShape3D:
	var key: float = snappedf(radius, 0.05)
	if not _trunk_shapes.has(key):
		var shape: CylinderShape3D = CylinderShape3D.new()
		shape.radius = key
		shape.height = ZoneBuilder.TRUNK_HEIGHT
		_trunk_shapes[key] = shape
	return _trunk_shapes[key]


# Wege nutzen das Boden-Material, aber zur Kamera hin versetzt (Uniform «view_offset» im Boden-Shader).
func _path_material() -> Material:
	if _path_material_cache == null:
		_path_material_cache = world_data.terrain_material
		if world_data.terrain_material is ShaderMaterial:
			var material: ShaderMaterial = world_data.terrain_material.duplicate() as ShaderMaterial
			material.set_shader_parameter(&"view_offset", world_data.path_view_offset)
			_path_material_cache = material
	return _path_material_cache


# Mesh aus den Listen von ZoneBuilder. Je nachdem, was vorhanden ist: Farben (colors), UVs (uvs) und
# zusätzliche Werte (custom0, je 4 Zahlen pro Ecke – beim Boden die Anteile der Schichten 4–7).
static func _array_mesh(source: Dictionary) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = source.vertices
	arrays[Mesh.ARRAY_NORMAL] = source.normals
	var flags: int = 0
	if source.has("colors"):
		arrays[Mesh.ARRAY_COLOR] = source.colors
	if source.has("uvs"):
		arrays[Mesh.ARRAY_TEX_UV] = source.uvs
	if source.has("custom0"):
		arrays[Mesh.ARRAY_CUSTOM0] = source.custom0
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return mesh


static func _mesh_node(node_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.material_override = material
	return node
