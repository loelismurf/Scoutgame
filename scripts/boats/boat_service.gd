# Kanus auf dem Server (E-105): mieten, einsteigen, aussteigen, zurückgeben, Rundkurs. Zugriff: Server.boats.
#
# Wie beim Reiten bewegt das Programm der steuernden Person die eigene Figur, der Server prüft das Tempo (PlayerSync) und
# merkt sich, wer in welchem Kanu sitzt. Kanus sind geliehen und stehen darum in keinem Spielstand.
class_name BoatService
extends RefCounted

## Kanus oder ihre Besatzung haben sich geändert (alle sehen dasselbe: world_view).
signal world_changed

const STAT_LAPS: String = "canoe_laps"
const STAT_BEST: String = "canoe_best_s"
## Damit melden sich Aufgaben (MinigameObjective): «canoe:round».
const EVENT_LAP: String = "canoe:round"
## So weit neben dem Kanu landet man beim Aussteigen auf dem Wasser.
const SIDE_STEP: float = 1.3

var _server: Node
# ID → {dock, owner (Konto), owner_name, driver, passenger (Spieler oder 0), position (WorldPosition), yaw, next (Boje, −1 = noch nicht gestartet), started, idle}
var _boats: Dictionary[String, Dictionary] = {}
var _time: float = 0.0


func _init(server: Node) -> void:
	_server = server


func config() -> BoatConfig:
	return GameData.boats


func world_view() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for boat_id: String in _boats:
		var boat: Dictionary = _boats[boat_id]
		result.append({"id": boat_id, "dock": boat["dock"], "owner": boat["owner_name"], "driver": boat["driver"], "passenger": boat["passenger"],
			"position": _place(boat).to_list(), "yaw": boat["yaw"], "next": boat["next"]})
	return result


## Kanu, in dem diese Person sitzt (leer = in keinem).
func boat_of(player_id: int) -> String:
	for boat_id: String in _boats:
		if player_id in [_boats[boat_id]["driver"], _boats[boat_id]["passenger"]]:
			return boat_id
	return ""


## Höchsttempo für die Bewegungsprüfung; 0 = sitzt in keinem Kanu.
func speed_limit(player_id: int) -> float:
	return config().speed * config().pair_factor if not boat_of(player_id).is_empty() else 0.0


func request_rent(player_id: int, dock_id: String) -> RequestResult:
	var dock: BoatDock = _dock(dock_id)
	var state: PlayerState = _server.get_state(player_id)
	if dock == null or state == null:
		return RequestResult.failure(_tr("Diesen Verleih gibt es nicht."))
	if not boat_of(player_id).is_empty() or _server.horses.is_riding(player_id):
		return RequestResult.failure(_tr("Steig zuerst aus oder ab."))
	if _place_of(player_id).distance_to(dock.global_position) > config().rent_reach:
		return _server._fail(player_id, _tr("Das ist zu weit weg."))
	if not state.progression.spend_batzen(config().rent_price):
		return _server._fail(player_id, _tr("Dafür reichen deine Batzen nicht (%d nötig).") % config().rent_price)
	for boat_id: String in _boats.keys():  # jede Person hat höchstens ein Kanu; ein liegen gelassenes geht zurück
		if _boats[boat_id]["owner"] == state.account_id and _is_empty(_boats[boat_id]):
			_boats.erase(boat_id)
	var place: Vector3 = _on_water(dock.launch_position())
	_boats[Uuid.v4()] = {"dock": dock_id, "owner": state.account_id, "owner_name": _server.display_name_of(player_id), "driver": player_id,
		"passenger": 0, "position": WorldPosition.of(place), "yaw": dock.launch_yaw(), "next": -1, "started": 0.0, "idle": 0.0}
	_server.teleport_player(player_id, WorldPosition.of(place), dock.launch_yaw())
	_server._notify(player_id, _tr("Schwimmweste an und los! Zum Zurückgeben beim Steg aussteigen."))
	world_changed.emit()
	return RequestResult.success()


## Einsteigen: ins eigene leere Kanu zum Steuern, in ein bemanntes als zweite Person.
func request_board(player_id: int, boat_id: String) -> RequestResult:
	var boat: Dictionary = _boats.get(boat_id, {})
	if boat.is_empty() or not boat_of(player_id).is_empty() or _server.horses.is_riding(player_id):
		return RequestResult.failure(_tr("Hier kannst du nicht einsteigen."))
	if _place_of(player_id).distance_to(_place(boat).scene()) > config().board_reach:
		return _server._fail(player_id, _tr("Das ist zu weit weg."))
	if boat["driver"] != 0 and boat["passenger"] != 0:
		return _server._fail(player_id, _tr("Das Kanu ist voll."))
	if boat["driver"] == 0:
		if boat["owner"] != _account(player_id):
			return _server._fail(player_id, _tr("Dieses Kanu hat %s gemietet.") % boat["owner_name"])
		boat["driver"] = player_id
	else:
		boat["passenger"] = player_id
	_server.teleport_player(player_id, _place(boat), boat["yaw"])
	world_changed.emit()
	return RequestResult.success()


func request_leave(player_id: int) -> RequestResult:
	var boat_id: String = boat_of(player_id)
	if boat_id.is_empty():
		return RequestResult.failure(_tr("Du sitzt in keinem Kanu."))
	var boat: Dictionary = _boats[boat_id]
	_update_place(boat)
	var dock: BoatDock = _dock(boat["dock"])
	var at_dock: bool = dock != null and dock.launch_position().distance_to(_place(boat).scene()) <= config().return_reach
	var place: WorldPosition = WorldPosition.of(dock.step_off_position()) if at_dock \
		else _place(boat).moved(Basis(Vector3.UP, boat["yaw"]).x * SIDE_STEP)
	_get_out(boat, player_id)
	if at_dock and _is_empty(boat):
		_boats.erase(boat_id)
		_server._notify(player_id, _tr("Kanu zurückgegeben. Danke!"))
	_server.teleport_player(player_id, place, boat["yaw"])
	world_changed.emit()
	return RequestResult.success()


## Aussteigen ohne Ortswechsel (Tür betreten, Spiel verlassen).
func force_leave(player_id: int) -> void:
	var boat_id: String = boat_of(player_id)
	if boat_id.is_empty():
		return
	_get_out(_boats[boat_id], player_id)
	world_changed.emit()


func forget(player_id: int) -> void:
	force_leave(player_id)


func clear() -> void:
	_boats.clear()
	_time = 0.0
	world_changed.emit()


## Mehrmals pro Sekunde: Bojen prüfen, leere Kanus zurückschicken.
func tick(seconds: float) -> void:
	_time += seconds
	for boat_id: String in _boats.keys():
		var boat: Dictionary = _boats[boat_id]
		if _is_empty(boat):
			boat["idle"] += seconds
			if boat["idle"] >= config().idle_minutes * 60.0:
				_boats.erase(boat_id)
				world_changed.emit()
			continue
		_update_place(boat)
		_check_course(boat)


# Runde: Boje 1 startet die Zeit, dann alle der Reihe nach, am Schluss wieder Boje 1.
func _check_course(boat: Dictionary) -> void:
	var dock: BoatDock = _dock(boat["dock"])
	if dock == null or dock.course.is_empty():
		return
	var next: int = maxi(boat["next"], 0)
	var buoy: Vector2 = dock.course[next % dock.course.size()]
	if _place(boat).flat_distance_to(WorldPosition.new(buoy.x, 0.0, buoy.y)) > config().buoy_radius:
		return
	if next < dock.course.size():
		if boat["next"] < 0:
			boat["started"] = _time
		boat["next"] = next + 1
	else:
		_finish_lap(boat, roundi(_time - float(boat["started"])))
		boat["next"] = 1  # gleich weiter in die nächste Runde
		boat["started"] = _time
	world_changed.emit()


func _finish_lap(boat: Dictionary, seconds: int) -> void:
	for player_id: int in [boat["driver"], boat["passenger"]]:
		var state: PlayerState = _server.get_state(player_id) if player_id != 0 else null
		if state == null:
			continue
		var best: int = state.progression.get_stat(STAT_BEST)
		var text: String = _tr("Rundkurs geschafft in %d:%02d!") % [floori(seconds / 60.0), seconds % 60]
		if best > 0 and seconds < best:
			text += " " + _tr("Deine schnellste Runde.")
		_server._notify(player_id, text)
		if state.progression.get_stat(STAT_LAPS) == 0:
			_server.grant_xp(player_id, config().first_lap_xp, ["natur"] as Array[String])
		state.progression.lower_stat(STAT_BEST, maxi(seconds, 1))
		_server.count_stat(player_id, STAT_LAPS)
		_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, EVENT_LAP))


func _get_out(boat: Dictionary, player_id: int) -> void:
	if boat["driver"] == player_id:
		boat["driver"] = boat["passenger"]  # die zweite Person übernimmt
		boat["passenger"] = 0
	else:
		boat["passenger"] = 0
	boat["idle"] = 0.0
	if _is_empty(boat):
		boat["next"] = -1


func _update_place(boat: Dictionary) -> void:
	var node: Node3D = _server.get_player_node(boat["driver"]) if boat["driver"] != 0 else null
	if node != null and is_instance_valid(node) and node.is_inside_tree():
		boat["position"] = WorldPosition.of(_on_water(node.global_position))
		boat["yaw"] = float(node.call("get_yaw"))


func _place(boat: Dictionary) -> WorldPosition:
	return boat["position"]


func _on_water(place: Vector3) -> Vector3:
	var world := _server.get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var level: float = world.water_level_at(place) if world != null else -INF
	return Vector3(place.x, level, place.z) if is_finite(level) else place


func _is_empty(boat: Dictionary) -> bool:
	return boat["driver"] == 0 and boat["passenger"] == 0


func _dock(dock_id: String) -> BoatDock:
	return BoatDock.find(_server.get_tree(), dock_id)


func _place_of(player_id: int) -> Vector3:
	var node: Node3D = _server.get_player_node(player_id)
	return node.global_position if node != null and node.is_inside_tree() else Vector3.INF


func _account(player_id: int) -> String:
	var state: PlayerState = _server.get_state(player_id)
	return state.account_id if state != null else ""


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
