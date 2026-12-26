# Lädt die Welt in Zonen: Zonen in der Nähe eines Spielers werden geladen, entfernte wieder entladen.
#
# - Die Zone, in der ein Spieler steht, wird sofort geladen (er soll nie ins Leere fallen),
#   Nachbarzonen im Hintergrund (WorkerThreadPool), höchstens eine fertige Zone pro Bild.
# - Weit herum (far_distance) liegt eine grobe Fernlandschaft mit den Seen, auch über den Rand der Welt hinaus.
# - Im offenen Land gehören auch die Dörfer zu den Zonen (Settlement); sie wachsen mit den Spieltagen.
# - Grundstücke der Spieler (set_lot) ändern den Boden im laufenden Spiel: Die betroffenen Zonen werden im Hintergrund neu
#   gerechnet und dann ausgetauscht; Dorf, Leute und Häuser bleiben dabei stehen.
# - Auf dem Server (auch Solo) zählen alle Spieler, damit Bauregeln überall die Umgebung kennen.
# Spielobjekte (Figuren, Sammelstellen …) sind NICHT Teil der Zonen – sie bleiben immer geladen.
class_name WorldStreamer
extends Node3D

signal zone_loaded(zone: Vector2i)
signal zone_unloaded(zone: Vector2i)

## Körper mit dem Boden (und den Baumstämmen) einer Zone.
const GROUND_GROUP: StringName = &"ground_bodies"
## Entladen erst, wenn eine Zone so viel weiter weg ist als load_distance (verhindert Hin und Her).
const PATH_SHADER: Shader = preload("res://assets/materials/terrain_path.gdshader")
const UNLOAD_MARGIN: float = 64.0
## Fernboden liegt etwas tiefer, damit er nie durch den nahen Boden schimmert.
const FAR_TERRAIN_DROP: float = 0.5
## Netz einer Seefläche: Breite der Ringe (Meter) und Stücke rundherum.
const LAKE_RING_WIDTH: float = 2.5
const LAKE_SEGMENTS: int = 72
## Zwischenspeicher fertig berechneter Zonen (z. B. für viele Tests nacheinander).
const CACHE_LIMIT: int = 48
## So viele Zonen entstehen höchstens gleichzeitig im Hintergrund. Mehr wäre langsamer: Solange man aus dem Editor
## spielt, warten GDScript-Threads bei jedem Zugriff auf ein Objekt aufeinander.
const ZONE_TASKS: int = 4
## So viele Stücke der Fernlandschaft entstehen gleichzeitig, sobald keine Zone mehr wartet.
const FAR_TASKS: int = 4

## Ist sonst nichts los, wird so oft geschaut, welche Zonen nah oder fern sind (Bilder).
const SCAN_FRAMES: int = 15

@export var world_data: WorldData
## Zonen näher als diese Entfernung (m) werden geladen. Das Grafikprofil setzt den Wert.
@export_range(100.0, 2000.0, 10.0, "suffix:m") var load_distance: float = 400.0
## Dichte von Gras und Blumen (0–1). Das Grafikprofil setzt den Wert.
@export_range(0.0, 1.0, 0.05) var vegetation_density: float = 1.0
## Schatten für Gras und Blumen (teuer, wirkt aber satter).
@export var small_plant_shadows: bool = false
## Weiter weg wirft das Fernbild eines Baums den Schatten statt des vollen Modells (Grafikprofil).
@export_range(10.0, 200.0, 5.0) var detailed_shadow_distance: float = 40.0
## Sichtweite von Gras und Blumen × Faktor (Grafikprofil).
@export_range(0.1, 3.0, 0.05) var detail_distance_factor: float = 1.0
## So weit herum liegt die grobe Fernlandschaft.
@export_range(500.0, 4000.0, 50.0, "suffix:m") var far_distance: float = 1500.0

# Teile der nahen Stufe eines Baums (siehe _add_scatter).
enum ShadowPart { ALL, NEAR, FAR, FAR_SHADOW }

var sampler: TerrainSampler

var _started: bool = false
var _frames_to_scan: int = 0
var _zones: Dictionary[Vector2i, Node3D] = {}
# Abbaubare Bäume und Steine je geladener Zone (für HarvestField).
var _harvest_spots: Dictionary[Vector2i, Array] = {}
# Boden der geladenen Zonen als Zahlen (für GroundCover).
var _grounds: Dictionary[Vector2i, Dictionary] = {}
var _far_tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var _far_lakes: Dictionary[Vector2i, Array] = {}
var _far_tasks: Dictionary[Vector2i, int] = {}
var _far_results: Dictionary[Vector2i, Dictionary] = {}
# Bodenstücke, deren Kollision noch fehlt: [StaticBody3D, Dreiecke].
var _waiting_collision: Array[Array] = []
var _path_material_cache: Material = null
var _tasks: Dictionary[Vector2i, int] = {}
var _path_surface: PathSurface
var _results: Dictionary[Vector2i, Dictionary] = {}
var _results_lock: Mutex = Mutex.new()
# Geladene Zonen, deren Boden sich geändert hat.
var _outdated: Dictionary[Vector2i, bool] = {}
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
	for zone: Vector2i in _far_tasks:
		WorkerThreadPool.wait_for_task_completion(_far_tasks[zone])
	_far_tasks.clear()


## Höhe des begehbaren Bodens an (x, z), auch wenn die Zone gerade nicht geladen ist.
func height_at(x: float, z: float) -> float:
	prepare()
	return ZoneBuilder.surface_height(sampler, x, z)


## So viel höher als der begehbare Boden liegt hier die Wegfläche oder das Pflaster (0 = keins von beiden).
func path_lift_at(x: float, z: float) -> float:
	prepare()
	return _path_surface.lift_at(x, z)


## Grundstück anlegen oder ändern (gleiche Kennung = ersetzen).
func set_lot(lot: TerrainLot) -> void:
	prepare()
	_change_lots(lot.id, lot)


func remove_lot(id: String) -> void:
	prepare()
	if sampler.lots.has(id):
		_change_lots(id, null)


func _change_lots(id: String, lot: TerrainLot) -> void:
	var lots: Dictionary[String, TerrainLot] = sampler.lots.duplicate()
	var areas: Array[Rect2] = []
	if lots.has(id):
		areas.append(lots[id].area())
		lots.erase(id)
	if lot != null:
		areas.append(lot.area())
		lots[id] = lot
	sampler.set_lots(lots)
	_path_surface = PathSurface.new(sampler)
	_frames_to_scan = 0
	for zone: Vector2i in _zones:
		for area: Rect2 in areas:
			if area.intersects(world_data.zone_rect(zone)):
				_outdated[zone] = true


## Wird gerade noch Boden neu gerechnet? (für Tests und Bilder)
func is_refreshing() -> bool:
	return not _outdated.is_empty()


## Punkt auf den Boden gesetzt (plus «lift» Meter).
func ground_position(position: Vector3, lift: float = 0.0) -> Vector3:
	return Vector3(position.x, height_at(position.x, position.z) + lift, position.z)


func is_loaded_at(position: Vector3) -> bool:
	return _zones.has(world_data.zone_of(position))


## Anteil der Zonen bis «distance» Meter um die Spieler, die schon stehen (0–1).
func loaded_share(distance: float) -> float:
	var wanted: Array[Vector2i] = _zones_near(_focus_positions(), minf(distance, load_distance), 0)
	if not _started or wanted.is_empty():
		return 0.0
	return float(wanted.filter(func(zone: Vector2i) -> bool: return _zones.has(zone)).size()) / wanted.size()


func loaded_zones() -> Array[Vector2i]:
	return _zones.keys()


## Abbaubare Bäume und Steine einer geladenen Zone.
func harvest_spots_of(zone: Vector2i) -> Array:
	return _harvest_spots.get(zone, [])


## Boden einer geladenen Zone als Zahlen: {"rect": Rect2, "terrain": Dictionary} (leer = nicht geladen).
func zone_result(zone: Vector2i) -> Dictionary:
	return _grounds.get(zone, {})


## Lädt die Zone an dieser Stelle sofort (z. B. nach einem Sprung an einen anderen Ort).
func ensure_loaded_at(position: Vector3) -> void:
	var zone: Vector2i = world_data.zone_of(position)
	if not _zones.has(zone):
		_frames_to_scan = 0
		_finish_zone(zone, _take_result_now(zone))
		_add_all_collision(_zones[zone])  # wer hier steht, soll sofort Boden unter den Füssen haben
	elif not _waiting_collision.is_empty():
		_add_all_collision(_zones[zone])


func set_load_distance(meters: float) -> void:
	load_distance = meters
	_frames_to_scan = 0
	for zone: Node3D in _zones.values():
		for multimesh: MultiMeshInstance3D in zone.find_children("*", "MultiMeshInstance3D", true, false):
			_apply_visibility(multimesh)


## Neue Bewuchs-Dichte: geladene Zonen werden neu aufgebaut.
func set_vegetation_density(value: float) -> void:
	if is_equal_approx(value, vegetation_density):
		return
	vegetation_density = value
	_frames_to_scan = 0
	for zone: Vector2i in _zones.keys():
		_unload_zone(zone)


func _update() -> void:
	var focus: Array[Vector3] = _focus_positions()
	for position: Vector3 in focus:
		ensure_loaded_at(position)
	_add_next_collision()
	_frames_to_scan -= 1
	if _finish_one_task() or _finish_far_task():
		_frames_to_scan = 0  # ein Platz ist frei: gleich das nächste Stück beginnen
	if _frames_to_scan > 0:
		return
	_frames_to_scan = SCAN_FRAMES
	for zone: Vector2i in _outdated:
		if not _tasks.has(zone):
			_start_task(zone)
	for zone: Vector2i in _zones_near(focus, load_distance, 0):
		if _tasks.size() >= ZONE_TASKS:
			break
		if not _zones.has(zone) and not _tasks.has(zone):
			_start_task(zone)
	for zone: Vector2i in _zones.keys():
		if _distance_to_zone(focus, zone) > load_distance + UNLOAD_MARGIN:
			_unload_zone(zone)
	_update_far_landscape(focus)


# Zonen, die näher als «reach» bei einem der Punkte liegen – die nächsten zuerst. margin: Zonen über den Weltrand hinaus.
func _zones_near(focus: Array[Vector3], reach: float, margin: int) -> Array[Vector2i]:
	var first: int = -world_data.wild_zones() - margin
	var last: int = world_data.zone_count() + world_data.wild_zones() - 1 + margin
	var steps: int = ceili(reach / world_data.zone_size)
	var distances: Dictionary[Vector2i, float] = {}
	for position: Vector3 in focus:
		var middle: Vector2i = world_data.zone_of(position)
		for x: int in range(maxi(middle.x - steps, first), mini(middle.x + steps, last) + 1):
			for z: int in range(maxi(middle.y - steps, first), mini(middle.y + steps, last) + 1):
				var zone: Vector2i = Vector2i(x, z)
				if not distances.has(zone):
					var distance: float = _distance_to_zone(focus, zone)
					if distance <= reach:
						distances[zone] = distance
	var result: Array[Vector2i] = distances.keys()
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return distances[a] < distances[b])
	return result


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
	var lots: PackedStringArray = []
	for lot: TerrainLot in sampler.lots_in(world_data.zone_rect(zone)):
		lots.append(lot.fingerprint())
	lots.sort()
	return "%s|%d|%d|%.2f|%s" % [world_data.resource_path, zone.x, zone.y, vegetation_density, ";".join(lots)]


func _start_task(zone: Vector2i) -> void:
	var scene_path: String = _zone_scene_path(zone)
	if ResourceLoader.exists(scene_path):
		ResourceLoader.load_threaded_request(scene_path)
	if _cache.has(_cache_key(zone)):
		_store_result(zone, _cache[_cache_key(zone)])
		_tasks[zone] = -1
		return
	var density: float = vegetation_density
	var copy: TerrainSampler = sampler.for_thread()
	var key: String = _cache_key(zone)
	_tasks[zone] = WorkerThreadPool.add_task(func() -> void:
		var result: Dictionary = ZoneBuilder.build(copy, zone, true, density)
		result.key = key
		_store_result(zone, result), false, "Zone %s" % zone)


func _store_result(zone: Vector2i, result: Dictionary) -> void:
	_results_lock.lock()
	_results[zone] = result
	_results_lock.unlock()


# must_have = false: leer, wenn der Boden sich seit dem Rechnen geändert hat (dann wird später neu gerechnet).
func _take_result_now(zone: Vector2i, must_have: bool = true) -> Dictionary:
	if _tasks.has(zone) and _tasks[zone] >= 0:
		WorkerThreadPool.wait_for_task_completion(_tasks[zone])
	_tasks.erase(zone)
	_results_lock.lock()
	var result: Dictionary = _results.get(zone, {})
	_results.erase(zone)
	_results_lock.unlock()
	var key: String = _cache_key(zone)
	if not result.is_empty() and result.key != key:
		result = {}
	if result.is_empty():
		result = _cache.get(key, {})
	if result.is_empty() and must_have:
		result = ZoneBuilder.build(sampler, zone, true, vegetation_density)
		result.key = key
	return result


# Stellt höchstens eine fertige Zone auf. true = eine war fertig.
func _finish_one_task() -> bool:
	for zone: Vector2i in _tasks.keys():
		var task: int = _tasks[zone]
		if task >= 0 and not WorkerThreadPool.is_task_completed(task):
			continue
		var result: Dictionary = _take_result_now(zone, false)
		if not result.is_empty():
			_finish_zone(zone, result)
		return true
	return false


func _finish_zone(zone: Vector2i, result: Dictionary) -> void:
	if _cache.size() >= CACHE_LIMIT:
		_cache.erase(_cache.keys()[0])
	_cache[result.key] = result
	_outdated.erase(zone)
	if _zones.has(zone):
		zone_unloaded.emit(zone)  # Bewuchs und Kleinkram vergessen die alten Stellen
		for old: Node in _zones[zone].get_meta(&"landscape"):
			_zones[zone].remove_child(old)
			old.queue_free()
		_add_landscape(_zones[zone], zone, result)
		_add_all_collision(_zones[zone])
	else:
		var node: Node3D = _create_zone_node(zone, result)
		add_child(node)
		_zones[zone] = node
	_grounds[zone] = {"rect": result.rect, "terrain": result.terrain}
	if _far_tiles.has(zone):
		_far_tiles[zone].visible = false
	zone_loaded.emit(zone)


func _unload_zone(zone: Vector2i) -> void:
	if _zones.has(zone):
		_zones[zone].queue_free()
		_zones.erase(zone)
		_harvest_spots.erase(zone)
		_grounds.erase(zone)
		_outdated.erase(zone)
	if _far_tiles.has(zone):
		_far_tiles[zone].visible = true
	zone_unloaded.emit(zone)


func _zone_scene_path(zone: Vector2i) -> String:
	return world_data.zone_scene_pattern.format({"x": zone.x, "z": zone.y})


func _create_zone_node(zone: Vector2i, result: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Zone_%d_%d" % [zone.x, zone.y]
	_add_landscape(root, zone, result)
	var scene_path: String = _zone_scene_path(zone)
	if ResourceLoader.exists(scene_path):
		var scene: PackedScene = ResourceLoader.load_threaded_get(scene_path) as PackedScene \
			if ResourceLoader.load_threaded_get_status(scene_path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE \
			else load(scene_path) as PackedScene
		if scene != null:
			root.add_child(scene.instantiate())
	if sampler.planner != null and sampler.is_wild(world_data.zone_rect(zone).get_center().x, world_data.zone_rect(zone).get_center().y):
		for plan: SettlementPlan in sampler.planner.settlements_in(world_data.zone_rect(zone)):
			root.add_child(Settlement.create(plan, world_data.wildland))
	return root


# Boden, Wege, Bäche und Bewuchs – alles, was aus Zahlen entsteht und bei einem neuen Grundstück ausgetauscht wird.
func _add_landscape(root: Node3D, zone: Vector2i, result: Dictionary) -> void:
	var before: Array[Node] = root.get_children()
	var terrain: Dictionary = result.terrain
	root.add_child(_mesh_node("Terrain", _array_mesh(terrain), world_data.terrain_material))
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Collision"
	body.add_to_group(GROUND_GROUP)
	for faces: PackedVector3Array in result.collision:
		_waiting_collision.append([body, faces])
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
	root.set_meta(&"landscape", root.get_children().filter(func(child: Node) -> bool: return not child in before))


# Die Kollision des Bodens kommt stückweise dazu: ein Stück pro Bild.
func _add_next_collision() -> void:
	while not _waiting_collision.is_empty():
		var next: Array = _waiting_collision.pop_front()
		if is_instance_valid(next[0]) and not (next[0] as Node).is_queued_for_deletion():
			_add_ground_shape(next[0], next[1])
			return


# Alle fehlenden Stücke einer Zone sofort.
func _add_all_collision(zone_node: Node3D) -> void:
	var body: StaticBody3D = zone_node.get_node("Collision")
	for index: int in range(_waiting_collision.size() - 1, -1, -1):
		if is_same(_waiting_collision[index][0], body):
			_add_ground_shape(body, _waiting_collision[index][1])
			_waiting_collision.remove_at(index)


func _add_ground_shape(body: StaticBody3D, faces: PackedVector3Array) -> void:
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var ground: CollisionShape3D = CollisionShape3D.new()
	ground.shape = shape
	body.add_child(ground)


# Setzt den Bewuchs einer Zone. Gibt die abbaubaren Objekte (HarvestSpot) zurück.
func _add_scatter(root: Node3D, result: Dictionary, trunk_shapes: Dictionary[String, CollisionShape3D]) -> Array:
	var spots: Array[HarvestSpot] = []
	var scatter: Dictionary = result.scatter
	for key: String in scatter:
		var parts: PackedStringArray = key.split(":")
		var layer: ScatterLayer = world_data.scatter_layers[int(parts[0])]
		var transforms: Array = scatter[key]
		var center: Vector3 = result.centers[key]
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
		var has_shadow: bool = small_plant_shadows or not layer.follows_vegetation_setting
		var stages: Array = _layer_stages[int(parts[0])][int(parts[1])]
		var drawn: Array[MultiMesh] = []
		for stage: MeshBaker.Stage in stages:
			var multimesh: MultiMesh = MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = stage.mesh
			multimesh.instance_count = transforms.size()
			multimesh.buffer = result.buffers[key]
			drawn.append(multimesh)
			for i: int in ids.size():  # jede Stufe (nah, Fernbild) zeichnet das Objekt mit
				spots[first_spot + i].add_drawing(multimesh, i, center)
		for index: int in stages.size():
			var node_name: String = "%s_%s_%d" % [layer.name, key.replace(":", "_"), int(stages[index].begin)]
			var sets: Array[Array] = [[drawn[index], ShadowPart.ALL, has_shadow]]
			if has_shadow and index == 0 and stages.size() > 1:
				# Nahe Stufe eines Baums: vorne mit eigenem Schatten, weiter hinten wirft ihn das Fernbild.
				sets = [[drawn[0], ShadowPart.NEAR, true], [drawn[0], ShadowPart.FAR, false], [drawn[-1], ShadowPart.FAR_SHADOW, true]]
			for part: Array in sets:
				var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
				instance.name = node_name + ["", "", "_fern", "_schatten"][part[1]]
				instance.position = center
				instance.multimesh = part[0]
				instance.set_meta(&"own_distance", layer.visibility_distance)
				instance.set_meta(&"stage_begin", stages[index].begin)
				instance.set_meta(&"stage_end", stages[index].end)
				instance.set_meta(&"shadow_part", part[1])
				if not part[2]:
					instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				elif part[1] == ShadowPart.FAR_SHADOW:
					instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				_apply_visibility(instance)
				root.add_child(instance)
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
	match int(instance.get_meta(&"shadow_part", ShadowPart.ALL)):
		ShadowPart.NEAR:
			if detailed_shadow_distance < instance.visibility_range_end:
				instance.visibility_range_end = detailed_shadow_distance
				instance.visibility_range_end_margin = 0.0
				instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		ShadowPart.FAR, ShadowPart.FAR_SHADOW:
			instance.visible = detailed_shadow_distance < instance.visibility_range_end
			instance.visibility_range_begin = detailed_shadow_distance


# Sichtweite eines Streu-Blocks: eigene Weite der Schicht × Profil-Faktor, sonst die Ladeweite.
func _visibility_for(own_distance: float) -> float:
	if own_distance <= 0.0:
		return load_distance
	return minf(own_distance * detail_distance_factor, load_distance)


# Stellt höchstens ein fertiges Stück der Fernlandschaft auf. true = eines war fertig.
func _finish_far_task() -> bool:
	for zone: Vector2i in _far_tasks.keys():
		if WorkerThreadPool.is_task_completed(_far_tasks[zone]):
			WorkerThreadPool.wait_for_task_completion(_far_tasks[zone])
			_far_tasks.erase(zone)
			_results_lock.lock()
			var result: Dictionary = _far_results[zone]
			_far_results.erase(zone)
			_results_lock.unlock()
			_add_far_tile(zone, result)
			return true
	return false


# Grobe Landschaft in der Ferne: entsteht im Hintergrund, die nächsten Stücke zuerst.
func _update_far_landscape(focus: Array[Vector3]) -> void:
	for zone: Vector2i in _far_tiles.keys():
		if _distance_to_zone(focus, zone) > far_distance + world_data.zone_size:
			_far_tiles[zone].queue_free()
			_far_tiles.erase(zone)
	for zone: Vector2i in _far_lakes.keys():
		if _distance_to_zone(focus, zone) > far_distance + world_data.zone_size:
			for lake: Node3D in _far_lakes[zone]:
				lake.queue_free()
			_far_lakes.erase(zone)
	_add_next_lake(focus)
	if _far_tasks.size() >= FAR_TASKS or not _tasks.is_empty():
		return
	for zone: Vector2i in _zones_near(focus, far_distance, world_data.far_ring_zones):
		if _far_tiles.has(zone) or _far_tasks.has(zone):
			continue
		_far_tasks[zone] = WorkerThreadPool.add_task(func() -> void:
			var result: Dictionary = ZoneBuilder.build(sampler.for_thread(), zone, false, 0.0)
			_results_lock.lock()
			_far_results[zone] = result
			_results_lock.unlock(), false, "Fernlandschaft %s" % zone)
		if _far_tasks.size() >= FAR_TASKS:
			return


func _add_far_tile(zone: Vector2i, result: Dictionary) -> void:
	var tile: MeshInstance3D = _mesh_node("Far_%d_%d" % [zone.x, zone.y], _array_mesh(result.terrain), world_data.terrain_material)
	tile.position.y = -FAR_TERRAIN_DROP
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.visible = not _zones.has(zone)
	add_child(tile)
	_far_tiles[zone] = tile


# Seen warten nicht auf die Landschaft: der nächste zuerst, damit niemand vor einem trockenen Seebecken steht.
# Höchstens einer pro Aufruf, sonst stockt das Bild.
func _add_next_lake(focus: Array[Vector3]) -> void:
	for zone: Vector2i in _zones_near(focus, far_distance, world_data.far_ring_zones):
		if _far_lakes.has(zone):
			continue
		var lakes: Array[Node3D] = []
		var rect: Rect2 = world_data.zone_rect(zone)
		for hill: TerrainHill in sampler.lakes_in(rect):
			if rect.has_point(hill.center):
				lakes.append(_add_lake(hill))
		_far_lakes[zone] = lakes
		if not lakes.is_empty():
			return


func _add_lake(hill: TerrainHill) -> Node3D:
	var lake: MeshInstance3D = _mesh_node("Lake_" + hill.name, _lake_mesh(hill.radius), world_data.water_material)
	lake.position = Vector3(hill.center.x, hill.water_level, hill.center.y)
	add_child(lake)
	return lake


# Runde Wasserfläche aus Ringen, fein genug für die Dünung. Farbe 0 sagt dem Shader «See, keine Strömung».
static func _lake_mesh(radius: float) -> ArrayMesh:
	var vertices: PackedVector3Array = [Vector3.ZERO]
	var indices: PackedInt32Array = []
	var rings: int = ceili(radius / LAKE_RING_WIDTH)
	for ring: int in range(1, rings + 1):
		for step: int in LAKE_SEGMENTS:
			var spot: Vector2 = Vector2.from_angle(step * TAU / LAKE_SEGMENTS) * radius * ring / rings
			vertices.append(Vector3(spot.x, 0.0, spot.y))
	for step: int in LAKE_SEGMENTS:
		var next: int = (step + 1) % LAKE_SEGMENTS
		indices.append_array([0, 1 + step, 1 + next])
		for ring: int in rings - 1:
			var inner: int = 1 + ring * LAKE_SEGMENTS
			var outer: int = inner + LAKE_SEGMENTS
			indices.append_array([inner + step, outer + step, outer + next, inner + step, outer + next, inner + next])
	var normals: PackedVector3Array = []
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	var colors: PackedColorArray = []
	colors.resize(vertices.size())
	colors.fill(Color(0, 0, 0, 0))
	return _array_mesh({"vertices": vertices, "normals": normals, "colors": colors, "indices": indices})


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
			material.shader = PATH_SHADER
			material.set_shader_parameter(&"view_offset", world_data.path_view_offset)
			material.set_shader_parameter(&"earth_layer", world_data.ground_layer_index(&"weg"))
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
	if source.has("uvs2"):
		arrays[Mesh.ARRAY_TEX_UV2] = source.uvs2
	if source.has("custom0"):
		arrays[Mesh.ARRAY_CUSTOM0] = source.custom0
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if source.has("indices"):
		arrays[Mesh.ARRAY_INDEX] = source.indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return mesh


static func _mesh_node(node_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.material_override = material
	return node
