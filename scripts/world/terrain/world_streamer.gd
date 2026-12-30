# Lädt die Welt in Zonen: Zonen in der Nähe eines Spielers werden geladen, entfernte wieder entladen.
#
# - Die Zone, in der ein Spieler steht, wird sofort geladen (er soll nie ins Leere fallen),
#   Nachbarzonen im Hintergrund (WorkerThreadPool), höchstens eine fertige Zone pro Bild. Auch die Nodes der Landschaft
#   entstehen dort; der Hauptthread hängt sie nur noch ein.
# - Kollision gibt es nur nahe bei den Spielern (COLLISION_DISTANCE, ZoneCollision).
# - Nichts davon bewegt sich, darum ist die Physik-Interpolation aus (STILL). Mit ihr kostet jeder neue Node rund 0,4 ms (E-110).
# - Weit herum (far_distance) liegt eine grobe Fernlandschaft mit den Seen, auch über den Rand der Welt hinaus.
# - Im offenen Land gehören auch die Dörfer zu den Zonen (Settlement); sie wachsen mit den Spieltagen.
# - Grundstücke der Spieler (set_lot) ändern den Boden im laufenden Spiel: Die betroffenen Zonen werden im Hintergrund neu
#   gerechnet und dann ausgetauscht; Dorf, Leute und Häuser bleiben dabei stehen.
# - Auf dem Server (auch Solo) zählen alle Spieler, damit Bauregeln überall die Umgebung kennen.
# - Der reine Server zeichnet nichts (is_drawn = false): Dort entstehen nur Kollision, Dörfer und die Stellen der Bäume.
# Spielobjekte (Figuren, Sammelstellen …) sind NICHT Teil der Zonen – sie bleiben immer geladen.
#
# Stellen: Wer von aussen fragt (height_at, zone_at …), meint Punkte der Szene. Der Node jeder Zone steht an ihrer Ecke, und alles darin zählt
# ab dort. Rückt die Szene der Figur nach (WorldPosition), verschiebt GameWorld die ganze Welt; hier ändert sich nur der Geländerechner
# (follow_origin).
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
## So viele fertig berechnete Zonen bleiben mindestens im Arbeitsspeicher (auch für viele Tests nacheinander).
const CACHE_LIMIT: int = 48
## So viele sind es neben den geladenen (Profil Max: rund 80): die, aus denen man eben kommt. Wer umkehrt, wartet nicht nochmals auf
## die Rechnung (E-123).
const CACHE_RESERVE: int = 24
## So viele Kacheln (64 m) merkt sich der Geländerechner höchstens, dann beginnt er neu. Das sind rund 16 Quadratkilometer.
const SAMPLER_TILES: int = 4000
## So viele Zonen entstehen höchstens gleichzeitig im Hintergrund. Mehr wäre langsamer: Solange man aus dem Editor
## spielt, warten GDScript-Threads bei jedem Zugriff auf ein Objekt aufeinander.
const ZONE_TASKS: int = 4
## Während man spielt, sind es weniger, damit der Prozessor Luft für das Spiel hat.
const ZONE_TASKS_PLAYING: int = 2
## So viele Stücke der Fernlandschaft entstehen gleichzeitig, sobald keine Zone mehr wartet.
const FAR_TASKS: int = 4

## Ist sonst nichts los, wird so oft geschaut, welche Zonen nah oder fern sind (Bilder).
const SCAN_FRAMES: int = 15
## So viele Zeichnungen (Baumgruppen mal Detailstufen) kommen pro Bild in die Welt.
const DRAWINGS_PER_PART: int = 30
## In Zonen bis zu dieser Entfernung (m) gibt es Boden und Stämme zum Anstossen.
const COLLISION_DISTANCE: float = 200.0
## In Zonen bis zu dieser Entfernung (m) gibt es die fein geteilten nahen Bäume (nur gescannte Natur). Muss grösser
## sein als die Entfernung, ab der das Fernbild übernimmt, plus ein halber Block. Wächst mit detail_distance_factor.
const NEAR_TREES_DISTANCE: float = 160.0
## So lange (Mikrosekunden) dürfen nahe Bäume pro Bild höchstens entstehen, mindestens aber eine Gruppe.
const NEAR_TREES_USEC: int = 1000
const STILL: Node.PhysicsInterpolationMode = Node.PHYSICS_INTERPOLATION_MODE_OFF

@export var world_data: WorldData
## Zonen näher als diese Entfernung (m) werden geladen. Das Grafikprofil setzt den Wert.
@export_range(100.0, 2000.0, 10.0, "suffix:m") var load_distance: float = 400.0
## Dichte von Gras und Blumen (0–1). Das Grafikprofil setzt den Wert.
@export_range(0.0, 1.0, 0.05) var vegetation_density: float = 1.0
## Kantenlänge der Blöcke, in denen Gras und Farn zusammen gezeichnet werden (Grafikprofil).
var plant_block: float = ZoneBuilder.CHUNK_SIZE
## Schatten für Gras und Blumen (teuer, wirkt aber satter).
@export var small_plant_shadows: bool = false
## Bäume werfen den Schatten ihrer nächstgröberen Stufe (Grafikprofil).
var simple_tree_shadows: bool = false
## Sichtweite von Gras und Blumen × Faktor (Grafikprofil).
@export_range(0.1, 3.0, 0.05) var detail_distance_factor: float = 1.0
## Schaut hier jemand zu? Der reine Server baut kein Bild auf, nur was für die Regeln zählt.
var is_drawn: bool = not LaunchMode.is_pure_server
## So weit herum liegt die grobe Fernlandschaft.
@export_range(500.0, 4000.0, 50.0, "suffix:m") var far_distance: float = 1500.0

var sampler: TerrainSampler
## Welches Land ums Tannental liegt. Ändern mit set_land().
var land: LandKey = LandKey.new()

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
var _collisions: Dictionary[Vector2i, ZoneCollision] = {}
# Zonen in der Nähe, deren Kollision noch nicht fertig ist – die nächste zuerst.
var _wanted_collisions: Array[Vector2i] = []
# Zonen, deren nahe Bäume noch fehlen: Aufträge für _add_near_group (Dictionary). Sie entstehen erst, wenn jemand in der Nähe ist.
var _near_trees: Dictionary[Vector2i, Array] = {}
var _waiting_near: Array[Dictionary] = []
var _path_material_cache: Material = null
var _tasks: Dictionary[Vector2i, int] = {}
var _path_surface: PathSurface
var _results: Dictionary[Vector2i, Dictionary] = {}  # Zone → {"result", "landscape"}, fertig aus dem Hintergrund
var _results_lock: Mutex = Mutex.new()
# Geladene Zonen, deren Boden sich geändert hat.
var _outdated: Dictionary[Vector2i, bool] = {}
# Neue Zonen entstehen über mehrere Bilder verteilt, sonst ruckelt es beim Laufen:
#   1. Bild: Häuser der Zone laden (_built), 2. Bild: Boden in die Welt, danach pro Bild ein Teil Bewuchs (_waiting_parts).
var _built: Dictionary = {}  # {"zone", "result", "node", "landscape"} oder leer
var _waiting_parts: Array[Array] = []  # [Zonen-Node, Teil des Bewuchses]
## Hinter dem Ladebild darf es ruckeln: Jede Zone kommt am Stück in die Welt, dafür ist sie schneller da.
var is_hurrying: bool = false
var _layers: Array[ScatterLayer] = []  # alle Streu-Schichten, bei gescannter Natur samt dem zusätzlichen Unterholz
var _layer_stages: Array[Array] = []  # pro Schicht und Szene: Liste von MeshBaker.Stage
var _layer_scenes: Array[Array] = []  # pro Schicht: die Szenen, die das Spiel wirklich zeigt
var _scanned_nature: bool = false
# Gras, Farn und Blumen rund um die Kamera.
var _plants: PlantBlocks

static var _cache: Dictionary[String, Dictionary] = {}


## Bereitet Höhenberechnung vor (Spielobjekte können danach auf den Boden gesetzt werden).
func prepare() -> void:
	if sampler == null:
		sampler = _new_sampler()
		_path_surface = PathSurface.new(sampler)


func _new_sampler() -> TerrainSampler:
	return TerrainSampler.new(world_data, WildPlanner.new(world_data, land) if world_data.wildland != null else null, WorldPosition.origin)


## Die Szene ist gerückt: ab jetzt zählen alle Stellen ab dem neuen Nullpunkt (WorldPosition.origin).
func follow_origin() -> void:
	if sampler == null:
		return
	sampler = sampler.copy_at(WorldPosition.origin)
	_path_surface = PathSurface.new(sampler)
	_frames_to_scan = 0
	if _plants != null:
		_plants.look_again()


## Zone an diesem Punkt der Szene.
func zone_at(position: Vector3) -> Vector2i:
	return world_data.zone_of(position.x + WorldPosition.origin.x, position.z + WorldPosition.origin.y)


## Fläche einer Zone in der Szene.
func zone_area(zone: Vector2i) -> Rect2:
	var rect: Rect2 = world_data.zone_rect(zone)
	return Rect2(rect.position - WorldPosition.origin, rect.size)


## Hier steht der Node einer Zone: an ihrer Ecke, gemessen ab der Mitte der Welt.
func corner_of(zone: Vector2i) -> Vector3:
	var corner: Vector2 = world_data.zone_rect(zone).position
	return Vector3(corner.x, 0.0, corner.y)


## Wechselt das Land ums Tannental (beim Laden eines Spielstands, beim Beitreten). Alles, was schon steht, entsteht neu.
func set_land(key: LandKey) -> void:
	if key.text() == land.text():
		return
	land = key
	if sampler == null:
		return
	_stop_tasks()
	_stop_far_tasks()
	if not _built.is_empty():
		_free_built_zone()
	for zone: Vector2i in _zones.keys():
		_unload_zone(zone)
	for tile: Node in _far_tiles.values():
		tile.queue_free()
	_far_tiles.clear()
	for lakes: Array in _far_lakes.values():
		for lake: Node in lakes:
			lake.queue_free()
	_far_lakes.clear()
	var before: TerrainSampler = sampler
	sampler = _new_sampler()
	sampler.keep_clear = before.keep_clear
	sampler.set_lots(before.lots)
	_path_surface = PathSurface.new(sampler)
	if _started:
		_bake_layers()  # im anderen Land können andere Bäume wachsen
	_frames_to_scan = 0


## Startet das Laden. keep_clear: Punkte (x, z, Radius), an denen keine Bäume wachsen sollen.
func start(keep_clear: Array[Vector3]) -> void:
	prepare()
	sampler.keep_clear = keep_clear
	_bake_layers()
	_path_material()  # im Hintergrund wird es nur noch gelesen
	_plants = PlantBlocks.new()
	_plants.name = "Plants"
	_plants.streamer = self
	add_child(_plants)
	_started = true
	_update()


# Meshes aller Streu-Objekte, je nach Profil aus den gemalten oder den gescannten Modellen.
func _bake_layers() -> void:
	_layers = world_data.scatter_layers + _extra_layers()
	_layer_stages.clear()
	_layer_scenes.clear()
	var regions: Array[LandRegion] = []
	if sampler.planner != null:
		regions = sampler.planner.config.regions
	for layer: ScatterLayer in _layers:
		var scenes: Array = layer.all_scenes(regions).map(_shown_scene)
		_layer_scenes.append(scenes)
		if not is_drawn:
			continue
		_layer_stages.append(scenes.map(func(scene: PackedScene) -> Array: return MeshBaker.bake(scene)))


func _extra_layers() -> Array[ScatterLayer]:
	var none: Array[ScatterLayer] = []
	return NatureSet.main().extra_layers if _scanned_nature else none


# Die Szene, die das Spiel für dieses Naturobjekt zeigt.
func _shown_scene(scene: PackedScene) -> PackedScene:
	return NatureSet.main().replacement(scene) if _scanned_nature else scene


## Gescannte statt gemalte Natur zeigen (Profil Ultra). Geladene Zonen werden neu aufgebaut.
func set_scanned_nature(enabled: bool) -> void:
	if enabled == _scanned_nature:
		return
	NatureSet.main().show_placed(get_parent(), enabled)  # Bäume unter den Spielobjekten, z. B. die alte Buche
	if not _started:
		_scanned_nature = enabled
		return
	_stop_tasks()  # sie lesen die Schichten, die gleich ausgetauscht werden
	_scanned_nature = enabled
	_bake_layers()
	_frames_to_scan = 0
	for zone: Vector2i in _zones.keys():
		_unload_zone(zone)


func _process(_delta: float) -> void:
	if _started:
		_update()


func _exit_tree() -> void:
	_stop_tasks()
	_stop_far_tasks()
	if not _built.is_empty():
		_free_built_zone()
	for entry: Array in _waiting_parts:
		if is_instance_valid(entry[1]) and not (entry[1] as Node).is_inside_tree():
			(entry[1] as Node).free()
	_waiting_parts.clear()


# Wartet auf alle Zonen, die gerade im Hintergrund entstehen, und wirft sie weg.
func _stop_tasks() -> void:
	for zone: Vector2i in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[zone])
	_tasks.clear()
	for ready_zone: Dictionary in _results.values():
		_free_landscape(ready_zone.landscape)
	_results.clear()


func _stop_far_tasks() -> void:
	for zone: Vector2i in _far_tasks:
		WorkerThreadPool.wait_for_task_completion(_far_tasks[zone])
	_far_tasks.clear()
	_far_results.clear()


## Zeigt das Spiel gerade gescannte statt gemalte Natur?
func shows_scans() -> bool:
	return _scanned_nature


## Höhe des begehbaren Bodens an (x, z), auch wenn die Zone gerade nicht geladen ist. Steht die Zone, liest die Funktion die fertigen
## Ecken ihrer Dreiecke, statt das Gelände neu zu rechnen (E-123). Das Ergebnis ist dasselbe.
func height_at(x: float, z: float) -> float:
	prepare()
	var zone: Vector2i = zone_at(Vector3(x, 0.0, z))
	if _grounds.has(zone) and not _outdated.has(zone):
		var ground: Dictionary = _grounds[zone]
		var corner: Vector2 = zone_area(zone).position
		return ZoneBuilder.grid_height(ground.terrain.vertices, ground.rect, world_data.grid_step, x - corner.x, z - corner.y)
	return ZoneBuilder.surface_height(sampler, x, z)


## Höhe des begehbaren Bodens an einer Stelle der Welt, auch wenn sie weit weg von der Szene liegt.
func height_of(place: WorldPosition) -> float:
	prepare()
	var origin: Vector2 = WorldShift.origin_for(place)
	if origin == WorldPosition.origin:
		return height_at(place.x - origin.x, place.z - origin.y)
	return ZoneBuilder.surface_height(sampler.copy_at(origin), place.x - origin.x, place.z - origin.y)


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
		areas.append(lots[id].seen_from(WorldPosition.origin).area())
		lots.erase(id)
	if lot != null:
		areas.append(lot.seen_from(WorldPosition.origin).area())
		lots[id] = lot
	sampler.set_lots(lots)
	_path_surface = PathSurface.new(sampler)
	_frames_to_scan = 0
	for zone: Vector2i in _zones:
		for area: Rect2 in areas:
			if area.intersects(zone_area(zone)):
				_outdated[zone] = true


## Wird gerade noch Boden neu gerechnet? (für Tests und Bilder)
func is_refreshing() -> bool:
	return not _outdated.is_empty()


## Punkt auf den Boden gesetzt (plus «lift» Meter).
func ground_position(position: Vector3, lift: float = 0.0) -> Vector3:
	return Vector3(position.x, height_at(position.x, position.z) + lift, position.z)


func is_loaded_at(position: Vector3) -> bool:
	return _zones.has(zone_at(position))


## Anteil der Zonen bis «distance» Meter um die Spieler, die schon stehen (0–1).
func loaded_share(distance: float) -> float:
	var wanted: Array[Vector2i] = _zones_near(_focus_positions(), minf(distance, load_distance))
	if not _started or wanted.is_empty():
		return 0.0
	return float(wanted.filter(_is_complete).size()) / wanted.size()


# Steht die Zone samt allem Bewuchs?
func _is_complete(zone: Vector2i) -> bool:
	var misses_near_trees: bool = not _near_trees.get(zone, []).is_empty() and _distance_to_zone(_focus_positions(), zone) <= _near_trees_reach()
	return _has_all_parts(zone) and _waiting_near.is_empty() and not misses_near_trees


func _has_all_parts(zone: Vector2i) -> bool:
	return _zones.has(zone) and not _waiting_parts.any(func(entry: Array) -> bool: return is_same(entry[0], _zones[zone]))


func loaded_zones() -> Array[Vector2i]:
	return _zones.keys()


## Abbaubare Bäume und Steine einer geladenen Zone.
func harvest_spots_of(zone: Vector2i) -> Array:
	return _harvest_spots.get(zone, [])


## Boden einer geladenen Zone als Zahlen, ab ihrer Ecke: {"zone", "rect": Rect2, "terrain": Dictionary} (leer = nicht geladen).
func zone_result(zone: Vector2i) -> Dictionary:
	return _grounds.get(zone, {})


## Lädt die Zone an dieser Stelle sofort (z. B. nach einem Sprung an einen anderen Ort).
func ensure_loaded_at(position: Vector3) -> void:
	var zone: Vector2i = zone_at(position)
	if not _zones.has(zone):
		_frames_to_scan = 0
		if not _built.is_empty() and _built.zone == zone:
			_place_built_zone()
		if not _zones.has(zone):
			_finish_zone(zone, _take_result_now(zone))
		_add_all_parts(_zones[zone])
		_add_all_near_groups(zone)
	if not _collisions[zone].is_complete():
		_collisions[zone].complete()  # wer hier steht, soll sofort Boden unter den Füssen haben


func set_load_distance(meters: float) -> void:
	load_distance = meters
	_frames_to_scan = 0
	for zone: Node3D in _zones.values():
		for multimesh: MultiMeshInstance3D in zone.find_children("*", "MultiMeshInstance3D", true, false):
			_apply_visibility(multimesh)
	if _plants != null:
		_plants.clear()


## Neue Bewuchs-Dichte oder andere Blöcke für Gras und Farn: geladene Zonen werden neu aufgebaut.
func set_vegetation_density(value: float, block: float = plant_block) -> void:
	if is_equal_approx(value, vegetation_density) and is_equal_approx(block, plant_block):
		return
	vegetation_density = value
	plant_block = block
	_frames_to_scan = 0
	for zone: Vector2i in _zones.keys():
		_unload_zone(zone)


func _update() -> void:
	var focus: Array[Vector3] = _focus_positions()
	for position: Vector3 in focus:
		ensure_loaded_at(position)
	_add_next_collision(is_hurrying)
	_add_next_part()
	if _waiting_parts.is_empty():
		_add_next_near_groups()
	_frames_to_scan -= 1
	if not _built.is_empty():
		var zone: Vector2i = _built.zone
		_place_built_zone()
		if is_hurrying and _zones.has(zone):
			_add_all_parts(_zones[zone])
	elif _waiting_parts.is_empty() and (_finish_one_task() or _finish_far_task()):
		_frames_to_scan = 0  # ein Platz ist frei: gleich das nächste Stück beginnen
	if _frames_to_scan > 0:
		return
	_frames_to_scan = SCAN_FRAMES
	_forget_far_land(focus)
	for zone: Vector2i in _outdated:
		if not _tasks.has(zone):
			_start_task(zone)
	for zone: Vector2i in _zones_near(focus, load_distance):
		if _tasks.size() >= (ZONE_TASKS if is_hurrying else ZONE_TASKS_PLAYING):
			break
		if not _zones.has(zone) and not _tasks.has(zone) and _built.get("zone") != zone:
			_start_task(zone)
	for zone: Vector2i in _zones.keys():
		if _distance_to_zone(focus, zone) > load_distance + UNLOAD_MARGIN:
			_unload_zone(zone)
	_wanted_collisions = _zones_near(focus, minf(COLLISION_DISTANCE, load_distance)).filter(
		func(zone: Vector2i) -> bool: return _collisions.has(zone) and not _collisions[zone].is_complete())
	_order_near_trees(focus)
	_update_far_landscape(focus)


# Auf einer langen Reise soll sich nichts ansammeln. Der Geländerechner beginnt schon bei jedem Nachrücken der Szene neu; auf einem
# Server ohne eigene Figur rückt sie nie nach, darum hier.
func _forget_far_land(focus: Array[Vector3]) -> void:
	if sampler.remembered_tiles() > SAMPLER_TILES:
		follow_origin()
	if sampler.planner != null:
		var places: Array[WorldPosition] = []
		places.assign(focus.map(WorldPosition.of))
		sampler.planner.forget_far(places)


# Zonen, die näher als «reach» bei einem der Punkte liegen – die nächsten zuerst.
func _zones_near(focus: Array[Vector3], reach: float) -> Array[Vector2i]:
	var steps: int = ceili(reach / world_data.zone_size)
	var distances: Dictionary[Vector2i, float] = {}
	for position: Vector3 in focus:
		var middle: Vector2i = zone_at(position)
		for x: int in range(middle.x - steps, middle.x + steps + 1):
			for z: int in range(middle.y - steps, middle.y + steps + 1):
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
	var rect: Rect2 = zone_area(zone)
	var best: float = INF
	for position: Vector3 in focus:
		var point: Vector2 = Vector2(position.x, position.z)
		var closest: Vector2 = point.clamp(rect.position, rect.end)
		best = minf(best, point.distance_to(closest))
	return best


func _cache_key(zone: Vector2i) -> String:
	var lots: PackedStringArray = []
	for lot: TerrainLot in sampler.lots_in(zone_area(zone)):
		lots.append(lot.fingerprint())
	lots.sort()
	return "%s|%s|%d|%d|%.2f|%d|%s|%s|%s" % [world_data.resource_path, land.text(), zone.x, zone.y, vegetation_density, int(plant_block), _scanned_nature, is_drawn, ";".join(lots)]


func _start_task(zone: Vector2i) -> void:
	var scene_path: String = _zone_scene_path(zone)
	if ResourceLoader.exists(scene_path):
		ResourceLoader.load_threaded_request(scene_path)
	var key: String = _cache_key(zone)
	var cached: Dictionary = _cache.get(key, {})
	var density: float = vegetation_density
	var block: float = plant_block
	var extra: Array[ScatterLayer] = _extra_layers()
	var copy: TerrainSampler = sampler.for_zone(zone) if cached.is_empty() else null
	_tasks[zone] = WorkerThreadPool.add_task(func() -> void:
		var result: Dictionary = cached
		if result.is_empty():
			result = ZoneBuilder.build(copy, zone, true, density, block, extra, is_drawn)
			result.key = key
		var landscape: Dictionary = _create_landscape(result)
		_results_lock.lock()
		_results[zone] = {"result": result, "landscape": landscape}
		_results_lock.unlock(), false, "Zone %s" % zone)


# must_have = false: leer, wenn der Boden sich seit dem Rechnen geändert hat (dann wird später neu gerechnet).
# Ergebnis: {"result": von ZoneBuilder, "landscape": von _create_landscape}
func _take_result_now(zone: Vector2i, must_have: bool = true) -> Dictionary:
	if _tasks.has(zone):
		WorkerThreadPool.wait_for_task_completion(_tasks[zone])
	_tasks.erase(zone)
	_results_lock.lock()
	var ready_zone: Dictionary = _results.get(zone, {})
	_results.erase(zone)
	_results_lock.unlock()
	var key: String = _cache_key(zone)
	if not ready_zone.is_empty() and ready_zone.result.key != key:
		_free_landscape(ready_zone.landscape)
		ready_zone = {}
	if ready_zone.is_empty() and must_have:
		var result: Dictionary = _cache.get(key, {})
		if result.is_empty():
			result = ZoneBuilder.build(sampler, zone, true, vegetation_density, plant_block, _extra_layers(), is_drawn)
			result.key = key
		ready_zone = {"result": result, "landscape": _create_landscape(result)}
	return ready_zone


# Stellt höchstens eine fertige Zone auf. true = eine war fertig.
func _finish_one_task() -> bool:
	for zone: Vector2i in _tasks.keys():
		if not WorkerThreadPool.is_task_completed(_tasks[zone]):
			continue
		var ready_zone: Dictionary = _take_result_now(zone, false)
		if not ready_zone.is_empty() and _zones.has(zone):
			_finish_zone(zone, ready_zone)
		elif not ready_zone.is_empty():
			_built = ready_zone
			_built.zone = zone
			_built.node = _create_zone_node(zone)
		return true
	return false


# Hängt die im letzten Bild gebaute Zone in die Welt. Hat sich seither etwas geändert (Grundstück, Profil), wird sie neu gerechnet.
func _place_built_zone() -> void:
	if _zones.has(_built.zone) or _built.result.key != _cache_key(_built.zone):
		_free_built_zone()
		return
	var built: Dictionary = _built
	_built = {}
	_finish_zone(built.zone, built, built.node)


func _free_built_zone() -> void:
	_built.node.free()
	_free_landscape(_built.landscape)
	_built = {}


func _finish_zone(zone: Vector2i, ready_zone: Dictionary, built_node: Node3D = null) -> void:
	var result: Dictionary = ready_zone.result
	_cache.erase(result.key)  # eben gebraucht: hinten anstellen, die älteste fällt zuerst weg
	if _cache.size() >= maxi(CACHE_LIMIT, _zones.size() + CACHE_RESERVE):
		_cache.erase(_cache.keys()[0])
	_cache[result.key] = result
	_outdated.erase(zone)
	if _zones.has(zone):
		zone_unloaded.emit(zone)  # Bewuchs und Kleinkram vergessen die alten Stellen
		for old: Node in _zones[zone].get_meta(&"landscape"):
			if old.get_parent() != null:
				_zones[zone].remove_child(old)
			old.queue_free()
		_add_landscape(zone, ready_zone.landscape)
		_add_all_parts(_zones[zone])
		if _distance_to_zone(_focus_positions(), zone) <= _near_trees_reach():
			_add_all_near_groups(zone)
		if _is_near_enough_to_collide(zone):
			_collisions[zone].complete()
	else:
		var node: Node3D = built_node if built_node != null else _create_zone_node(zone)
		_zones[zone] = node
		_add_landscape(zone, ready_zone.landscape)
		add_child(node)
	if is_drawn:
		_plants.set_zone(zone, result)
	_grounds[zone] = {"zone": zone, "rect": result.rect, "terrain": result.terrain}
	if _far_tiles.has(zone):
		_far_tiles[zone].visible = false
	zone_loaded.emit(zone)


func _unload_zone(zone: Vector2i) -> void:
	if _zones.has(zone):
		for part: Node in _zones[zone].get_meta(&"landscape"):
			if part.get_parent() == null:
				part.queue_free()  # noch gar nicht in der Welt
		_zones[zone].queue_free()
		_zones.erase(zone)
		_collisions.erase(zone)
		_near_trees.erase(zone)
		_harvest_spots.erase(zone)
		_grounds.erase(zone)
		_plants.remove_zone(zone)
		_outdated.erase(zone)
	if _far_tiles.has(zone):
		_far_tiles[zone].visible = true
	zone_unloaded.emit(zone)


func _zone_scene_path(zone: Vector2i) -> String:
	return world_data.zone_scene_pattern.format({"x": zone.x, "z": zone.y})


# Der Node einer Zone mit allem, was nicht aus Zahlen entsteht: von Hand gesetzte Häuser und die Dörfer im offenen Land.
func _create_zone_node(zone: Vector2i) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Zone_%d_%d" % [zone.x, zone.y]
	root.position = corner_of(zone)
	var scene_path: String = _zone_scene_path(zone)
	if ResourceLoader.exists(scene_path):
		var scene: PackedScene = ResourceLoader.load_threaded_get(scene_path) as PackedScene \
			if ResourceLoader.load_threaded_get_status(scene_path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE \
			else load(scene_path) as PackedScene
		if scene != null:
			var places: Node3D = scene.instantiate()
			places.position = -root.position  # von Hand gesetzte Orte zählen ab der Mitte der Welt
			if _scanned_nature:
				NatureSet.main().show_placed(places, true)
			root.add_child(places)
	if sampler.planner != null:
		var rect: Rect2 = world_data.zone_rect(zone)
		for plan: SettlementPlan in sampler.planner.settlements_in(Rect2(Vector2.ZERO, rect.size), rect.position):
			root.add_child(Settlement.create(plan, sampler.planner.config))
	return root


# Boden, Wege, Bäche und Bewuchs – alles, was aus Zahlen entsteht und bei einem neuen Grundstück ausgetauscht wird.
# Läuft meistens im Hintergrund, darum hier nichts am Szenenbaum und an den Listen des Streamers ändern.
# Ergebnis: {"nodes": sofort einhängen, "parts": nach und nach, "near_trees": wenn jemand in der Nähe ist, "collision", "spots"}
func _create_landscape(result: Dictionary) -> Dictionary:
	if not is_drawn:
		return _create_bare_landscape(result)
	var nodes: Array[Node3D] = [_mesh_node("Terrain", _array_mesh(result.terrain), world_data.terrain_material)]
	var paths: Dictionary = result.paths
	if not (paths.ground.vertices as PackedVector3Array).is_empty():
		var path_node: MeshInstance3D = _mesh_node("Paths", _array_mesh(paths.ground), _path_material())
		path_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # sonst dunkler Strich am Rand
		nodes.append(path_node)
	if not (paths.palette.vertices as PackedVector3Array).is_empty():
		nodes.append(_mesh_node("Rails", _array_mesh(paths.palette), PaletteMesh.PALETTE_MATERIAL))
	if not (paths.water.vertices as PackedVector3Array).is_empty():
		nodes.append(_mesh_node("Streams", _array_mesh(paths.water), world_data.water_material))
	var parts: Array[Node3D] = []
	var near_trees: Array[Dictionary] = []
	var spots: Array[HarvestSpot] = _add_scatter(parts, near_trees, result)
	var collision: ZoneCollision = ZoneCollision.create(result, spots)
	nodes.append(collision)
	return {"nodes": nodes, "parts": parts, "near_trees": near_trees, "collision": collision, "spots": spots}


# Dasselbe für den reinen Server: nichts zum Anschauen, aber dieselben Bäume und Steine zum Anstossen und Abbauen.
func _create_bare_landscape(result: Dictionary) -> Dictionary:
	var spots: Array[HarvestSpot] = []
	for key: String in result.spot_ids:
		spots.append_array(_create_spots(result, key))
	var collision: ZoneCollision = ZoneCollision.create(result, spots)
	var nodes: Array[Node3D] = [collision]
	var none: Array[Node3D] = []
	var no_trees: Array[Dictionary] = []
	return {"nodes": nodes, "parts": none, "near_trees": no_trees, "collision": collision, "spots": spots}


func _add_landscape(zone: Vector2i, landscape: Dictionary) -> void:
	var root: Node3D = _zones[zone]
	for node: Node3D in landscape.nodes:
		root.add_child(node)
	for part: Node3D in landscape.parts:
		_waiting_parts.append([root, part])
	_collisions[zone] = landscape.collision
	_harvest_spots[zone] = landscape.spots
	_near_trees[zone] = landscape.near_trees
	root.set_meta(&"landscape", landscape.nodes + landscape.parts)


# Eine Landschaft, die doch niemand braucht.
static func _free_landscape(landscape: Dictionary) -> void:
	for node: Node3D in landscape.nodes + landscape.parts:
		node.free()


# Hängt den nächsten Teil Bewuchs in die Welt: ein Teil pro Bild.
func _add_next_part() -> void:
	while not _waiting_parts.is_empty():
		var next: Array = _waiting_parts.pop_front()
		if _add_part(next):
			return


# Alle fehlenden Teile einer Zone sofort.
func _add_all_parts(zone_node: Node3D) -> void:
	for index: int in range(_waiting_parts.size() - 1, -1, -1):
		if is_same(_waiting_parts[index][0], zone_node):
			_add_part(_waiting_parts.pop_at(index))


func _add_part(entry: Array) -> bool:
	if not is_instance_valid(entry[0]) or not is_instance_valid(entry[1]) or entry[0].is_queued_for_deletion() or entry[1].is_queued_for_deletion():
		return false
	for drawing: MultiMeshInstance3D in entry[1].get_children():
		_apply_visibility(drawing)  # die Sichtweite kann sich seit dem Bauen geändert haben
	(entry[0] as Node3D).add_child(entry[1])
	return true


# Bestellt die nahen Bäume der Zonen in der Nähe. Sie kommen erst, wenn ihr Fernbild (visibility_parent) schon in der Welt ist.
func _order_near_trees(focus: Array[Vector3]) -> void:
	for zone: Vector2i in _near_trees.keys():
		if _distance_to_zone(focus, zone) <= _near_trees_reach() and _has_all_parts(zone):
			_waiting_near.append_array(_near_trees[zone])
			_near_trees.erase(zone)
	if _waiting_near.size() > 1:  # die nächsten zuerst; sie stehen am Schluss der Liste
		_waiting_near = _waiting_near.filter(func(order: Dictionary) -> bool: return is_instance_valid(order.far) and (order.far as Node3D).is_inside_tree())
		var distances: Dictionary = {}
		for order: Dictionary in _waiting_near:
			var place: Vector3 = (order.far as Node3D).global_position
			distances[order.far] = focus.map(func(position: Vector3) -> float: return position.distance_squared_to(place)).min()
		_waiting_near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return distances[a.far] > distances[b.far])


func _near_trees_reach() -> float:
	return NEAR_TREES_DISTANCE * maxf(detail_distance_factor, 1.0)


func _add_next_near_groups() -> void:
	var start_time: int = Time.get_ticks_usec()
	while not _waiting_near.is_empty():
		_add_near_group(_waiting_near.pop_back())
		if not is_hurrying and Time.get_ticks_usec() - start_time >= NEAR_TREES_USEC:
			return


# Alle nahen Bäume einer Zone sofort (dort, wo jemand steht).
func _add_all_near_groups(zone: Vector2i) -> void:
	for order: Dictionary in _near_trees.get(zone, []):
		_add_near_group(order)
	_near_trees.erase(zone)


# Kollision kommt stückweise dazu: ein Stück pro Bild, hinter dem Ladebild eine ganze Zone.
func _add_next_collision(whole_zone: bool) -> void:
	while not _wanted_collisions.is_empty():
		var collision: ZoneCollision = _collisions.get(_wanted_collisions[0])
		if collision == null or collision.is_complete():
			_wanted_collisions.pop_front()
			continue
		if whole_zone:
			collision.complete()
		else:
			collision.add_next()
		return


func _is_near_enough_to_collide(zone: Vector2i) -> bool:
	return _distance_to_zone(_focus_positions(), zone) <= COLLISION_DISTANCE


# Baut den Bewuchs einer Zone (ohne die kleinen Pflanzen, siehe PlantBlocks), in Teilen zu je DRAWINGS_PER_PART Zeichnungen.
# Gibt die abbaubaren Objekte (HarvestSpot) zurück.
func _add_scatter(parts_out: Array[Node3D], near_out: Array[Dictionary], result: Dictionary) -> Array[HarvestSpot]:
	var spots: Array[HarvestSpot] = []
	var scatter: Dictionary = result.scatter
	for key: String in scatter:
		var parts: PackedStringArray = key.split(":")
		var layer: ScatterLayer = _layers[int(parts[0])]
		if layer.is_small_plant():
			continue
		var center: Vector3 = result.centers[key]
		var first_spot: int = spots.size()
		spots.append_array(_create_spots(result, key))
		if parts_out.is_empty() or parts_out.back().get_child_count() >= DRAWINGS_PER_PART:
			parts_out.append(Node3D.new())
			parts_out.back().name = "Bewuchs%d" % parts_out.size()
			parts_out.back().physics_interpolation_mode = STILL
		var stages: Array = _layer_stages[int(parts[0])][int(parts[1])]
		if stages.size() > 1 and result.near_blocks.has(key):
			_add_split_trees(parts_out.back(), near_out, result, key, spots.slice(first_spot))
			continue
		for multimesh: MultiMesh in add_drawings(parts_out.back(), result, key):
			for i: int in spots.size() - first_spot:  # jede Stufe (nah, Fernbild) zeichnet das Objekt mit
				spots[first_spot + i].add_drawing(multimesh, i, center)
	return spots


# Die abbaubaren Objekte eines Streu-Blocks (Schlüssel in result.scatter).
func _create_spots(result: Dictionary, key: String) -> Array[HarvestSpot]:
	var spots: Array[HarvestSpot] = []
	var parts: PackedStringArray = key.split(":")
	var ids: PackedStringArray = result.spot_ids.get(key, PackedStringArray())
	for i: int in ids.size():
		var spot := HarvestSpot.new()
		spot.id = ids[i]
		spot.data = _layers[int(parts[0])].harvest
		spot.scene = _layer_scenes[int(parts[0])][int(parts[1])]
		spot.transform = result.scatter[key][i]
		spot.corner = world_data.zone_rect(result.zone).position
		spots.append(spot)
	return spots


# Gescannte Bäume: das Fernbild für den ganzen Block. Die nahen Stufen kommen später dazu (Auftrag in near_out).
func _add_split_trees(root: Node3D, near_out: Array[Dictionary], result: Dictionary, key: String, spots: Array[HarvestSpot]) -> void:
	var parts: PackedStringArray = key.split(":")
	var layer: ScatterLayer = _layers[int(parts[0])]
	var stages: Array = _layer_stages[int(parts[0])][int(parts[1])]
	var drawing: MultiMesh = _multimesh(stages.back().mesh, result.buffers[key])
	var node: MultiMeshInstance3D = _drawing_node("Fern_" + key.replace(":", "_"), layer, drawing, result.centers[key], stages.back())
	# Solange die nahen Bäume fehlen, zeigt auch ganz nah das Fernbild den Baum. Sonst wäre dort ein Loch im Wald.
	node.set_meta(&"stage_begin", 0.0)
	node.visibility_range_begin = 0.0
	root.add_child(node)
	for index: int in spots.size():
		spots[index].add_drawing(drawing, index, result.centers[key])
	near_out.append({"far": node, "layer": layer, "stages": stages, "blocks": result.near_blocks[key], "spots": spots})


# Die nahen Stufen eines Baumblocks, in kleinen Stücken. Sie sind nur zu sehen, solange ihr Fernbild ausgeblendet ist
# (visibility_parent). So wechselt der ganze Block auf einmal, ohne Lücke und ohne doppelte Bäume.
func _add_near_group(order: Dictionary) -> void:
	if not is_instance_valid(order.far) or not (order.far as Node).is_inside_tree():
		return  # die Zone ist schon wieder weg
	var layer: ScatterLayer = order.layer
	var stages: Array = order.stages
	var spots: Array[HarvestSpot] = order.spots
	var group := Node3D.new()
	group.physics_interpolation_mode = STILL
	group.visibility_parent = NodePath("../%s" % order.far.name)
	for block: Dictionary in order.blocks:
		var drawings: Array[MultiMesh] = []
		for stage: MeshBaker.Stage in stages:
			drawings.append(_multimesh(stage.mesh, block.buffer))
		for index: int in stages.size() - 1:
			var shown := MeshBaker.Stage.new()
			shown.begin = stages[index].begin
			shown.end = stages[index].end if index < stages.size() - 2 else 0.0  # das Ende bestimmt das Fernbild
			var node: MultiMeshInstance3D = _drawing_node("%s_%d" % [layer.name, index], layer, drawings[index], block.center, shown)
			group.add_child(node)
			if simple_tree_shadows:  # den Schatten wirft die nächstgröbere Stufe
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var shadow: MultiMeshInstance3D = _drawing_node("Schatten_%d" % index, layer, drawings[index + 1], block.center, shown)
				shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				group.add_child(shadow)
		for index: int in block.numbers.size() if not spots.is_empty() else 0:
			for drawing: MultiMesh in drawings:
				spots[block.numbers[index]].add_drawing(drawing, index, block.center)
	var far: MultiMeshInstance3D = order.far
	far.get_parent().add_child(group)
	far.set_meta(&"stage_begin", stages.back().begin)
	_apply_visibility(far)


func _multimesh(mesh: Mesh, buffer: PackedFloat32Array) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = buffer.size() / 12
	multimesh.buffer = buffer
	return multimesh


func _drawing_node(node_name: String, layer: ScatterLayer, multimesh: MultiMesh, center: Vector3, stage: MeshBaker.Stage) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.physics_interpolation_mode = STILL
	node.name = node_name
	node.position = center
	node.multimesh = multimesh
	node.set_meta(&"own_distance", layer.visibility_distance)
	node.set_meta(&"stage_begin", stage.begin)
	node.set_meta(&"stage_end", stage.end)
	# Die globale Beleuchtung (Ultra) hielte Kronen für massive Klötze: Im Wald käme kein Himmelslicht an.
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_apply_visibility(node)
	return node


## Zeichnet einen Streu-Block (Schlüssel in result.scatter) unter «root», ein MultiMesh pro Detailstufe.
func add_drawings(root: Node3D, result: Dictionary, key: String) -> Array[MultiMesh]:
	var parts: PackedStringArray = key.split(":")
	var layer: ScatterLayer = _layers[int(parts[0])]
	var drawings: Array[MultiMesh] = []
	var stages: Array = _layer_stages[int(parts[0])][int(parts[1])]
	var nodes: Array[MultiMeshInstance3D] = []
	for stage: MeshBaker.Stage in stages:
		var multimesh: MultiMesh = _multimesh(stage.mesh, result.buffers[key])
		var instance: MultiMeshInstance3D = _drawing_node("%s_%s_%d" % [layer.name, key.replace(":", "_"), int(stage.begin)], layer, multimesh, result.centers[key], stage)
		# Gras und Farn werfen nur in der nächsten Stufe Schatten; weiter weg sieht man ihn nicht, er kostet aber gleich viel.
		if layer.follows_vegetation_setting and (not small_plant_shadows or (layer.is_small_plant() and stage.begin > 0.0)):
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
		nodes.append(instance)
		drawings.append(multimesh)
	if simple_tree_shadows and not layer.is_small_plant():
		_use_coarser_shadows(root, nodes)
	return drawings


# Jede Stufe eines Baums gibt ihren Schatten an die nächstgröbere ab: Die wird dort zusätzlich gezeichnet, aber nur als Schatten.
# Beide teilen sich das MultiMesh; ein gefällter Baum verschwindet also samt Schatten.
func _use_coarser_shadows(root: Node3D, nodes: Array[MultiMeshInstance3D]) -> void:
	for index: int in nodes.size() - 1:
		var visible_part: MultiMeshInstance3D = nodes[index]
		if visible_part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var shadow := MultiMeshInstance3D.new()
		shadow.physics_interpolation_mode = STILL
		shadow.name = "%s_Schatten" % visible_part.name
		shadow.position = visible_part.position
		shadow.multimesh = nodes[index + 1].multimesh
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shadow.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for meta: StringName in [&"own_distance", &"stage_begin", &"stage_end"]:
			shadow.set_meta(meta, visible_part.get_meta(meta))
		_apply_visibility(shadow)
		visible_part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(shadow)


## Formen aller Pflanzen, Bäume und Steine in jeder Detailstufe, auch solcher, die hier gerade nicht stehen (für ShaderWarmup).
func drawn_meshes() -> Array[Mesh]:
	var result: Array[Mesh] = []
	for scenes: Array in _layer_stages:
		for stages: Array in scenes:
			for stage: MeshBaker.Stage in stages:
				result.append(stage.mesh)
	return result


## So weit sieht man die kleinen Pflanzen (die am weitesten sichtbare Schicht zählt).
func small_plant_sight() -> float:
	var farthest: float = 0.0
	for layer: ScatterLayer in _layers:
		if layer.is_small_plant():
			farthest = maxf(farthest, _visibility_for(layer.visibility_distance))
	return farthest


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
	if not is_drawn:
		return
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
	for zone: Vector2i in _zones_near(focus, far_distance):
		if _far_tiles.has(zone) or _far_tasks.has(zone):
			continue
		var copy: TerrainSampler = sampler.for_zone(zone)
		_far_tasks[zone] = WorkerThreadPool.add_task(func() -> void:
			var result: Dictionary = ZoneBuilder.build(copy, zone, false, 0.0)
			_results_lock.lock()
			_far_results[zone] = result
			_results_lock.unlock(), false, "Fernlandschaft %s" % zone)
		if _far_tasks.size() >= FAR_TASKS:
			return


func _add_far_tile(zone: Vector2i, result: Dictionary) -> void:
	var tile: MeshInstance3D = _mesh_node("Far_%d_%d" % [zone.x, zone.y], _array_mesh(result.terrain), world_data.terrain_material)
	tile.position = corner_of(zone) + Vector3.DOWN * FAR_TERRAIN_DROP
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.visible = not _zones.has(zone)
	add_child(tile)
	_far_tiles[zone] = tile


# Seen warten nicht auf die Landschaft: der nächste zuerst, damit niemand vor einem trockenen Seebecken steht.
# Höchstens einer pro Aufruf, sonst stockt das Bild.
func _add_next_lake(focus: Array[Vector3]) -> void:
	for zone: Vector2i in _zones_near(focus, far_distance):
		if _far_lakes.has(zone):
			continue
		var lakes: Array[Node3D] = []
		var rect: Rect2 = zone_area(zone)
		for hill: TerrainHill in sampler.lakes_in(rect):
			if rect.has_point(hill.center):
				lakes.append(_add_lake(hill, zone, hill.center - rect.position))
		_far_lakes[zone] = lakes
		if not lakes.is_empty():
			return


# place: Mitte des Sees ab der Ecke der Zone
func _add_lake(hill: TerrainHill, zone: Vector2i, place: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = "Lake_" + hill.name
	root.position = corner_of(zone)
	var lake: MeshInstance3D = _mesh_node("Water", _lake_mesh(hill.radius), world_data.water_material)
	lake.position = Vector3(place.x, hill.water_level, place.y)
	root.add_child(lake)
	add_child(root)
	return root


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
	node.physics_interpolation_mode = STILL
	node.name = node_name
	node.mesh = mesh
	node.material_override = material
	return node
