# Streiche auf dem Server (E-174): an Haustüren und an Mitspielenden der eigenen Gruppe. Zugriff: Server.pranks.
#
# Haustür: request_play → man steht so lange dort, wie der Streich braucht (tick) → er sitzt → nach ein paar Sekunden kommt jemand
#   heraus (PrankWorld.send_out → PrankResident) → entwischt oder erwischt. Wer erwischt wurde, macht es zuerst wieder gut
#   (request_make_good), bevor der nächste Streich geht.
# Mitspieler: request_friend hängt der Person etwas an, bis sie es abnimmt (request_take_off) oder es abfällt.
#
# Gespeichert wird nur, ob die eigene Gruppe einem Streiche spielen darf (PlayerState.allows_pranks). Alles andere gilt für heute.
class_name PrankService
extends RefCounted

## Was an Türen und an Figuren hängt, hat sich geändert (alle sehen dasselbe: world_view).
signal world_changed
## Für diese Spieler hat sich der eigene Stand geändert (view_for).
signal changed(player_ids: Array[int])

## Zähler: gelungene Streiche, davon Meisterstreiche, und Scherze an Mitspielenden.
const STAT_DONE: String = "pranks_done"
const STAT_MASTER: String = "pranks_master"
const STAT_FRIENDS: String = "pranks_friends"
## Unter diesem Namen zählt die Woche die Wiederholungen (Progression.repeat_xp).
const REPEAT_KEY: String = "prank"

var _server: Node
# Spieler → {path, prank, left, is_make_good}: steht gerade an einer Tür und ist beschäftigt.
var _works: Dictionary[int, Dictionary] = {}
# Tür (Pfad) → {prank, culprit, left (bis jemand kommt), resident, rest}. Solange es den Eintrag gibt,
# spielt man hier keinen weiteren Streich.
var _doors: Dictionary[String, Dictionary] = {}
# Spieler → {path, prank, left}: wurde erwischt und muss es wiedergutmachen.
var _debts: Dictionary[int, Dictionary] = {}
# Spieler → {prank, note, by, by_name, left, told}: trägt gerade einen Scherz.
var _worn: Dictionary[int, Dictionary] = {}
# Spieler → so lange hat er noch Ruhe vor Scherzen.
var _friend_rest: Dictionary[int, float] = {}


func _init(server: Node) -> void:
	_server = server


func config() -> PrankConfig:
	return GameData.pranks


func clear() -> void:
	for path: String in _doors:
		_send_home(_doors[path])
	_works.clear()
	_doors.clear()
	_debts.clear()
	_worn.clear()
	_friend_rest.clear()
	world_changed.emit()


## Spieler ist gegangen. Kommt gerade jemand aus dem Haus, findet er niemanden mehr.
func forget(player_id: int) -> void:
	_works.erase(player_id)
	_friend_rest.erase(player_id)
	if _debts.has(player_id):
		_settle(player_id)
	if _worn.erase(player_id):
		world_changed.emit()


## Was alle sehen: {doors: {Pfad der Tür: Streich}, worn: {Spieler: {prank, note}}}.
func world_view() -> Dictionary:
	var doors: Dictionary = {}
	for path: String in _doors:
		if not String(_doors[path]["prank"]).is_empty():
			doors[path] = _doors[path]["prank"]
	var worn: Dictionary = {}
	for player_id: int in _worn:
		worn[player_id] = {"prank": _worn[player_id]["prank"], "note": _worn[player_id]["note"]}
	return {"doors": doors, "worn": worn}


## Was nur diese Person angeht: {allows, danger (0 bis 2), debt: Pfad der Tür oder "", debt_prank, knows: merkt sie, dass etwas an ihr hängt?}.
func view_for(player_id: int) -> Dictionary:
	var state: PlayerState = _server.get_state(player_id)
	var debt: Dictionary = _debts.get(player_id, {})
	return {"allows": state == null or state.allows_pranks, "danger": _danger_for(player_id), "debt": debt.get("path", ""),
		"debt_prank": debt.get("prank", ""), "knows": _worn.has(player_id) and bool(_worn[player_id]["told"])}


func _danger_for(player_id: int) -> int:
	var danger: int = 0
	for path: String in _doors:
		var entry: Dictionary = _doors[path]
		if entry["culprit"] != player_id:
			continue
		if entry["left"] > 0.0:
			danger = maxi(danger, 1)
		elif is_instance_valid(entry["resident"]):
			danger = maxi(danger, (entry["resident"] as PrankResident).danger)
	return danger


# ------------------------------------------------------------------------------------------------------------- Haustür

func request_play(player_id: int, door: PrankDoor, prank_id: String) -> RequestResult:
	var prank: PrankData = GameData.get_prank(prank_id)
	var state: PlayerState = _server.get_state(player_id)
	if door == null or state == null or prank == null or prank.target != PrankData.Target.HOUSE:
		return RequestResult.failure(_tr("Diesen Streich gibt es nicht."))
	var problem: String = _problem_at(player_id, door)
	if problem.is_empty() and _debts.has(player_id):
		problem = _tr("Bring zuerst den letzten Streich in Ordnung.")
	if problem.is_empty() and _doors.has(_path(door)):
		problem = _tr("Hier sind sie noch wachsam. Versuch es später oder an einer anderen Tür.")
	if problem.is_empty() and not _has_items(state, prank):
		problem = _tr("Dafür brauchst du %d × %s.") % [prank.item_count, _tr(prank.item.display_name)]
	if not problem.is_empty():
		return _server._fail(player_id, problem)
	_start_work(player_id, door, prank, prank.work_seconds, false)
	return RequestResult.success()


## Erwischt: an derselben Tür putzen oder sich entschuldigen.
func request_make_good(player_id: int, door: PrankDoor) -> RequestResult:
	if door == null or not _debts.has(player_id) or _debts[player_id]["path"] != _path(door):
		return RequestResult.failure(_tr("Hier gibt es nichts gutzumachen."))
	var problem: String = _problem_at(player_id, door)
	if not problem.is_empty():
		return _server._fail(player_id, problem)
	var prank: PrankData = GameData.get_prank(_debts[player_id]["prank"])
	_start_work(player_id, door, prank, prank.make_good_seconds, true)
	return RequestResult.success()


func _problem_at(player_id: int, door: PrankDoor) -> String:
	if not _server._is_near(player_id, door.global_position, config().door_reach):
		return _tr("Das ist zu weit weg.")
	if _server.horses.is_riding(player_id) or not _server.boats.boat_of(player_id).is_empty():
		return _tr("Steig zuerst aus oder ab.")
	if _works.has(player_id):
		return _tr("Eins nach dem anderen.")
	return ""


func _start_work(player_id: int, door: PrankDoor, prank: PrankData, seconds: float, is_make_good: bool) -> void:
	_works[player_id] = {"path": _path(door), "prank": prank.id, "left": seconds, "is_make_good": is_make_good}
	if seconds <= 0.0:
		_finish_work(player_id, door)


## Läuft viermal pro Sekunde (Server, zusammen mit den Kanus).
func tick(delta: float) -> void:
	_tick_works(delta)
	_tick_doors(delta)
	_tick_debts(delta)
	_tick_worn(delta)


func _tick_works(delta: float) -> void:
	for player_id: int in _works.keys():
		var work: Dictionary = _works[player_id]
		var door: PrankDoor = _door_at(work["path"])
		if door == null or not _server._is_near(player_id, door.global_position, config().door_reach):
			_works.erase(player_id)
			_server._notify(player_id, _tr("Du bist weggegangen, bevor du fertig warst."))
			continue
		work["left"] -= delta
		if work["left"] <= 0.0:
			_finish_work(player_id, door)


func _finish_work(player_id: int, door: PrankDoor) -> void:
	var work: Dictionary = _works[player_id]
	var prank: PrankData = GameData.get_prank(work["prank"])
	var state: PlayerState = _server.get_state(player_id)
	_works.erase(player_id)
	if work["is_make_good"]:
		if _debts.has(player_id):
			_settle(player_id)
			_server._notify(player_id, _tr("Alles wieder gut. Schwamm drüber!"))
		return
	# In der Zwischenzeit kann jemand anders schneller gewesen sein oder das Material fehlen.
	if _doors.has(work["path"]) or not _has_items(state, prank):
		_server._notify(player_id, _tr("Das hat nicht geklappt."))
		return
	if prank.item != null:
		state.inventory.remove(prank.item.id, prank.item_count)
	_doors[work["path"]] = {"prank": prank.id, "culprit": player_id, "left": randf_range(prank.answer_seconds.x, prank.answer_seconds.y),
		"resident": null, "rest": config().rest_seconds}
	_server._notify(player_id, _tr("Schnell weg, gleich kommt jemand! Oder traust du dich, zuzuschauen?"))
	_world_shows(prank.sound, door.step_place() + Vector3.UP)
	world_changed.emit()
	_tell([player_id])


func _tick_doors(delta: float) -> void:
	for path: String in _doors.keys():
		var entry: Dictionary = _doors[path]
		if entry["left"] > 0.0:
			entry["left"] -= delta
			if entry["left"] <= 0.0:
				_open_door(path, entry)
		elif not is_instance_valid(entry["resident"]):
			# Niemand ist draussen: Das Haus hat Ruhe. Was noch vor der Tür liegt, gehört dem, der es gutmachen muss.
			entry["rest"] -= delta
			if entry["rest"] <= 0.0 and not _is_owed(path):
				_doors.erase(path)
				world_changed.emit()


func _open_door(path: String, entry: Dictionary) -> void:
	var door: PrankDoor = _door_at(path)
	var world: PrankWorld = _world()
	var culprit: int = entry["culprit"]
	if door == null or world == null:  # so weit weggerannt, dass das Haus gar nicht mehr geladen ist
		_on_decided(PrankResident.UNSEEN, path)
		_on_went_in(path)
		return
	var resident: PrankResident = world.send_out(door, _server.get_player_node(culprit))
	entry["resident"] = resident
	resident.has_to_clean = GameData.get_prank(entry["prank"]).prop != null
	resident.danger_changed.connect(func() -> void: _tell([culprit]))
	resident.decided.connect(_on_decided.bind(path))
	resident.went_in.connect(_on_went_in.bind(path))
	_tell([culprit])


func _on_decided(outcome: StringName, path: String) -> void:
	if not _doors.has(path):
		return
	var culprit: int = _doors[path]["culprit"]
	var state: PlayerState = _server.get_state(culprit)
	if state == null:
		return
	match outcome:
		PrankResident.CAUGHT:
			_debts[culprit] = {"path": path, "prank": _doors[path]["prank"], "left": config().forget_seconds}
			_server._notify(culprit, _tr("Erwischt! Geh zurück zur Tür und mach es wieder gut."))
		PrankResident.MASTER:
			_server._notify(culprit, _tr("Meisterstreich! Ganz nah dabei, und niemand hat dich gesehen."))
			_server.count_stats(culprit, {STAT_DONE: 1, STAT_MASTER: 1})
		PrankResident.LOST:
			_server._notify(culprit, _tr("Entwischt! Der Streich ist geglückt."))
			_server.count_stat(culprit, STAT_DONE)
		_:
			_server._notify(culprit, _tr("Geglückt! Niemand hat dich gesehen."))
			_server.count_stat(culprit, STAT_DONE)
	# Gleich viel, ob erwischt oder nicht (E-173).
	_server.grant_xp(culprit, state.progression.repeat_xp(REPEAT_KEY, config().reward_xp, ServerTime.week_index(), false))
	_tell([culprit])


# Wieder im Haus: Die Tür ist sauber, ausser jemand muss das noch selbst machen.
func _on_went_in(path: String) -> void:
	if not _doors.has(path):
		return
	var entry: Dictionary = _doors[path]
	if entry["resident"] == null and entry["left"] > 0.0:
		return
	_send_home(entry)
	if not _is_owed(path):
		entry["prank"] = ""
	world_changed.emit()


func _send_home(entry: Dictionary) -> void:
	var resident: Variant = entry["resident"]
	entry["resident"] = null
	if is_instance_valid(resident) and not (resident as Node).is_queued_for_deletion():
		(resident as Node).queue_free()


func _is_owed(path: String) -> bool:
	return _debts.values().any(func(debt: Dictionary) -> bool: return debt["path"] == path)


func _tick_debts(delta: float) -> void:
	for player_id: int in _debts.keys():
		_debts[player_id]["left"] -= delta
		if _debts[player_id]["left"] <= 0.0:
			_settle(player_id)


# Wiedergutgemacht oder vergessen: Vor der Tür liegt nichts mehr.
func _settle(player_id: int) -> void:
	var path: String = _debts[player_id]["path"]
	_debts.erase(player_id)
	if _doors.has(path) and not is_instance_valid(_doors[path]["resident"]):
		_doors[path]["prank"] = ""
	world_changed.emit()
	_tell([player_id])


# ---------------------------------------------------------------------------------------------------------- Mitspieler

func request_friend(player_id: int, target_id: int, prank_id: String) -> RequestResult:
	var prank: PrankData = GameData.get_prank(prank_id)
	var target: PlayerState = _server.get_state(target_id)
	if prank == null or target == null or player_id == target_id or prank.target != PrankData.Target.PLAYER:
		return RequestResult.failure(_tr("Diesen Streich gibt es nicht."))
	var problem: String = _problem_with(player_id, target_id, target)
	if not problem.is_empty():
		return _server._fail(player_id, problem)
	_worn[target_id] = {"prank": prank.id, "note": randi_range(0, prank.notes.size() - 1) if not prank.notes.is_empty() else -1, "by": player_id,
		"by_name": _server.display_name_of(player_id), "left": config().wear_seconds, "told": false}
	_server.count_stat(player_id, STAT_FRIENDS)
	_server._notify(player_id, _tr("Geschafft! %s hat nichts gemerkt.") % _server.display_name_of(target_id))
	world_changed.emit()
	return RequestResult.success()


func _problem_with(player_id: int, target_id: int, target: PlayerState) -> String:
	var me: Node3D = _server.get_player_node(player_id)
	var other: Node3D = _server.get_player_node(target_id)
	if me == null or other == null or not target_id in _server.groups.members_of(player_id):
		return _tr("Das geht nur in der eigenen Gruppe.")
	if not target.allows_pranks or _server.chat.is_blocked_between(player_id, target_id):
		return _tr("%s möchte keine Streiche.") % _server.display_name_of(target_id)
	if me.global_position.distance_to(other.global_position) > config().friend_reach:
		return _tr("Schleich dich näher an.")
	if not is_behind(me.global_position, other.global_position, other.get_yaw(), config().behind_degrees):
		return _tr("Von vorne sieht man dich kommen. Schleich dich von hinten an.")
	if _worn.has(target_id) or _friend_rest.has(target_id):
		return _tr("%s hat gerade erst einen Streich erlebt.") % _server.display_name_of(target_id)
	return ""


## Steht jemand so weit neben der Blickrichtung des anderen, dass dieser ihn nicht sieht? yaw 0 = Blick nach −Z.
static func is_behind(place: Vector3, other: Vector3, yaw: float, degrees: float) -> bool:
	var way := Vector3(place.x - other.x, 0.0, place.z - other.z)
	return way.length() > 0.01 and rad_to_deg(Vector3.FORWARD.rotated(Vector3.UP, yaw).angle_to(way)) >= degrees


## Den Scherz abnehmen, den man trägt. Erst jetzt erfährt man, von wem er war.
func request_take_off(player_id: int) -> RequestResult:
	if not _worn.has(player_id):
		return RequestResult.failure(_tr("An dir hängt nichts."))
	var by: int = _worn[player_id]["by"]
	_drop(player_id)
	if _server.get_state(by) != null:
		_server._notify(by, _tr("%s hat deinen Streich entdeckt!") % _server.display_name_of(player_id))
	return RequestResult.success()


func request_allow(player_id: int, allows: bool) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null:
		return RequestResult.failure(_tr("Ungültige Anfrage."))
	state.allows_pranks = allows
	if not allows and _worn.has(player_id):
		_drop(player_id)
	_tell([player_id])
	return RequestResult.success()


func _tick_worn(delta: float) -> void:
	for player_id: int in _friend_rest.keys():
		_friend_rest[player_id] -= delta
		if _friend_rest[player_id] <= 0.0:
			_friend_rest.erase(player_id)
	for player_id: int in _worn.keys():
		var entry: Dictionary = _worn[player_id]
		entry["left"] -= delta
		if entry["left"] <= 0.0:
			_drop(player_id)
		elif not entry["told"] and entry["left"] <= config().wear_seconds - config().tell_seconds:
			entry["told"] = true
			_server._notify(player_id, _tr("Irgendetwas stimmt nicht mit dir … Schau im Gruppenfenster nach."))
			_tell([player_id])


func _drop(player_id: int) -> void:
	var entry: Dictionary = _worn[player_id]
	_worn.erase(player_id)
	_friend_rest[player_id] = config().friend_rest_seconds
	_server._notify(player_id, "%s %s" % [_tr(GameData.get_prank(entry["prank"]).found_text), _tr("Das war %s!") % entry["by_name"]])
	world_changed.emit()
	_tell([player_id])


# --------------------------------------------------------------------------------------------------------------- Hilfen

func _has_items(state: PlayerState, prank: PrankData) -> bool:
	return prank.item == null or state.inventory.has(prank.item.id, prank.item_count)


func _path(door: PrankDoor) -> String:
	return String(Client.path_of(door))


func _door_at(path: String) -> PrankDoor:
	return Client.resolve(NodePath(path)) as PrankDoor


func _world() -> PrankWorld:
	return _server.get_tree().get_first_node_in_group(PrankWorld.GROUP) as PrankWorld


func _world_shows(sound: StringName, place: Vector3) -> void:
	if not sound.is_empty() and _world() != null:
		_world().play_for_all(sound, place)


func _tell(player_ids: Array[int]) -> void:
	changed.emit(player_ids)


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
