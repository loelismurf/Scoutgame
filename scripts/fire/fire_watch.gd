# Feuerwache auf dem Server (E-130): Wer ein Feuer anzündet, passt darauf auf. Zugriff: Server.fires.
#
# Geht die Person weg, wird sie gewarnt. Sie kann das Feuer löschen oder die Wache übergeben: an eine Figur in der Nähe (die
# bleibt dann dort stehen) oder an einen Mitspieler, der zustimmen muss (AskService). Bleibt es allein, löscht es nach einer Weile
# jemand anders. Eine Strafe gibt es nicht. Werte: data/balancing/fire_watch.tres.
#
# Dorffeuer (Campfire.tended_by): Eine Figur des Dorfes macht es selbst an, wenn sie daran sitzt, und löscht es, wenn sie geht (E-145).
#
# Feuer werden über ihren Pfad in der Szene unterschieden und stehen in keinem Spielstand: Nach dem Neustart sind alle aus.
class_name FireWatch
extends RefCounted

## Ein Feuer brennt, ist aus oder hat eine andere Wache (alle sehen dasselbe: world_view).
signal changed

const CONFIG: FireWatchConfig = preload("res://data/balancing/fire_watch.tres")

var _server: Node
# Pfad → {place: WorldPosition, keeper: Spieler (0 = niemand), npc: Npc oder null, giver: wer es übergeben hat, seconds, away, warned}
var _fires: Dictionary[String, Dictionary] = {}


func _init(server: Node) -> void:
	_server = server


## Alle brennenden Feuer: Pfad → {keeper: Spieler oder 0, name: Wer aufpasst}.
func world_view() -> Dictionary:
	var result: Dictionary = {}
	for path: String in _fires:
		var fire: Dictionary = _fires[path]
		var npc: Npc = _npc_of(fire)
		var name: String = _server.display_name_of(fire["keeper"]) if fire["keeper"] != 0 else npc.data.display_name if npc != null else ""
		result[path] = {"keeper": fire["keeper"], "name": name}
	return result


## Passt diese Person gerade auf ein Feuer auf?
func is_keeper(player_id: int) -> bool:
	return _fires.values().any(func(entry: Dictionary) -> bool: return entry["keeper"] == player_id)


func is_burning(fire: Campfire) -> bool:
	return _fires.has(_path(fire))


# --- Anfragen -----------------------------------------------------------------------------------

func request_light(player_id: int, fire: Campfire) -> RequestResult:
	var refused: RequestResult = _check(player_id, fire)
	if refused != null:
		return refused
	if fire.is_ruined(_server.get_state(player_id)):
		return _server._fail(player_id, _tr("Diese Feuerstelle ist noch verwildert."))
	light(player_id, fire)
	return RequestResult.success()


## Das Feuer brennt ab jetzt, und player_id passt auf (auch nach dem Feuer-Minispiel, Server.request_light_fire).
func light(player_id: int, fire: Campfire) -> void:
	if is_burning(fire):
		return
	_fires[_path(fire)] = {"place": WorldPosition.of(fire.global_position), "keeper": player_id, "npc": null, "giver": player_id, "seconds": 0.0,
		"away": 0.0, "warned": false}
	changed.emit()


## Löschen darf, wer selbst aufpasst. Andere nur, wenn die Wache nicht da ist.
func request_douse(player_id: int, fire: Campfire) -> RequestResult:
	var refused: RequestResult = _check(player_id, fire, true)
	if refused != null:
		return refused
	var entry: Dictionary = _fires[_path(fire)]
	var keeper: int = entry["keeper"]
	if entry.get("tended", false) and _npc_of(entry) != null:
		return _server._fail(player_id, _tr("%s passt auf dieses Feuer auf.") % _npc_of(entry).data.display_name)
	if keeper != 0 and keeper != player_id and _distance(keeper, entry["place"]) <= CONFIG.warn_distance:
		return _server._fail(player_id, _tr("%s passt auf dieses Feuer auf.") % _server.display_name_of(keeper))
	_put_out(_path(fire))
	return RequestResult.success()


## Feuerwache an eine Figur in der Nähe übergeben. Sie bleibt dort, bis das Feuer aus ist.
func request_hand_to_npc(player_id: int, fire: Campfire, npc: Npc) -> RequestResult:
	var refused: RequestResult = _check_keeper(player_id, fire)
	if refused != null:
		return refused
	var is_mine: bool = npc != null and (not npc.is_companion() or _server.companion_manager().companion_of(player_id) == npc)
	if not is_mine or not can_watch(npc, fire.global_position):
		return _server._fail(player_id, _tr("Diese Figur ist nicht in der Nähe."))
	var entry: Dictionary = _fires[_path(fire)]
	entry["keeper"] = 0
	entry["npc"] = npc
	entry["giver"] = player_id
	entry["seconds"] = 0.0
	_server.talks.keep(npc, true)
	if npc.is_companion():
		_server.companion_manager().send_to(player_id, fire.global_position + fire.global_position.direction_to(npc.global_position) * CONFIG.seat_distance)
	_server._notify(player_id, _tr("%s passt jetzt auf das Feuer auf.") % npc.data.display_name)
	changed.emit()
	return RequestResult.success()


## Einen Mitspieler in der Nähe bitten. Er muss zustimmen.
func request_ask_player(player_id: int, fire: Campfire, target_id: int) -> RequestResult:
	var refused: RequestResult = _check_keeper(player_id, fire)
	if refused != null:
		return refused
	if target_id == player_id or _distance(target_id, WorldPosition.of(fire.global_position)) > CONFIG.helper_radius:
		return _server._fail(player_id, _tr("Diese Person ist nicht in der Nähe."))
	return _server.asks.open(player_id, target_id, _tr("%s bittet dich, auf das Feuer aufzupassen.") % _server.display_name_of(player_id),
		_hand_to_player.bind(player_id, _path(fire), target_id))


func _hand_to_player(player_id: int, path: String, target_id: int) -> void:
	var entry: Dictionary = _fires.get(path, {})
	if entry.is_empty() or entry["keeper"] != player_id:
		_server._notify(target_id, _tr("Das Feuer ist schon aus."))
		return
	entry["keeper"] = target_id
	entry["warned"] = false
	entry["away"] = 0.0
	_server._notify(player_id, _tr("%s passt jetzt auf das Feuer auf.") % _server.display_name_of(target_id))
	_server._notify(target_id, _tr("Du hast jetzt die Feuerwache. Bleib beim Feuer, oder lösch es."))
	changed.emit()


# --- Regelmässig ----------------------------------------------------------------------------------

## Schaut bei jedem Feuer nach, ob noch jemand da ist (Server, jede Sekunde).
func tick(delta: float) -> void:
	_tend_village_fires()
	for path: String in _fires.keys():
		var entry: Dictionary = _fires[path]
		if entry["keeper"] != 0:
			_watch_player(path, entry, delta)
		elif not entry.get("tended", false):
			_watch_npc(path, entry, delta)


func _watch_player(path: String, entry: Dictionary, delta: float) -> void:
	var keeper: int = entry["keeper"]
	var distance: float = _distance(keeper, entry["place"])
	if distance <= CONFIG.return_distance:
		entry["warned"] = false
		entry["away"] = 0.0
		if Client.resolve(NodePath(path)) == null:  # abgebaut
			_put_out(path)
	if distance <= CONFIG.warn_distance:
		return
	if not entry["warned"]:
		entry["warned"] = true
		_server.player_message.emit(keeper, _tr("Feuer nicht allein lassen!"),
			_tr("Dein Feuer brennt noch. Geh zurück und lösch es, oder übergib die Feuerwache jemandem, der dort bleibt."))
	entry["away"] += delta
	if distance > CONFIG.lost_distance or entry["away"] > CONFIG.lost_seconds:
		_put_out(path)
		_server._notify(keeper, _tr("Dein Feuer war allein. Zum Glück hat es jemand gelöscht."))


# Dorffeuer brennen, solange die Figur daran sitzt, die es hütet. Hat es jemand anders angezündet, bleibt es dessen Feuer.
func _tend_village_fires() -> void:
	for fire: Campfire in _server.get_tree().get_nodes_in_group(Campfire.GROUP):
		if fire.tended_by.is_empty():
			continue
		var npc: Npc = _tender_at(fire)
		var entry: Dictionary = _fires.get(_path(fire), {})
		if npc != null and entry.is_empty():
			_fires[_path(fire)] = {"place": WorldPosition.of(fire.global_position), "keeper": 0, "npc": npc, "giver": 0, "seconds": 0.0,
				"away": 0.0, "warned": false, "tended": true}
			changed.emit()
		elif npc == null and entry.get("tended", false):
			_fires.erase(_path(fire))
			changed.emit()


# Die Figur, die dieses Feuer hütet, wenn sie gerade daran sitzt (sonst null).
func _tender_at(fire: Campfire) -> Npc:
	for npc: Npc in _server.get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == fire.tended_by and not npc.is_in_scene and not npc.is_walking and npc.is_visible_in_tree() \
				and npc.global_position.distance_to(fire.global_position) <= CONFIG.tended_radius:
			return npc
	return null


func _watch_npc(path: String, entry: Dictionary, delta: float) -> void:
	entry["seconds"] += delta
	var npc: Npc = _npc_of(entry)
	if npc == null or not npc.is_visible_in_tree():  # weit weg oder in einer Szene der Geschichte
		_put_out(path)
	elif entry["seconds"] > CONFIG.npc_seconds:
		var text: String = _tr("%s hat das Feuer gelöscht und geht weiter.") % npc.data.display_name
		_put_out(path)
		if _server.get_state(entry["giver"]) != null:
			_server._notify(entry["giver"], text)


## Spieler ist gegangen: Seine Feuer gehen aus.
func forget(player_id: int) -> void:
	for path: String in _fires.keys():
		if _fires[path]["keeper"] == player_id:
			_put_out(path)


func clear() -> void:
	for path: String in _fires.keys():
		_put_out(path)


func _put_out(path: String) -> void:
	var entry: Dictionary = _fires[path]
	_fires.erase(path)
	var npc: Npc = _npc_of(entry)
	if npc != null:
		_server.talks.keep(npc, false)
		if npc.is_companion():
			_server.companion_manager().follow(entry["giver"])
	changed.emit()


# --- Prüfungen --------------------------------------------------------------------------------------

## Kann diese Figur auf ein Feuer an diesem Ort aufpassen? (auch für die Auswahl im Fenster)
static func can_watch(npc: Npc, place: Vector3) -> bool:
	return npc.is_visible_in_tree() and npc.global_position.distance_to(place) <= CONFIG.helper_radius


func _check(player_id: int, fire: Campfire, must_burn: bool = false) -> RequestResult:
	if fire == null or _server.get_state(player_id) == null:
		return RequestResult.failure(_tr("Hier ist keine Feuerstelle."))
	if not _server._is_near(player_id, fire.global_position, GameData.rules.max_use_distance):
		return _server._fail(player_id, _tr("Das ist zu weit weg."))
	if must_burn and not is_burning(fire):
		return _server._fail(player_id, _tr("Das Feuer ist schon aus."))
	return null


func _check_keeper(player_id: int, fire: Campfire) -> RequestResult:
	var refused: RequestResult = _check(player_id, fire, true)
	if refused == null and _fires[_path(fire)]["keeper"] != player_id:
		return _server._fail(player_id, _tr("Du hast hier keine Feuerwache."))
	return refused


func _npc_of(entry: Dictionary) -> Npc:
	return entry["npc"] if is_instance_valid(entry["npc"]) else null


func _path(fire: Campfire) -> String:
	return String(Client.path_of(fire))


func _distance(player_id: int, place: WorldPosition) -> float:
	var node: Node3D = _server.get_player_node(player_id)
	return WorldPosition.of(node.global_position).distance_to(place) if node != null else INF


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
