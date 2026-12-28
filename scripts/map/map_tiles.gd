# Das Bild der grossen Karte in quadratischen Stücken. Ein Stück entsteht erst, wenn es zu sehen ist und jemand dort war, im
# Hintergrund und von der Mitte nach aussen. Danach bleibt es im Speicher, bis zu viele neuere da sind.
# So darf die Welt beliebig gross sein.
class_name MapTiles
extends RefCounted

const CONFIG: MapViewConfig = preload("res://data/map/map_view.tres")
## So viele Stücke bleiben im Speicher. Mehr als die grösste Karte auf einmal zeigt (rund 250).
const KEPT_PICTURES: int = 800


# Ein Stück, das gerade entsteht. Der Hintergrund schreibt nur hier hinein.
class Job:
	var task: int = -1
	var image: Image = null


# Übersicht (0 = nah, 1 = weit) und Feld → Bild
var _pictures: Dictionary[Vector3i, ImageTexture] = {}
var _jobs: Dictionary[Vector3i, Job] = {}
var _land: String = ""


static func tile_meters(level: int) -> float:
	return CONFIG.tile_meters if level == 0 else CONFIG.overview_tile_meters


## Fläche eines Stücks in der Szene. Gezählt werden die Stücke ab der Mitte des Tannentals.
static func rect_of(key: Vector3i) -> Rect2:
	var side: float = tile_meters(key.z)
	return Rect2(key.x * side - WorldPosition.origin.x, key.y * side - WorldPosition.origin.y, side, side)


## Fertige Stücke dieser Stufe im Ausschnitt.
func pictures_in(view: Rect2, level: int) -> Dictionary[Vector3i, ImageTexture]:
	var result: Dictionary[Vector3i, ImageTexture] = {}
	for key: Vector3i in _keys_in(view, level):
		if _pictures.has(key):
			result[key] = _pictures[key]
	return result


## Holt fertige Stücke ab und bestellt die nächsten. «is_wanted» sagt, ob ein Rechteck der Welt überhaupt gezeigt wird.
## Gibt zurück, wie viele Stücke im Ausschnitt noch fehlen.
func work(streamer: WorldStreamer, view: Rect2, level: int, is_wanted: Callable) -> int:
	if streamer.land.text() != _land:  # andere Welt (beim Beitreten)
		finish()
		_pictures.clear()
		_land = streamer.land.text()
	for key: Vector3i in _jobs.keys():
		var job: Job = _jobs[key]
		if WorkerThreadPool.is_task_completed(job.task):
			WorkerThreadPool.wait_for_task_completion(job.task)
			_pictures[key] = ImageTexture.create_from_image(job.image)
			_jobs.erase(key)
	_forget_oldest(view, level)
	var missing: Array[Vector3i] = _keys_in(view, level).filter(func(key: Vector3i) -> bool:
		return not _pictures.has(key) and is_wanted.call(rect_of(key)))
	var open: Array[Vector3i] = missing.filter(func(key: Vector3i) -> bool: return not _jobs.has(key))
	var middle: Vector2 = view.get_center()
	open.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return rect_of(a).get_center().distance_squared_to(middle) < rect_of(b).get_center().distance_squared_to(middle))
	while not open.is_empty() and _jobs.size() < CONFIG.parallel_tiles:
		_start(open.pop_front(), streamer)
	return missing.size()


# Auf einer langen Reise soll sich nichts ansammeln: Die ältesten Stücke fallen weg, ausser man sieht sie gerade.
func _forget_oldest(view: Rect2, level: int) -> void:
	if _pictures.size() <= KEPT_PICTURES:
		return
	var visible: Array[Vector3i] = _keys_in(view, level)
	for key: Vector3i in _pictures.keys():
		if not visible.has(key):
			_pictures.erase(key)
		if _pictures.size() <= KEPT_PICTURES:
			return


## Wartet auf alles, was noch läuft (beim Schliessen des Spiels).
func finish() -> void:
	for job: Job in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
	_jobs.clear()


func _start(key: Vector3i, streamer: WorldStreamer) -> void:
	var rect: Rect2 = rect_of(key)
	var map := MapData.new()
	map.area_min = rect.position
	map.area_max = rect.end
	map.resolution = CONFIG.tile_pixels
	map.contour_interval = GameData.map.contour_interval if key.z == 0 else GameData.world_map.contour_interval
	var sampler: TerrainSampler = streamer.sampler.for_thread()
	var job := Job.new()
	_jobs[key] = job
	job.task = WorkerThreadPool.add_task(func() -> void: job.image = MapImage.build(sampler, map), false, "Karte")


static func _keys_in(view: Rect2, level: int) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	var side: float = tile_meters(level)
	var origin: Vector2 = WorldPosition.origin
	for z: int in range(floori((view.position.y + origin.y) / side), ceili((view.end.y + origin.y) / side)):
		for x: int in range(floori((view.position.x + origin.x) / side), ceili((view.end.x + origin.x) / side)):
			result.append(Vector3i(x, z, level))
	return result
