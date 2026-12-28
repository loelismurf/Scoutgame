# Dichter Kleinkram am Boden rund um die Kamera: Gras, Klee, Blümchen, Kiesel, Zweige, Laub (CoverLayer).
#
# Der Boden ist in Flecken geteilt. Für jeden Fleck und jede Sorte gibt es im Arbeitsspeicher eine fertige Liste der Stücke, die
# dort wirklich wachsen (pick, im Hintergrund). Die Liste ist danach sortiert, bis zu welcher Entfernung ein Stück zu sehen ist:
# Weit weg zeichnet die Grafikkarte nur ihren Anfang. Höhe, Farbe und Wind rechnet sie aus den Karten der Zone (CoverMap,
# ground_cover.gdshader).
# Alles Teure ist verteilt: Karten und Listen entstehen im Hintergrund, der Hauptthread stellt nur BUDGET_USEC lang pro Bild Flecken auf.
# Reines Aussehen: Auf dem Server ohne Bild und im Test ohne Fenster passiert nichts.
class_name GroundCover
extends Node3D

## Kantenlänge eines Felds (Meter). Pro Sorte und Dichtestufe gibt es zufällige Stellen für ein Feld, die sich überall wiederholen.
const TILE_SIZE: float = 16.0
## Sorten, die höchstens so weit zu sehen sind (Meter), haben kleinere Flecken: ein Viertelfeld statt eines ganzen. Diese Sorten sind
## sehr dicht; mit grossen Flecken würden viele Stücke gerechnet, die schon zu weit weg sind.
const SMALL_PATCH_REACH: float = 20.0
## Nach so vielen Metern Weg wird geprüft, welche Flecken nah genug sind.
const CHECK_STEP: float = 2.0
## Unter diesem Bewuchs lohnt sich ein Fleck nicht.
const LEAST_GROWTH: float = 0.012
## Jede Sorte gibt es in mehreren Dichten. Ein Fleck nimmt die kleinste, die für seinen Bewuchs reicht: Auf einer Wiese muss dann
## niemand Tausende Kiesel durchsehen, die dort gar nicht liegen.
const GROWTH_LEVELS: Array[float] = [0.06, 0.15, 0.3, 0.6, 1.0]
## Ab dieser Entfernung (Meter) genügen einfachere Halme und Kiesel.
const SIMPLE_FROM: float = 8.0
const SHADER: Shader = preload("res://assets/materials/ground_cover.gdshader")
const DETAIL: Texture2D = preload("res://assets/textures/models/micro_detail.png")
const LAYER_FOLDER: String = "res://data/world/cover/"
## Dichter als so vielfach wird es nie (GraphicsProfile.cover_density).
const MAX_DENSITY: float = 3.0
## Zahlen pro Stück in MultiMesh.buffer: 12 für die Lage, 4 eigene.
const NUMBERS_PER_PIECE: int = 16
## An dieser Stelle steht, ab welchem Bewuchs ein Stück erscheint (INSTANCE_CUSTOM.x) …
const GROWS_FROM: int = 12
## … und hier, wie früh es mit der Entfernung verschwindet (INSTANCE_CUSTOM.y): 0 = zuletzt.
const VANISHES: int = 13
const MAX_BLOCKERS: int = 16
const MAX_WALKERS: int = 4
const WALKER_REACH: float = 0.55
## So oft wird nachgeschaut, ob neue Gebäude im Gras stehen (Sekunden).
const BLOCKER_SECONDS: float = 0.5
## So lange darf das Aufstellen der Flecken pro Bild dauern (Mikrosekunden). Die nächsten Flecken kommen zuerst.
const BUDGET_USEC: int = 1000
## Hinter dem Ladebild darf es ruckeln, dafür ist der Bewuchs schneller da.
const HURRY_USEC: int = 15000
## So viele Aufträge rechnen gleichzeitig im Hintergrund, mit höchstens so vielen Flecken pro Auftrag.
const TASKS: int = 3
const PATCHES_PER_TASK: int = 24


# Karten und Materialien einer Zone.
class ZoneCover:
	## Hierunter stehen alle Flecken der Zone; steht an ihrer Ecke.
	var root: Node3D = null
	var materials: Array[ShaderMaterial] = []
	var task: int = -1
	var images: Dictionary = {}
	var low: float = 0.0
	var high: float = 0.0
	## Bewuchskarte (CoverMap) als Zahlen: vier pro Bildpunkt, Zeile für Zeile. Daraus lesen die Hintergrund-Threads.
	var map: PackedByteArray = []
	var map_side: int = 0
	## Pro Feld der stärkste Bewuchs (Wiese, Wald, steinig), Zeile für Zeile.
	var peaks: PackedVector3Array = []
	var tiles_per_side: int = 0


# Ein Fleck einer Sorte.
class Patch:
	var pieces: PackedFloat32Array = []  # was hier wächst, NUMBERS_PER_PIECE Zahlen pro Stück; was am weitesten zu sehen ist, zuerst
	var node: MultiMeshInstance3D = null  # null = noch nicht aufgestellt, oder hier wächst nichts
	var is_simple: bool = false


# Auftrag für den Hintergrund: diese Flecken rechnen. Alle Listen haben einen Eintrag pro Fleck.
class PickJob:
	var keys: Array[Vector3i] = []
	var zones: Array[ZoneCover] = []  # aus dieser Karte wird gelesen
	var corners: PackedVector2Array = []  # Ecke des Felds auf der Karte (Bildpunkte)
	var levels: PackedInt32Array = []  # Dichtestufe (GROWTH_LEVELS)
	var parts: Array[Vector2i] = []  # (Teile pro Feldseite, welcher Teil davon)
	var results: Array[PackedFloat32Array] = []
	var lists: Dictionary[Vector3i, Array] = {}  # die gemeinsamen Stellen (_lists)
	var density: float = 1.0
	var task: int = -1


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
		value = clampf(value, 0.0, MAX_DENSITY)
		if value != density:
			density = value
			_lists = {}  # laufende Aufträge behalten die alten
			clear()

var _layers: Array[CoverLayer] = []
var _shapes: Dictionary[Vector2i, ArrayMesh] = {}  # (Form, einfach?) → Mesh
var _lists: Dictionary[Vector3i, Array] = {}  # (Sorte, Dichtestufe, Teile pro Feldseite) → Stellen (_make_lists); entstehen beim ersten Gebrauch
var _lists_lock: Mutex = Mutex.new()
var _jobs: Array[PickJob] = []
var _old_tasks: Array[int] = []  # rechnen noch an etwas, das niemand mehr braucht
var _zones: Dictionary[Vector2i, ZoneCover] = {}
# Schlüssel eines Flecks: Ort (gezählt in Flecken dieser Sorte) und Sorte.
var _patches: Dictionary[Vector3i, Patch] = {}
var _wanted: Dictionary[Vector3i, float] = {}  # Fleck → Entfernung bei der letzten Prüfung
var _waiting: Array[Vector3i] = []  # Flecken, die noch geprüft werden müssen, der nächste zuletzt
var _missing: Array[Vector3i] = []  # Flecken, die noch gerechnet werden müssen, der nächste zuerst
var _picking: Dictionary[Vector3i, bool] = {}  # Flecken, die gerade gerechnet werden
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
	clear()
	for task: int in _old_tasks:
		WorkerThreadPool.wait_for_task_completion(task)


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
	return _is_dirty or not _waiting.is_empty() or not _missing.is_empty() or not _jobs.is_empty() or _zones.values().any(func(zone: ZoneCover) -> bool: return zone.task >= 0)


## Die Szene ist gerückt (WorldPosition.origin): Der Shader rechnet mit Stellen der Szene.
func follow_origin() -> void:
	for zone: Vector2i in _zones:
		for material: ShaderMaterial in _zones[zone].materials:
			material.set_shader_parameter(&"zone_origin", streamer.zone_area(zone).position)
	_blocker_timer = 0.0
	_is_dirty = true


## Alles wegräumen; im nächsten Bild entsteht es neu.
func clear() -> void:
	for patch: Patch in _patches.values():
		_free_patch(patch)
	_patches.clear()
	_waiting.clear()
	_missing.clear()
	_picking.clear()
	for job: PickJob in _jobs:  # was noch gerechnet wird, gilt nicht mehr
		if job.task >= 0:
			_old_tasks.append(job.task)
	_jobs.clear()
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
		_check_patches(here)
	_update_patches(Time.get_ticks_usec() + (HURRY_USEC if streamer.is_hurrying else BUDGET_USEC))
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
		_old_tasks.append(_zones[zone].task)  # nicht warten, das hielte das Bild an
	var root: Node3D = _zones[zone].root
	_zones.erase(zone)
	root.queue_free()
	for key: Vector3i in _patches.keys():
		if _zone_of(key) == zone:
			_free_patch(_patches[key])
			_patches.erase(key)
	_is_dirty = true


func _request_zone(zone: Vector2i) -> void:
	var result: Dictionary = streamer.zone_result(zone)
	if result.is_empty():
		return
	var cover := ZoneCover.new()
	cover.root = Node3D.new()
	cover.root.physics_interpolation_mode = WorldStreamer.STILL
	cover.root.position = streamer.corner_of(zone)
	add_child(cover.root)
	_zones[zone] = cover
	var sampler: TerrainSampler = streamer.sampler
	cover.task = WorkerThreadPool.add_task(_build_images.bind(cover, sampler, result), false, "Bodenbewuchs")


# Läuft in einem Nebenfaden.
static func _build_images(cover: ZoneCover, sampler: TerrainSampler, result: Dictionary) -> void:
	var images: Dictionary = CoverMap.build(sampler.for_thread(), result)
	_find_peaks(cover, images.cover)
	cover.map = (images.cover as Image).get_data()
	cover.map_side = (images.cover as Image).get_width()
	cover.images = images


# Der stärkste Bewuchs in jedem Feld, gelesen aus einem verkleinerten Bild (ein Bildpunkt pro 2 m).
static func _find_peaks(cover: ZoneCover, picture: Image) -> void:
	const METERS: int = 2
	var side: int = roundi(picture.get_width() / CoverMap.PIXELS_PER_METER)
	var small: Image = picture.duplicate()
	while small.get_width() > side / METERS:  # immer halbieren, so zählt jeder Bildpunkt mit
		small.resize(small.get_width() / 2, small.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	cover.tiles_per_side = roundi(side / TILE_SIZE)
	cover.peaks.resize(cover.tiles_per_side * cover.tiles_per_side)
	var bytes: PackedByteArray = small.get_data()
	var width: int = small.get_width()
	var pixels: int = int(TILE_SIZE) / METERS
	for y: int in small.get_height():
		for x: int in width:
			var at: int = (y * width + x) * 4
			var tile: int = mini(y / pixels, cover.tiles_per_side - 1) * cover.tiles_per_side + mini(x / pixels, cover.tiles_per_side - 1)
			cover.peaks[tile] = cover.peaks[tile].max(Vector3(bytes[at], bytes[at + 1], bytes[at + 2]) / 255.0)


## So stark wächst diese Sorte an der besten Stelle des Felds (0 = gar nicht). Wo nichts wächst, muss man gar nicht erst rechnen.
func _growth_in(layer: CoverLayer, key: Vector3i, zone: Vector2i) -> float:
	var spot := Vector2i((_corner_of(key) - streamer.zone_area(zone).position) / TILE_SIZE)
	var side: int = _zones[zone].tiles_per_side
	if spot.x < 0 or spot.y < 0 or spot.x >= side or spot.y >= side:
		return 1.0
	return _zones[zone].peaks[spot.y * side + spot.x].dot(Vector3(layer.in_meadow, layer.in_forest, layer.on_stones))


func _finish_zones() -> void:
	for index: int in range(_old_tasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_old_tasks[index]):
			WorkerThreadPool.wait_for_task_completion(_old_tasks[index])
			_old_tasks.remove_at(index)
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
		material.set_shader_parameter(&"zone_origin", streamer.zone_area(zone).position)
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

## Kantenlänge der Flecken dieser Sorte.
func _patch_size(index: int) -> float:
	return TILE_SIZE if distance * _layers[index].reach > SMALL_PATCH_REACH else TILE_SIZE * 0.5


## Nordwestliche Ecke (x, z) eines Flecks in der Szene. Flecken sind ab der Mitte der Welt durchgezählt.
func _corner_of(key: Vector3i) -> Vector2:
	var size: float = _patch_size(key.z)
	return Vector2(key.x * size - WorldPosition.origin.x, key.y * size - WorldPosition.origin.y)


func _zone_of(key: Vector3i) -> Vector2i:
	var size: float = _patch_size(key.z)
	return streamer.world_data.zone_of((key.x + 0.5) * size, (key.y + 0.5) * size)


# Welche Flecken sind nah genug? Zu weit entfernte verschwinden, alle anderen kommen in die Warteschlange.
func _check_patches(here: Vector2) -> void:
	_wanted.clear()
	for index: int in _layers.size():
		var size: float = _patch_size(index)
		# Etwas Vorrat, denn bis zur nächsten Prüfung läuft die Kamera CHECK_STEP Meter weit.
		var reach: float = minf(distance * _layers[index].reach + CHECK_STEP * 1.5, distance)
		var x_world: float = here.x + WorldPosition.origin.x
		var z_world: float = here.y + WorldPosition.origin.y
		for x: int in range(floori((x_world - reach) / size), floori((x_world + reach) / size) + 1):
			for z: int in range(floori((z_world - reach) / size), floori((z_world + reach) / size) + 1):
				var corner: Vector2 = _corner_of(Vector3i(x, z, index))
				var away: float = here.clamp(corner, corner + Vector2.ONE * size).distance_to(here)
				if away < reach:
					_wanted[Vector3i(x, z, index)] = away
	for key: Vector3i in _patches.keys():
		if not _wanted.has(key):
			_free_patch(_patches[key])
			_patches.erase(key)
	_missing.clear()
	_waiting = _wanted.keys()
	_waiting.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return _wanted[a] > _wanted[b])


func _update_patches(end: int) -> void:
	_finish_jobs(end)
	while not _waiting.is_empty() and Time.get_ticks_usec() < end:
		var key: Vector3i = _waiting.pop_back()
		if _patches.has(key):
			_show(key)
		elif not _picking.has(key) and _can_grow(key):
			_missing.append(key)
	while not _missing.is_empty() and _jobs.size() < TASKS:
		_start_job()


# Gibt es hier etwas zu rechnen? Die Karten der Zone müssen da sein, und die Sorte muss dort überhaupt wachsen.
func _can_grow(key: Vector3i) -> bool:
	var zone: Vector2i = _zone_of(key)
	if not _zones.has(zone):
		_request_zone(zone)
		return false
	return not _zones[zone].materials.is_empty() and _growth_in(_layers[key.z], key, zone) > LEAST_GROWTH


# --------------------------------------------------------------------------------------------
# Listen: Was wächst in einem Fleck? (im Hintergrund)
# --------------------------------------------------------------------------------------------

func _start_job() -> void:
	var job := PickJob.new()
	job.lists = _lists
	job.density = density
	for key: Vector3i in _missing.slice(0, PATCHES_PER_TASK):
		var zone: Vector2i = _zone_of(key)
		if not _zones.has(zone):
			continue
		var growth: float = _growth_in(_layers[key.z], key, zone)
		var level: int = 0
		while level < GROWTH_LEVELS.size() - 1 and GROWTH_LEVELS[level] < growth:
			level += 1
		var parts: int = roundi(TILE_SIZE / _patch_size(key.z))
		var tile := Vector2i(floori(float(key.x) / parts), floori(float(key.y) / parts))
		job.keys.append(key)
		job.zones.append(_zones[zone])
		job.corners.append(_place_in_zone(tile, zone) * CoverMap.PIXELS_PER_METER)
		job.levels.append(level)
		job.parts.append(Vector2i(parts, posmod(key.y, parts) * parts + posmod(key.x, parts)))
		_picking[key] = true
	_missing = _missing.slice(PATCHES_PER_TASK)
	if not job.keys.is_empty():
		job.task = WorkerThreadPool.add_task(_run_job.bind(job), false, "Bodenbewuchs Flecken")
		_jobs.append(job)


# Läuft in einem Nebenfaden.
func _run_job(job: PickJob) -> void:
	for number: int in job.keys.size():
		var index: int = job.keys[number].z
		var layer: CoverLayer = _layers[index]
		var parts: Vector2i = job.parts[number]
		var source := Vector3i(index, job.levels[number], parts.x)
		_lists_lock.lock()
		if not job.lists.has(source):
			job.lists[source] = _make_lists(layer, 7000 + index, GROWTH_LEVELS[source.y], job.density, parts.x)
		var list: PackedFloat32Array = job.lists[source][parts.y]
		_lists_lock.unlock()
		job.results.append(pick(list, job.zones[number].map, job.zones[number].map_side, job.corners[number],
			Vector3(layer.in_meadow, layer.in_forest, layer.on_stones)))


# Zufällige Stellen in einem Feld, für alle Felder dieselben. Ergebnis: pro Teil des Felds eine Liste, sortiert nach VANISHES.
# «level»: Eine Dichtestufe enthält nur Stücke, die bis zu diesem Bewuchs erscheinen.
static func _make_lists(layer: CoverLayer, rng_seed: int, level: float, wanted_density: float, parts: int) -> Array[PackedFloat32Array]:
	var most: int = int(layer.per_square_meter * TILE_SIZE * TILE_SIZE * MAX_DENSITY * level)
	var count: int = int(most * wanted_density / MAX_DENSITY)
	var buffer: PackedFloat32Array = []
	buffer.resize(count * NUMBERS_PER_PIECE)
	var order: PackedInt64Array = []  # vorn die Entfernung zum Sortieren, in den letzten 20 Bit die Nummer des Stücks
	order.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for number: int in count:
		var turn: float = rng.randf() * TAU
		var scale: float = rng.randf_range(layer.size.x, layer.size.y)
		var at: int = number * NUMBERS_PER_PIECE
		# Zeile für Zeile: Drehung um die Hochachse mal Grösse, am Ende jeder Zeile der Ort.
		buffer[at] = cos(turn) * scale
		buffer[at + 2] = sin(turn) * scale
		buffer[at + 3] = rng.randf() * TILE_SIZE
		buffer[at + 5] = scale
		buffer[at + 8] = -sin(turn) * scale
		buffer[at + 10] = cos(turn) * scale
		buffer[at + 11] = rng.randf() * TILE_SIZE
		buffer[at + GROWS_FROM] = rng.randf() * level
		buffer[at + VANISHES] = rng.randf()
		buffer[at + 14] = rng.randf()
		buffer[at + 15] = rng.randf()
		order[number] = (int(buffer[at + VANISHES] * (1 << 30)) << 20) | number
	order.sort()
	var lists: Array[PackedFloat32Array] = []
	lists.resize(parts * parts)
	for entry: int in order:
		var at: int = (entry & 0xFFFFF) * NUMBERS_PER_PIECE
		var column: int = mini(int(buffer[at + 3] / TILE_SIZE * parts), parts - 1)
		var row: int = mini(int(buffer[at + 11] / TILE_SIZE * parts), parts - 1)
		lists[row * parts + column].append_array(buffer.slice(at, at + NUMBERS_PER_PIECE))
	return lists


## Behält aus einer Liste von Stellen die Stücke, die dort wachsen: Der Bewuchs auf der Karte muss grösser sein als GROWS_FROM.
## map: vier Zahlen pro Bildpunkt (CoverMap), «side» Bildpunkte pro Zeile. corner: Ecke des Felds in Bildpunkten.
## likes: wie gern die Sorte auf Wiese, im Wald und auf Steinen wächst. Gleich wie im Shader, nur ein wenig grosszügiger (SPARE).
static func pick(list: PackedFloat32Array, map: PackedByteArray, side: int, corner: Vector2, likes: Vector3) -> PackedFloat32Array:
	if NativeCore.is_ready():
		return NativeCore.pick(list, map, side, corner, likes)
	const SPARE: float = 0.004  # so ungenau mischt die Grafikkarte zwischen zwei Bildpunkten
	var picked: PackedFloat32Array = []
	for at: int in range(0, list.size(), NUMBERS_PER_PIECE):
		# Bewuchs an dieser Stelle, weich gemischt aus vier Bildpunkten.
		var x: float = clampf(corner.x + list[at + 3] * CoverMap.PIXELS_PER_METER - 0.5, 0.0, side - 1.0)
		var y: float = clampf(corner.y + list[at + 11] * CoverMap.PIXELS_PER_METER - 0.5, 0.0, side - 1.0)
		var column: int = mini(int(x), side - 2)
		var row: int = mini(int(y), side - 2)
		var u: float = x - column
		var v: float = y - row
		var a: int = (row * side + column) * 4
		var c: int = a + side * 4
		var growth: float = 0.0
		for kind: int in 3:
			growth += likes[kind] * lerpf(lerpf(map[a + kind], map[a + 4 + kind], u), lerpf(map[c + kind], map[c + 4 + kind], u), v) / 255.0
		if growth > list[at + GROWS_FROM] * 0.95 - SPARE:
			picked.append_array(list.slice(at, at + NUMBERS_PER_PIECE))
	return picked


# --------------------------------------------------------------------------------------------
# Flecken aufstellen
# --------------------------------------------------------------------------------------------

# Was inzwischen zu weit weg ist oder zu einer entladenen Zone gehört, fällt weg.
func _finish_jobs(end: int) -> void:
	for index: int in range(_jobs.size() - 1, -1, -1):
		var job: PickJob = _jobs[index]
		if job.task >= 0:
			if not WorkerThreadPool.is_task_completed(job.task):
				continue
			WorkerThreadPool.wait_for_task_completion(job.task)
			job.task = -1
		while not job.keys.is_empty() and Time.get_ticks_usec() < end:
			var key: Vector3i = job.keys.pop_back()
			var zone: ZoneCover = job.zones.pop_back()
			var patch := Patch.new()
			patch.pieces = job.results.pop_back()
			_picking.erase(key)
			if _wanted.has(key) and _zones.get(_zone_of(key)) == zone:
				_patches[key] = patch
				_show(key)
		if job.keys.is_empty():
			_jobs.remove_at(index)


# Stellt einen Fleck auf oder passt ihn an: nahe die feine Form, weit weg nur die Stücke, die man dort noch sieht.
func _show(key: Vector3i) -> void:
	var patch: Patch = _patches[key]
	if patch.pieces.is_empty():
		return
	var layer: CoverLayer = _layers[key.z]
	var is_simple: bool = _wanted[key] > SIMPLE_FROM and CoverMeshes.has_simple(layer.shape)
	if patch.node == null or patch.is_simple != is_simple:
		patch.is_simple = is_simple
		if patch.node == null:
			patch.node = _add_node(key)
		patch.node.multimesh = _make_multimesh(key, patch)
	# Bis zur nächsten Prüfung kommt die Kamera höchstens CHECK_STEP Meter (und etwas) näher.
	var share: float = share_at((_wanted[key] - CHECK_STEP * 1.5) / (distance * layer.reach), thinning)
	var count: int = _count_until(patch.pieces, share)
	patch.node.multimesh.visible_instance_count = count
	patch.node.visible = count > 0


# Abstand der Ecke eines Felds (TILE_SIZE) von der Ecke seiner Zone.
func _place_in_zone(tile: Vector2i, zone: Vector2i) -> Vector2:
	var corner: Vector2 = streamer.world_data.zone_rect(zone).position
	return Vector2(tile.x * TILE_SIZE - corner.x, tile.y * TILE_SIZE - corner.y)


func _add_node(key: Vector3i) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.physics_interpolation_mode = WorldStreamer.STILL
	var cover: ZoneCover = _zones[_zone_of(key)]
	node.material_override = cover.materials[key.z]
	var parts: int = roundi(TILE_SIZE / _patch_size(key.z))
	var place: Vector2 = _place_in_zone(Vector2i(floori(float(key.x) / parts), floori(float(key.y) / parts)), _zone_of(key))
	node.position = Vector3(place.x, 0.0, place.y)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cover.root.add_child(node)
	return node


# Die Hülle steht vor den Stellen fest, sonst rechnet Godot sie aus allen Stücken aus. Die Höhe kennt erst die Grafikkarte.
func _make_multimesh(key: Vector3i, patch: Patch) -> MultiMesh:
	var zone: ZoneCover = _zones[_zone_of(key)]
	var size: float = _patch_size(key.z)
	var parts: int = roundi(TILE_SIZE / size)
	var corner: Vector2 = Vector2(posmod(key.x, parts), posmod(key.y, parts)) * size
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.custom_aabb = AABB(Vector3(corner.x - 0.5, zone.low - 0.5, corner.y - 0.5), Vector3(size + 1.0, zone.high - zone.low + 2.0, size + 1.0))
	mesh.mesh = _shape_for(_layers[key.z].shape, patch.is_simple)
	mesh.instance_count = patch.pieces.size() / NUMBERS_PER_PIECE
	mesh.buffer = patch.pieces
	return mesh


func _shape_for(shape: CoverLayer.Shape, simple: bool) -> ArrayMesh:
	var key := Vector2i(shape, int(simple))
	if not _shapes.has(key):
		_shapes[key] = CoverMeshes.build(shape, simple)
	return _shapes[key]


static func _free_patch(patch: Patch) -> void:
	if patch.node != null:
		patch.node.queue_free()


## Anteil der Stücke, die in dieser Entfernung (0–1 der Reichweite) noch zu sehen sind. Gleiche Formel wie «room» im Shader.
static func share_at(far: float, thin: float) -> float:
	return clampf((1.175 - far) / (0.35 + thin * 0.5), 0.0, 1.0)


# So viele Stücke am Anfang der Liste sind bei diesem Anteil noch zu sehen (die Liste ist nach VANISHES sortiert: halbieren).
static func _count_until(pieces: PackedFloat32Array, share: float) -> int:
	var low: int = 0
	var high: int = pieces.size() / NUMBERS_PER_PIECE
	while low < high:
		var middle: int = (low + high) / 2
		if pieces[middle * NUMBERS_PER_PIECE + VANISHES] < share:
			low = middle + 1
		else:
			high = middle
	return low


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
