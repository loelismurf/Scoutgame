# Wegweiser zum nächsten Dorf (Taste N): sucht das nächste Dorf und gibt es dem Zeiger auf dem Bildschirm (WaypointLayer), der Minikarte,
# dem Kompass und der Karte weiter. Reine Anzeige, der Server weiss nichts davon.
#
# Steht man schon in einem Dorf, zeigt der Wegweiser das nächste andere. Dörfer, die man noch nie besucht hat, heissen
# «Unbekanntes Dorf» – der Name kommt beim Ankommen. Einstellungen: data/map/minimap.tres.
class_name VillageGuide
extends Node3D

const GROUP: StringName = &"village_guide"
const CONFIG: MinimapConfig = preload("res://data/map/minimap.tres")
const COLOR: Color = Color(1.0, 0.62, 0.3)
const SEARCH_SECONDS: float = 1.0
const MARKER_HEIGHT: float = 14.0
const POINTS: Array[String] = ["N", "NO", "O", "SO", "S", "SW", "W", "NW"]


## Ein Dorf, zu dem man gehen kann.
class Village:
	extends RefCounted
	var id: String
	var name: String
	var center: Vector2
	var is_known: bool

	func label() -> String:
		return name if is_known else TranslationServer.translate("Unbekanntes Dorf")


signal changed

var is_active: bool = false
## Das angezeigte Dorf (null = Anzeige aus oder kein Dorf in der Nähe).
var village: Village = null

var _timer: float = 0.0
var _place: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	WorldPosition.follow(self)


static func of(node: Node) -> VillageGuide:
	return node.get_tree().get_first_node_in_group(GROUP) as VillageGuide if node.is_inside_tree() else null


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_place = WorldPosition.shifted(_place, by)
	if village != null:
		village.center = WorldPosition.flat_shifted(village.center, by)


## Schaltet die Anzeige ein oder aus.
func toggle() -> void:
	is_active = not is_active
	village = null
	_timer = SEARCH_SECONDS
	if is_active:
		search()
	changed.emit()


## Sucht das nächste Dorf neu.
func search() -> void:
	var here: Vector3 = _player_position()
	if here == Vector3.INF:
		village = null
		return
	var flat := Vector2(here.x, here.z)
	var best: Village = null
	var best_distance: float = INF
	for candidate: Village in villages_near(flat):
		var distance_to_it: float = flat.distance_to(candidate.center)
		if distance_to_it < CONFIG.arrival_distance:
			continue
		if village != null and candidate.id == village.id:
			distance_to_it -= CONFIG.switch_margin  # bleibt das Ziel, solange kein anderes deutlich näher ist
		if distance_to_it < best_distance:
			best = candidate
			best_distance = distance_to_it
	village = best
	if village != null:
		_place = GameWorld.of(self).ground_position(Vector3(village.center.x, 0, village.center.y)) + Vector3.UP * MARKER_HEIGHT


## Hier zeigt der Zeiger hin: über die Dächer in der Dorfmitte.
func sign_place() -> Vector3:
	return _place


## Alle Dörfer rund um diese Stelle der Szene, die es heute schon gibt.
func villages_near(place: Vector2) -> Array[Village]:
	var result: Array[Village] = []
	for fixed: String in CONFIG.fixed_villages:
		result.append(_village(fixed, fixed, WorldPosition.flat_scene_of(CONFIG.fixed_villages[fixed]), true))
	var world: GameWorld = GameWorld.of(self)
	if world == null or world.streamer.sampler == null or world.streamer.sampler.planner == null:
		return result
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	var today: int = clock.day() if clock != null else 0
	var state: PlayerState = Client.get_state()
	for plan: SettlementPlan in world.streamer.sampler.settlements_in(Rect2(place, Vector2.ZERO).grow(CONFIG.search_distance)):
		if plan.founded_day <= today:
			var known: bool = state != null and state.progression.get_stat("discovery:" + plan.id()) > 0
			result.append(_village(plan.id(), plan.name, plan.center, known))
	return result


## Entfernung in Metern (−1 = kein Ziel).
func distance() -> float:
	var here: Vector3 = _player_position()
	return Vector2(here.x, here.z).distance_to(village.center) if village != null and here != Vector3.INF else -1.0


## Kompassrichtung zum Dorf in Grad (−1 = kein Ziel).
func bearing() -> float:
	var here: Vector3 = _player_position()
	if village == null or here == Vector3.INF:
		return -1.0
	return MapImage.bearing(here, Vector3(village.center.x, 0, village.center.y))


## Eine Zeile für die Anzeige, z. B. «Oberau · 640 m · NO».
func describe() -> String:
	if not is_active:
		return ""
	if village == null:
		return tr("Kein Dorf in der Nähe")
	return "%s · %d m · %s" % [village.label(), roundi(distance() / 10.0) * 10, tr(POINTS[roundi(bearing() / 45.0) % 8])]


func _village(id: String, village_name: String, center: Vector2, is_known: bool) -> Village:
	var result := Village.new()
	result.id = id
	result.name = village_name
	result.center = center
	result.is_known = is_known
	return result


func _player_position() -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if player == null or StoryInstances.is_instance_position(player.global_position):
		return Vector3.INF
	return player.global_position


func _process(delta: float) -> void:
	if not is_active:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = SEARCH_SECONDS
		search()
