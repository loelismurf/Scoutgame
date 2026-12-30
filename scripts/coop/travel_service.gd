# Reisen mit einem Befehl im Chat (E-131): nach Hause, nach Lindwil, zu einem Mitspieler, der zustimmt, oder
# zurück an die Stelle, von der man zuletzt heimgereist ist. Zugriff: Server.travel.
#
# Reisen kann man nur aus der offenen Welt, nicht mitten in einer Szene der Geschichte, und nicht, solange man die Feuerwache hat.
# Ein Pferd bleibt stehen, wo es ist, ein Kanu geht zurück an den Steg. Werte und Orte: data/balancing/travel.tres.
class_name TravelService
extends RefCounted

const CONFIG: TravelConfig = preload("res://data/balancing/travel.tres")
const WORLD_LAYER: int = 1

## Für Tests: feste Zeit in Millisekunden (−1 = echte Zeit).
var now_override: int = -1

var _server: Node
# Spieler → Zeitpunkt der letzten Reise (ms)
var _last: Dictionary[int, int] = {}


func _init(server: Node) -> void:
	_server = server


## Nach Hause: vor das eigene Gartentor. Wer noch kein Haus hat, wohnt bei Tante Vreni.
## number: welches Grundstück, wenn man zwei hat (0 = das erste).
func request_home(player_id: int, number: int = 0) -> RequestResult:
	var refused: RequestResult = _check(player_id)
	if refused != null:
		return refused
	var plots: Array[HomePlot] = HomeService.plots_of(_server.get_tree(), Permissions.player_owner(_server.get_state(player_id).account_id))
	if not plots.is_empty():
		var plot: HomePlot = plots[clampi(number - 1, 0, plots.size() - 1)]
		_go(player_id, plot.world_gate(-CONFIG.gate_distance), plot.global_rotation.y + PI)
		_server._notify(player_id, _tr("Willkommen zu Hause!"))
	else:
		_go(player_id, WorldPosition.new(CONFIG.first_home_place.x, 0.0, CONFIG.first_home_place.y), deg_to_rad(CONFIG.first_home_yaw))
		_server._notify(player_id, _tr("Du wohnst bei Tante Vreni, bis du ein eigenes Haus baust."))
	return RequestResult.success()


func request_village(player_id: int) -> RequestResult:
	var refused: RequestResult = _check(player_id)
	if refused != null:
		return refused
	_go(player_id, WorldPosition.new(CONFIG.village_place.x, 0.0, CONFIG.village_place.y), deg_to_rad(CONFIG.village_yaw))
	_server._notify(player_id, _tr("Du bist auf dem Dorfplatz von Lindwil."))
	return RequestResult.success()


## Zurück dorthin, wo man zuletzt mit einem Befehl abgereist ist. So geht eine lange Wanderung weiter, wo sie aufgehört hat.
func request_back(player_id: int) -> RequestResult:
	var refused: RequestResult = _check(player_id)
	if refused != null:
		return refused
	var place: WorldPosition = _server.get_state(player_id).way_back
	if place == null:
		return _server._fail(player_id, _tr("Es gibt noch keinen Ort zum Zurückkehren. Das Spiel merkt ihn sich, wenn du von weit her heimreist."))
	_go(player_id, place, 0.0)
	_server._notify(player_id, _tr("Weiter geht's, wo du aufgehört hast."))
	return RequestResult.success()


## Einen Mitspieler besuchen. Er muss zustimmen (AskService).
func request_visit(player_id: int, person: String) -> RequestResult:
	var refused: RequestResult = _check(player_id)
	if refused != null:
		return refused
	var target_id: int = _find(player_id, person)
	if target_id == 0:
		return _server._fail(player_id, _tr("«%s» ist gerade nicht im Spiel.") % person)
	return _server.asks.open(player_id, target_id, _tr("%s möchte zu dir kommen.") % _server.display_name_of(player_id),
		_visit.bind(player_id, target_id))


func _visit(player_id: int, target_id: int) -> void:
	var target: Node3D = _server.get_player_node(target_id)
	if _check(player_id) != null or target == null:
		return
	if StoryInstances.is_instance_position(target.global_position):
		_server._notify(player_id, _tr("%s ist gerade an einem Ort, an den du nicht mitkommen kannst.") % _server.display_name_of(target_id))
		return
	_go(player_id, WorldPosition.of(_beside(target)), 0.0, false)
	_server._notify(target_id, _tr("%s ist da!") % _server.display_name_of(player_id))


func forget(player_id: int) -> void:
	_last.erase(player_id)


func clear() -> void:
	_last.clear()


# --- Hilfen -----------------------------------------------------------------------------------------

# Darf diese Person jetzt reisen? null = ja.
func _check(player_id: int) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var node: Node3D = _server.get_player_node(player_id)
	if state == null or node == null:
		return RequestResult.failure("")
	if not CONFIG.after_quest.is_empty() and not state.quest_log.is_completed(CONFIG.after_quest):
		return _server._fail(player_id, _tr("Reisebefehle gehen, sobald du in Lindwil angekommen bist."))
	if StoryInstances.is_instance_position(node.global_position):
		return _server._fail(player_id, _tr("Von hier aus geht das nicht. Nimm zuerst den Ausgang."))
	if _server.fires.is_keeper(player_id):
		return _server._fail(player_id, _tr("Du hast noch die Feuerwache. Lösch dein Feuer oder übergib die Wache, dann kannst du reisen."))
	var left: float = CONFIG.pause_seconds - (_now() - _last.get(player_id, -1000000)) / 1000.0
	if left > 0.0:
		return _server._fail(player_id, _tr("Du bist eben erst gereist. Warte noch %d Sekunden.") % ceili(left))
	return null


func _go(player_id: int, place: WorldPosition, yaw: float, on_ground: bool = true) -> void:
	_last[player_id] = _now()
	var from: WorldPosition = WorldPosition.of(_server.get_player_node(player_id).global_position)
	if from.flat_distance_to(place) >= CONFIG.way_back_distance and not _is_easy_to_reach(player_id, from):
		_server.get_state(player_id).way_back = from
	_server.horses.force_dismount(player_id)
	_server.boats.force_leave(player_id)
	var world := _server.get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	if world != null and on_ground:
		place = world.ground_at(place, 0.1)
	_server.teleport_player(player_id, place, yaw)


# Kommt man mit «/haus» oder «/lindwil» sowieso wieder hierher? Dann bleibt der Ort der langen Wanderung gemerkt.
func _is_easy_to_reach(player_id: int, place: WorldPosition) -> bool:
	for plot: HomePlot in HomeService.plots_of(_server.get_tree(), Permissions.player_owner(_server.get_state(player_id).account_id)):
		if plot.world_gate(0.0).flat_distance_to(place) < CONFIG.way_back_distance:
			return true
	return [CONFIG.village_place, CONFIG.first_home_place].any(func(stop: Vector2) -> bool:
		return WorldPosition.new(stop.x, 0.0, stop.y).flat_distance_to(place) < CONFIG.way_back_distance)


# Ein freier Platz neben einer Person, sonst genau bei ihr (im Haus stünde man sonst in der Wand).
func _beside(target: Node3D) -> Vector3:
	var from: Vector3 = target.global_position + Vector3.UP
	for turn: int in 8:
		var place: Vector3 = target.global_position + Vector3.BACK.rotated(Vector3.UP, turn * TAU / 8.0) * CONFIG.visit_distance
		var space: PhysicsDirectSpaceState3D = target.get_world_3d().direct_space_state
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, place + Vector3.UP, WORLD_LAYER)).is_empty():
			continue
		var floor_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(place + Vector3.UP, place + Vector3.DOWN, WORLD_LAYER))
		if not floor_hit.is_empty():
			return (floor_hit["position"] as Vector3) + Vector3.UP * 0.1
	return target.global_position


# Spieler mit diesem Namen, sonst der einzige, dessen Name so anfängt (0 = niemand).
func _find(player_id: int, person: String) -> int:
	var wanted: String = person.strip_edges().to_lower()
	var similar: Array[int] = []
	for other: int in _server.get_player_ids():
		var name: String = String(_server.display_name_of(other)).to_lower()
		if other == player_id or wanted.is_empty() or _server.get_player_node(other) == null:
			continue
		if name == wanted:
			return other
		if name.begins_with(wanted):
			similar.append(other)
	return similar[0] if similar.size() == 1 else 0


func _now() -> int:
	return now_override if now_override >= 0 else Time.get_ticks_msec()


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
