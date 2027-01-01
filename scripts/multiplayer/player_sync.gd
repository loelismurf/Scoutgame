# Tauscht Spielerfiguren über das Netzwerk aus (Block B, Woche 6). Hängt in scenes/main/main.tscn.
#
# Ablauf beim Beitreten:
#   Server: meldet seine Spielversion (Network, GameVersion). Bei einem anderen Stand fragt der Client, was der Server alles kennt.
#           Passt es nicht zusammen, bricht der Client hier mit einer Meldung ab.
#   Client: Verbindung steht → _ask_identity(zufällige Frage) an den Server
#   Server: weist sich aus → _show_identity (ServerIdentity). Der Client weiss jetzt, welcher Server es ist,
#           auch wenn sich die Adresse geändert hat, und sucht den passenden Zugangsschlüssel.
#   Client: _hello(Name, Zugangsschlüssel, Einladungscode) an den Server. Den Code brauchen nur neue Leute (ServerAccess).
#   Server: Schlüssel → Konto (SaveSession; neu: neues Konto und neuer Schlüssel), Name prüfen
#           (NameFilter), RemotePlayer-Figur anlegen, gespeicherten Stand laden. Antwort _welcome
#           (wer schon da ist, wo du stehst, dein Schlüssel), dann Rucksack/Quests (Client) und
#           Welt (WorldSync). Allen anderen: _player_joined.
#   Beim Gehen speichert der Server den Stand dieses Spielers und vergisst ihn.
# Während des Spiels (position_updates_per_second, network.tres):
#   Client → Server: eigene Position (_submit_transform). Der Server prüft sie mit MovementCheck;
#                    unmögliche Sprünge setzt er zurück (_correct_position).
#   Server → alle:   Positionen aller Figuren (_receive_transforms).
#   Tätigkeiten (Beil schwingen, klettern, sitzen): Client → Server (_submit_move) → alle anderen (_show_move).
#   Taschenlampe ein/aus: Client → Server (_submit_lamp) → alle anderen (_show_lamp); wer dazukommt, erfährt, wessen Lampe brennt.
#   Aussehen: Client → Server nach dem Beitreten und nach jeder Änderung (_submit_look). Der Server prüft es,
#   setzt das verdiente Abzeichen darauf, merkt es sich, solange der Spieler da ist, und schickt es allen (_show_look).
#   Gespeichert ist es nur im Profil des Spielers (ClientProfile). Verdient jemand eine Etappe, geht es von selbst nochmals hinaus.
#
# Der Server schickt einem Client erst etwas, NACHDEM dieser _ask_identity gesendet hat – dann ist dessen
# Hauptszene sicher geladen (RPCs brauchen auf beiden Seiten denselben Node-Pfad).
# Im Solo-Spiel tut diese Datei nichts.
class_name PlayerSync
extends Node

const REMOTE_PLAYER_SCENE: PackedScene = preload("res://scenes/player/remote_player.tscn")
const PLAYER_CONFIG_PATH: String = "res://data/balancing/player.tres"
const START_MENU_SCENE: String = "res://scenes/ui/start_menu.tscn"
## Neue Mitspieler erscheinen im Kreis um den Startpunkt (so viele Meter entfernt), nicht ineinander.
const SPAWN_RING_RADIUS: float = 2.5
const SPAWN_RING_SLOTS: int = 8

## Gruppe, über die Client.gd diesen Node findet.
const GROUP: StringName = &"player_sync"
## So lange wartet der Server, bis er einen abgewiesenen Client trennt (damit der Grund ankommt).
const REJECT_DELAY_SECONDS: float = 0.5
## Tätigkeiten: höchstens so viele pro Sekunde weitergeben und höchstens so lange am Stück.
const MOVES_PER_SECOND: float = 6.0
const MAX_MOVE_SECONDS: float = 5.0
## So oft pro Sekunde nimmt der Server höchstens ein neues Aussehen an.
const LOOKS_PER_SECOND: float = 4.0
## So oft pro Sekunde lässt sich eine Lampe höchstens ein- und ausschalten.
const LAMPS_PER_SECOND: float = 10.0

## Ein Spieler ist dazugekommen oder gegangen (für Anzeigen wie «Wer ist online?»).
signal roster_changed
## Nur Server: Ein Mitspieler ist fertig angemeldet (Zustand geladen) – WorldSync schickt ihm die Welt.
signal player_entered(peer_id: int)

## Die eigene Figur dieses Programms.
@export var player: Player
## Konten und Spielstände der Mitspieler (nur auf dem Server gebraucht).
@export var save_session: SaveSession

# Alle bekannten Spieler: peer_id → Anzeigename (auch der Host mit 1, falls er mitspielt).
var _names: Dictionary = {}
# Figuren der anderen: peer_id → RemotePlayer
var _avatars: Dictionary = {}
# Nur auf dem Server: geprüftes Aussehen aller Spieler (auch des Hosts): peer_id → CharacterLook.to_dict()
var _looks: Dictionary = {}
# Nur auf dem Server: wessen Lampe brennt: peer_id → Gegenstand
var _lamps: Dictionary[int, String] = {}
# Nur auf dem Server: Clients, die _hello geschickt haben → letzte geprüfte Position
# { peer_id: { "position": WorldPosition, "yaw": float, "time": float, "account_id": String } }
var _joined: Dictionary = {}
var _welcomed: bool = false
# Nur beim Client: die gestellte Frage und die geprüfte Kennung des Servers.
var _question: PackedByteArray = PackedByteArray()
var _server_id: String = ""
# Nur auf dem Server: Clients, die schon gefragt haben (eine Antwort pro Verbindung, Unterschreiben kostet Rechenzeit).
var _asked: Dictionary[int, bool] = {}
# Nur auf dem Server: Clients, die sich schon vorgestellt haben (ein Versuch pro Verbindung, damit niemand Codes durchprobiert).
var _greeted: Dictionary[int, bool] = {}
var _spawn_point: WorldPosition = WorldPosition.new()
var _max_speed: float = 0.0
var _send_timer: Timer


func _ready() -> void:
	add_to_group(GROUP)
	Network.ensure_started()
	Server.badge_earned.connect(_on_badge_earned)
	if player != null:
		_spawn_point = WorldPosition.of(player.global_position)
	var player_config := load(PLAYER_CONFIG_PATH) as PlayerConfig
	_max_speed = player_config.sprint_speed
	if not Network.is_online():
		return
	Network.peer_disconnected.connect(_on_peer_disconnected)
	if player != null:
		player.performed.connect(_on_player_performed)
		player.lamp_switched.connect(_on_lamp_switched)
		Events.look_changed.connect(_send_look)
	Network.connection_lost.connect(_on_connection_lost)
	_send_timer = Timer.new()
	_send_timer.wait_time = 1.0 / maxf(Network.config.position_updates_per_second, 1.0)
	_send_timer.timeout.connect(_on_send_tick)
	add_child(_send_timer)
	_send_timer.start()
	if Network.is_server():
		if Network.has_local_player():
			_names[multiplayer.get_unique_id()] = NameFilter.clean(Network.player_name, 1)
			_send_look.call_deferred()  # erst wenn SaveSession Kleider und Abzeichen geladen hat
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_check_version()
	else:
		Network.connected_to_server.connect(_check_version, CONNECT_ONE_SHOT)


# --------------------------------------------------------------------------------------------
# Abfragen
# --------------------------------------------------------------------------------------------

## Darf man losspielen? Als Client erst, wenn der Server geantwortet und den Startort geschickt hat.
func is_welcomed() -> bool:
	return Network.is_server() or _welcomed


## Anzeigenamen aller Spieler, die gerade da sind (inklusive der eigenen Figur).
func get_player_names() -> Array[String]:
	var result: Array[String] = []
	for player_name: String in _names.values():
		result.append(player_name)
	result.sort()
	return result


## Anzeigename eines Mitspielers (leer, wenn unbekannt).
func name_of(peer_id: int) -> String:
	return String(_names.get(peer_id, ""))


## Peer-IDs aller Mitspieler-Figuren.
func get_avatar_ids() -> Array[int]:
	var result: Array[int] = []
	for peer_id: int in _avatars:
		result.append(peer_id)
	return result


## Die Figur eines anderen Spielers (oder null).
func get_avatar(peer_id: int) -> RemotePlayer:
	return _avatars.get(peer_id)


func get_avatar_count() -> int:
	return _avatars.size()


## Nur Server: alle fertig angemeldeten Mitspieler.
func get_joined_peers() -> Array[int]:
	var result: Array[int] = []
	for peer_id: int in _joined:
		result.append(peer_id)
	return result


## Nur Server: Position eines Mitspielers übernehmen, wenn sie plausibel ist (MovementCheck).
## Sonst bleibt die letzte gültige Position, und der Client wird zurückgesetzt. Auch Anfragen
## (Sammeln, Bauen …) schicken ihre Position mit – so prüft der Server mit dem aktuellen Stand.
func accept_position(peer_id: int, new_position: WorldPosition, yaw: float = NAN) -> bool:
	if not _joined.has(peer_id) or new_position == null:
		return false
	var entry: Dictionary = _joined[peer_id]
	var now: float = _now()
	var plausible: bool = MovementCheck.is_plausible(Vector3.ZERO, new_position.minus(entry["position"]),
		now - float(entry["time"]), maxf(_max_speed, maxf(Server.horses.speed_limit(peer_id), Server.boats.speed_limit(peer_id))), Network.config)
	# Nach einem Sturz über den Weltrand setzt sich die Figur selbst an ihren Startplatz zurück.
	var respawned: bool = new_position.distance_to(_spawn_point) \
		<= SPAWN_RING_RADIUS + Network.config.distance_tolerance
	if not plausible and not respawned:
		if peer_id in multiplayer.get_peers():
			_correct_position.rpc_id(peer_id, (entry["position"] as WorldPosition).pack())
		return false
	entry["position"] = new_position
	if is_finite(yaw):
		entry["yaw"] = yaw
	entry["time"] = now
	if not entry.get("seen", false):
		entry["seen"] = true
		print("PlayerSync: Server sieht «%s»." % _names.get(peer_id, "?"))
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null:
		avatar.set_target(new_position.scene(), entry["yaw"])
	return true


## Nur Server: Mitspieler an einen Ort versetzen (Story-Instanz). Die Position gilt sofort als gültig,
## damit die Bewegungsprüfung den Sprung nicht zurücksetzt.
func server_teleport(peer_id: int, place: WorldPosition, yaw: float) -> void:
	if not _joined.has(peer_id):
		return
	var entry: Dictionary = _joined[peer_id]
	entry["position"] = place
	entry["yaw"] = yaw
	entry["time"] = _now()
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null:
		avatar.set_target(place.scene(), yaw)
	if peer_id in multiplayer.get_peers():
		_correct_position.rpc_id(peer_id, place.pack())


# --------------------------------------------------------------------------------------------
# Senden (Taktgeber)
# --------------------------------------------------------------------------------------------

func _on_send_tick() -> void:
	if Network.is_server():
		_broadcast_transforms()
	elif _welcomed and player != null:
		_submit_transform.rpc_id(1, WorldPosition.of(player.global_position).pack(), player.get_yaw())


func _on_player_performed(move: StringName, tool: ItemData, seconds: float) -> void:
	var tool_id: String = tool.id if tool != null else ""
	if Network.is_server():
		_broadcast_move(multiplayer.get_unique_id(), move, tool_id, seconds)
	elif _welcomed:
		_submit_move.rpc_id(1, move, tool_id, seconds)


## Nur Server: Tätigkeit eines Mitspielers prüfen, zeigen und weitergeben. Falsch oder zu schnell = ignorieren.
func accept_move(peer_id: int, move: StringName, tool_id: String, seconds: float) -> bool:
	if not _joined.has(peer_id) or not FigureMoves.is_known(move) or not is_finite(seconds):
		return false
	var entry: Dictionary = _joined[peer_id]
	if _now() - float(entry.get("moved_at", -INF)) < 1.0 / MOVES_PER_SECOND:
		return false
	entry["moved_at"] = _now()
	var state: PlayerState = Server.get_state(peer_id)
	if not tool_id.is_empty() and GameData.get_work_tool(tool_id) == null and (state == null or state.inventory.count(tool_id) <= 0):
		tool_id = ""  # Werkzeug, das nicht im Rucksack ist
	var length: float = clampf(seconds, 0.0, MAX_MOVE_SECONDS)
	_show_move_of(peer_id, move, tool_id, length)
	_broadcast_move(peer_id, move, tool_id, length)
	return true


func _on_lamp_switched(lamp: ItemData) -> void:
	var lamp_id: String = lamp.id if lamp != null else ""
	if Network.is_server():
		_broadcast_lamp(multiplayer.get_unique_id(), lamp_id)
	elif _welcomed:
		_submit_lamp.rpc_id(1, lamp_id)


## Nur Server: Lampe eines Mitspielers prüfen, zeigen und weitergeben. Leuchten darf nur eine Lampe aus seinem Rucksack.
func accept_lamp(peer_id: int, lamp_id: String) -> bool:
	if not _joined.has(peer_id):
		return false
	var entry: Dictionary = _joined[peer_id]
	if _now() - float(entry.get("lamp_at", -INF)) < 1.0 / LAMPS_PER_SECOND:
		return false
	var state: PlayerState = Server.get_state(peer_id)
	if not lamp_id.is_empty() and (not _is_lamp(lamp_id) or state == null or state.inventory.count(lamp_id) <= 0):
		return false
	entry["lamp_at"] = _now()
	_show_lamp_of(peer_id, lamp_id)
	_broadcast_lamp(peer_id, lamp_id)
	return true


func _is_lamp(item_id: String) -> bool:
	var item: ItemData = GameData.get_item(item_id)
	return item != null and item.beam != null


func _broadcast_lamp(from_id: int, lamp_id: String) -> void:
	if lamp_id.is_empty():
		_lamps.erase(from_id)
	else:
		_lamps[from_id] = lamp_id
	for peer_id: int in _joined:
		if peer_id != from_id and peer_id in multiplayer.get_peers():
			_show_lamp.rpc_id(peer_id, from_id, lamp_id)


func _show_lamp_of(peer_id: int, lamp_id: String) -> void:
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null:
		avatar.show_lamp(GameData.get_item(lamp_id) if _is_lamp(lamp_id) else null)


# Eigenes Aussehen bekannt machen: als Client beim Server, als Host direkt bei allen Mitspielern.
func _send_look() -> void:
	var look: Dictionary = (Client.wearable_look() if Network.is_server() else ClientProfile.get_look()).to_dict()
	if Network.is_server():
		_broadcast_look(multiplayer.get_unique_id(), look)
	elif _welcomed:
		_submit_look.rpc_id(1, look)


## Nur Server: Aussehen eines Mitspielers prüfen, zeigen und weitergeben. Unbekannte Werte und fremde Kleider werden zum Standard.
func accept_look(peer_id: int, data: Dictionary) -> bool:
	if not _joined.has(peer_id):
		return false
	var entry: Dictionary = _joined[peer_id]
	if _now() - float(entry.get("dressed_at", -INF)) < 1.0 / LOOKS_PER_SECOND:
		return false
	entry["dressed_at"] = _now()
	var look: Dictionary = Server.dress(peer_id, CharacterLook.from_dict(data)).to_dict()
	_show_look_of(peer_id, look)
	_broadcast_look(peer_id, look)
	return true


# Nur Server: Eine verdiente Etappe kommt von selbst auf die Uniform, auch auf den Bildschirmen der anderen.
func _on_badge_earned(player_id: int, badge: BadgeData) -> void:
	if not badge.is_step() or not _looks.has(player_id):
		return
	var look: Dictionary = Server.dress(player_id, CharacterLook.from_dict(_looks[player_id])).to_dict()
	_show_look_of(player_id, look)
	_broadcast_look(player_id, look)


func _broadcast_look(from_id: int, look: Dictionary) -> void:
	_looks[from_id] = look
	for peer_id: int in _joined:
		if peer_id != from_id and peer_id in multiplayer.get_peers():
			_show_look.rpc_id(peer_id, from_id, look)


func _show_look_of(peer_id: int, look: Dictionary) -> void:
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null:
		avatar.show_look(look)
		print("PlayerSync: Aussehen von «%s» erhalten (Frisur %s)." % [_names.get(peer_id, "?"), look.get("hair", "?")])


func _broadcast_move(from_id: int, move: StringName, tool_id: String, seconds: float) -> void:
	for peer_id: int in _joined:
		if peer_id != from_id and peer_id in multiplayer.get_peers():
			_show_move.rpc_id(peer_id, from_id, move, tool_id, seconds)


func _show_move_of(peer_id: int, move: StringName, tool_id: String, seconds: float) -> void:
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null and FigureMoves.is_known(move):
		var tool: ItemData = GameData.get_work_tool(tool_id)
		avatar.show_move(move, tool if tool != null else GameData.get_item(tool_id), seconds)


func _broadcast_transforms() -> void:
	if _joined.is_empty():
		return
	var transforms: Dictionary = {}
	for peer_id: int in _joined:
		var entry: Dictionary = _joined[peer_id]
		transforms[peer_id] = [(entry["position"] as WorldPosition).pack(), entry["yaw"]]
	if Network.has_local_player() and player != null:
		transforms[multiplayer.get_unique_id()] = [WorldPosition.of(player.global_position).pack(), player.get_yaw()]
	for peer_id: int in _joined:
		_receive_transforms.rpc_id(peer_id, transforms)


# Zuerst muss feststehen, dass beide Programme zusammenpassen; sonst wartet man vergeblich auf Antworten.
func _check_version() -> void:
	if Network.server_version.is_empty():
		await _wait_for(Network.server_version_received)
	if GameVersion.needs_details(Network.server_version):
		Network.ask_server_details()
		await _wait_for(Network.server_details_received)
	if Network.mode != Network.Mode.CLIENT:
		return  # inzwischen getrennt
	if not Network.server_version.is_empty():
		print("PlayerSync: Mein Spiel: %s. Server: %s." % [GameVersion.describe(GameVersion.own()), GameVersion.describe(Network.server_version)])
	if not Network.server_details.is_empty():
		Network.log_differences(Network.server_details, "beim Server")
	var problem: String = GameVersion.problem(Network.server_version, Network.server_details)
	if problem.is_empty():
		_send_question()
	else:
		print("PlayerSync: %s" % problem)
		Network.drop.call_deferred(problem)


# Wartet auf eine Nachricht des Servers, höchstens version_wait_seconds lang.
func _wait_for(answer: Signal) -> void:
	var timer: Timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = Network.config.version_wait_seconds
	timer.timeout.connect(answer.emit)
	add_child(timer)
	timer.start()
	await answer
	timer.queue_free()


func _send_question() -> void:
	_question = ServerIdentity.new_question()
	_ask_identity.rpc_id(1, _question)


# --------------------------------------------------------------------------------------------
# Nachrichten an den Server
# --------------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _ask_identity(question: PackedByteArray) -> void:
	var peer_id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or _asked.has(peer_id):
		return
	_asked[peer_id] = true
	var identity: ServerIdentity = save_session.get_identity() if save_session != null else null
	if identity == null:
		_show_identity.rpc_id(peer_id, "", PackedByteArray())
	else:
		_show_identity.rpc_id(peer_id, identity.public_key(), identity.sign_question(question))


@rpc("any_peer", "call_remote", "reliable")
func _hello(wanted_name: String, access_key: String, invite_code: String) -> void:
	var peer_id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or _greeted.has(peer_id):
		return
	_greeted[peer_id] = true
	server_add_player(peer_id, wanted_name, access_key, invite_code)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_transform(new_position: PackedFloat64Array, yaw: float) -> void:
	if multiplayer.is_server():
		accept_position(multiplayer.get_remote_sender_id(), WorldPosition.from_list(new_position), yaw)


@rpc("any_peer", "call_remote", "reliable")
func _submit_move(move: StringName, tool_id: String, seconds: float) -> void:
	if multiplayer.is_server():
		accept_move(multiplayer.get_remote_sender_id(), move, tool_id, seconds)


@rpc("any_peer", "call_remote", "reliable")
func _submit_lamp(lamp_id: String) -> void:
	if multiplayer.is_server():
		accept_lamp(multiplayer.get_remote_sender_id(), lamp_id)


@rpc("any_peer", "call_remote", "reliable")
func _submit_look(look: Dictionary) -> void:
	if multiplayer.is_server():
		accept_look(multiplayer.get_remote_sender_id(), look)


## Nur Server: einen Mitspieler anmelden (öffentlich, damit Tests es ohne Netzwerk prüfen können).
## Gibt false zurück, wenn er abgewiesen wurde.
func server_add_player(peer_id: int, wanted_name: String, access_key: String, invite_code: String = "") -> bool:
	if _joined.has(peer_id):
		return false
	if save_session != null and not save_session.accepts_players():
		_reject(peer_id, "Der Server kann gerade nicht speichern. Bitte später noch einmal versuchen.")
		return false
	if save_session != null and not save_session.may_enter(access_key, invite_code):
		_reject(peer_id, "Dieser Einladungscode stimmt nicht. Frag die Person, die den Server betreibt."
			if not invite_code.is_empty() else
			"Für diesen Server brauchst du beim ersten Mal einen Einladungscode. Frag die Person, die ihn betreibt.")
		return false
	var account: Dictionary = _resolve_account(access_key)
	var account_id: String = account["account_id"]
	for entry: Dictionary in _joined.values():
		if entry["account_id"] == account_id:
			_reject(peer_id, "Mit diesem Spielstand ist schon jemand verbunden.")
			return false
	var clean_name: String = NameFilter.clean(wanted_name, peer_id % 1000)
	_names[peer_id] = clean_name
	var avatar: RemotePlayer = _spawn_avatar(peer_id, clean_name)
	Server.register_player(peer_id, avatar)
	var saved: Dictionary = save_session.load_player(peer_id, account_id) if save_session != null \
		else {}
	if save_session == null:
		Server.restore_player(peer_id, account_id, {})
	var start_position: WorldPosition = saved.get("position", _spawn_place(_spawn_point))
	var arrival: Node3D = save_session.arrival_point() if save_session != null else null
	if arrival != null and not saved.has("position"):
		start_position = _spawn_place(WorldPosition.of(arrival.global_position))
	var start_yaw: float = saved.get("rotation_y", arrival.global_rotation.y if arrival != null else 0.0)
	_joined[peer_id] = {"position": start_position, "yaw": start_yaw, "time": _now(),
		"account_id": account_id}
	avatar.set_target(start_position.scene(), start_yaw)
	if peer_id in multiplayer.get_peers():
		var world: GameWorld = GameWorld.of(self)
		var land: Dictionary = world.streamer.land.to_dict() if world != null else {}  # mit dem Landbuch
		_welcome.rpc_id(peer_id, _names, start_position.pack(), start_yaw, account["access_key"], land)
		for other_id: int in _joined:
			if other_id != peer_id:
				_player_joined.rpc_id(other_id, peer_id, clean_name)
		for other_id: int in _looks:
			_show_look.rpc_id(peer_id, other_id, _looks[other_id])
		for other_id: int in _lamps:
			_show_lamp.rpc_id(peer_id, other_id, _lamps[other_id])
	Client.push_state(peer_id)
	Client.push_horses(peer_id)
	Client.push_boats(peer_id)
	Client.push_pranks(peer_id)
	Client.push_fires(peer_id)
	Client.push_explored(peer_id)
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock != null and peer_id in multiplayer.get_peers():
		clock.send_time_to(peer_id)
	player_entered.emit(peer_id)
	_announce(tr("%s ist dabei.") % clean_name)
	return true


## Nur Server: Mitspieler abmelden – Stand speichern, dann vergessen.
func server_remove_player(peer_id: int) -> void:
	if not _joined.has(peer_id):
		return
	if save_session != null:
		save_session.save_player(peer_id)
	_joined.erase(peer_id)
	_looks.erase(peer_id)
	_lamps.erase(peer_id)
	Server.remove_player(peer_id)
	for other_id: int in _joined:
		if other_id in multiplayer.get_peers():
			_player_left.rpc_id(other_id, peer_id)
	_remove_player(peer_id)


func _resolve_account(access_key: String) -> Dictionary:
	if save_session != null:
		return save_session.resolve_account(access_key)
	return {"account_id": Uuid.v4(), "access_key": ""}


func _reject(peer_id: int, reason: String) -> void:
	print("PlayerSync: Abgewiesen (%d): %s" % [peer_id, reason])
	if not peer_id in multiplayer.get_peers():
		return
	_rejected.rpc_id(peer_id, reason)
	await get_tree().create_timer(REJECT_DELAY_SECONDS).timeout
	if peer_id in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)


# --------------------------------------------------------------------------------------------
# Nachrichten an die Clients
# --------------------------------------------------------------------------------------------

# Ein Server ohne Ausweis (er speichert gerade nichts) schickt "" – dann gilt wie früher die Adresse.
@rpc("authority", "call_remote", "reliable")
func _show_identity(public_key: String, signature: PackedByteArray) -> void:
	if _question.is_empty():
		return  # nicht gefragt oder schon beantwortet
	_server_id = ServerIdentity.verified_id(public_key, _question, signature)
	_question.clear()
	if _server_id.is_empty() and not public_key.is_empty():
		Network.drop.call_deferred("Der Server konnte sich nicht ausweisen. Dein Zugangsschlüssel wurde nicht gesendet.")
		return
	_hello.rpc_id(1, Network.player_name, ClientProfile.get_access_key(_server_id, Network.server_address),
		Network.invite_code)


@rpc("authority", "call_remote", "reliable")
func _welcome(names: Dictionary, start_position: PackedFloat64Array, start_yaw: float, access_key: String, land: Dictionary) -> void:
	_welcomed = true
	var server_land: LandKey = LandKey.from_dict(land)
	var problem: String = GameVersion.land_problem(server_land)
	if not problem.is_empty():
		Network.drop.call_deferred(problem)
		return
	if GameWorld.of(self) != null:
		GameWorld.of(self).set_land(server_land)  # zuerst das Land, dann der Platz darin
	if not access_key.is_empty():
		ClientProfile.set_access_key(_server_id, Network.server_address, access_key)
	if player != null:
		player.restore_at(WorldPosition.from_list(start_position), start_yaw)
	var own_id: int = multiplayer.get_unique_id()
	_names = names
	for peer_id: int in names:
		if peer_id != own_id:
			_spawn_avatar(peer_id, names[peer_id])
	roster_changed.emit()
	_send_look()
	print("PlayerSync: Beigetreten als «%s» – %d Spieler da." % [names.get(own_id, "?"), names.size()])
	var hint: String = GameVersion.hint(Network.server_version)
	if not hint.is_empty():
		print("PlayerSync: %s" % hint)
		Events.message_requested.emit.call_deferred(tr("Andere Spielversion"), hint)


@rpc("authority", "call_remote", "reliable")
func _player_joined(peer_id: int, player_name: String) -> void:
	_names[peer_id] = player_name
	_spawn_avatar(peer_id, player_name)
	_announce(tr("%s ist dabei.") % player_name)


@rpc("authority", "call_remote", "reliable")
func _player_left(peer_id: int) -> void:
	_remove_player(peer_id)


@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_transforms(transforms: Dictionary) -> void:
	var own_id: int = multiplayer.get_unique_id()
	for peer_id: int in transforms:
		var avatar: RemotePlayer = _avatars.get(peer_id)
		if peer_id == own_id or avatar == null:
			continue
		var data: Array = transforms[peer_id]
		var first_sight: bool = not avatar.has_position()
		avatar.set_target(WorldPosition.from_list(data[0]).scene(), data[1])
		if first_sight:
			print("PlayerSync: «%s» sieht «%s»." % [_names.get(own_id, "?"), avatar.display_name])


@rpc("authority", "call_remote", "reliable")
func _show_move(peer_id: int, move: StringName, tool_id: String, seconds: float) -> void:
	_show_move_of(peer_id, move, tool_id, seconds)


@rpc("authority", "call_remote", "reliable")
func _show_lamp(peer_id: int, lamp_id: String) -> void:
	_show_lamp_of(peer_id, lamp_id)


@rpc("authority", "call_remote", "reliable")
func _show_look(peer_id: int, look: Dictionary) -> void:
	_show_look_of(peer_id, look)


@rpc("authority", "call_remote", "reliable")
func _rejected(reason: String) -> void:
	Network.disconnect_reason = reason


@rpc("authority", "call_remote", "reliable")
func _correct_position(valid_position: PackedFloat64Array) -> void:
	if player != null:
		player.restore_at(WorldPosition.from_list(valid_position), player.get_yaw())


# --------------------------------------------------------------------------------------------
# Kommen und Gehen
# --------------------------------------------------------------------------------------------

func _on_peer_disconnected(peer_id: int) -> void:
	if Network.is_server():
		_asked.erase(peer_id)
		_greeted.erase(peer_id)
		server_remove_player(peer_id)


func _on_connection_lost(_reason: String) -> void:
	# Das Startmenü zeigt Network.last_error an.
	get_tree().change_scene_to_file.call_deferred(START_MENU_SCENE)


func _spawn_avatar(peer_id: int, player_name: String) -> RemotePlayer:
	if _avatars.has(peer_id):
		return _avatars[peer_id]
	var avatar := REMOTE_PLAYER_SCENE.instantiate() as RemotePlayer
	avatar.setup(peer_id, player_name, Network.config.remote_smoothing)
	add_child(avatar)
	_avatars[peer_id] = avatar
	roster_changed.emit()
	return avatar


func _remove_player(peer_id: int) -> void:
	var player_name: String = _names.get(peer_id, "")
	_names.erase(peer_id)
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null:
		avatar.queue_free()
	_avatars.erase(peer_id)
	if not player_name.is_empty():
		_announce(tr("%s ist gegangen.") % player_name)
	roster_changed.emit()


func _announce(text: String) -> void:
	Events.system_message.emit(text)
	print("PlayerSync: %s" % text)


# Freier Platz im Kreis um den Startpunkt (Platz 0 hat der Host).
func _spawn_place(center: WorldPosition) -> WorldPosition:
	var slot: int = (_joined.size() + 1) % SPAWN_RING_SLOTS
	var angle: float = TAU * slot / SPAWN_RING_SLOTS
	return center.moved(Vector3(sin(angle), 0.0, cos(angle)) * SPAWN_RING_RADIUS)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
