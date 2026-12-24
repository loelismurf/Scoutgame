# Wegweiser zum nächsten Dorf (Taste N): sucht das nächste Dorf, zeigt es in der Welt mit Namen und Entfernung und
# gibt es der Minikarte, dem Kompass und der Karte weiter. Reine Anzeige, der Server weiss nichts davon.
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

var _label: Label3D
var _timer: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_label = Label3D.new()
	_label.modulate = COLOR
	_label.outline_modulate = Color(0.1, 0.07, 0.04)
	_label.font_size = 80
	_label.outline_size = 22
	_label.pixel_size = 0.0007
	_label.fixed_size = true
	_label.no_depth_test = true
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.render_priority = 10
	_label.visible = false
	add_child(_label)


static func of(node: Node) -> VillageGuide:
	return node.get_tree().get_first_node_in_group(GROUP) as VillageGuide if node.is_inside_tree() else null


## Schaltet die Anzeige ein oder aus.
func toggle() -> void:
	is_active = not is_active
	village = null
	_timer = SEARCH_SECONDS
	if is_active:
		search()
	_label.visible = village != null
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


## Alle Dörfer in der Umgebung, die es heute schon gibt.
func villages_near(place: Vector2) -> Array[Village]:
	var result: Array[Village] = []
	for fixed: String in CONFIG.fixed_villages:
		result.append(_village(fixed, fixed, CONFIG.fixed_villages[fixed], true))
	var world: GameWorld = GameWorld.of(self)
	if world == null or world.streamer.sampler == null or world.streamer.sampler.planner == null:
		return result
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	var today: int = clock.day() if clock != null else 0
	var state: PlayerState = Client.get_state()
	for plan: SettlementPlan in world.streamer.sampler.planner.settlements_in(Rect2(place, Vector2.ZERO).grow(CONFIG.search_distance)):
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
	_label.visible = village != null
	if village == null:
		return
	var world: GameWorld = GameWorld.of(self)
	var place := Vector3(village.center.x, 0, village.center.y)
	_label.global_position = world.ground_position(place) + Vector3.UP * MARKER_HEIGHT
	_label.text = "%s\n%d m\n▼" % [village.label(), roundi(distance() / 10.0) * 10]
