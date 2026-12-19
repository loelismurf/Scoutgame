# Tauscht Spielerfiguren über das Netzwerk aus (Block B, Woche 6). Hängt in scenes/main/main.tscn.
#
# Ablauf beim Beitreten:
#   Client: Verbindung steht → _hello(Name) an den Server
#   Server: prüft den Namen (NameFilter), legt eine RemotePlayer-Figur an, antwortet mit _welcome
#           (wer schon da ist) und meldet allen anderen _player_joined.
# Während des Spiels (position_updates_per_second, network.tres):
#   Client → Server: eigene Position (_submit_transform). Der Server prüft sie mit MovementCheck;
#                    unmögliche Sprünge setzt er zurück (_correct_position).
#   Server → alle:   Positionen aller Figuren (_receive_transforms).
#
# Der Server schickt einem Client erst etwas, NACHDEM dieser _hello gesendet hat – dann ist dessen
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

## Ein Spieler ist dazugekommen oder gegangen (für Anzeigen wie «Wer ist online?»).
signal roster_changed

## Die eigene Figur dieses Programms.
@export var player: Player

# Alle bekannten Spieler: peer_id → Anzeigename (auch der Host mit 1, falls er mitspielt).
var _names: Dictionary = {}
# Figuren der anderen: peer_id → RemotePlayer
var _avatars: Dictionary = {}
# Nur auf dem Server: Clients, die _hello geschickt haben → letzte geprüfte Position
# { peer_id: { "position": Vector3, "yaw": float, "time": float } }
var _joined: Dictionary = {}
var _welcomed: bool = false
var _spawn_point: Vector3 = Vector3.ZERO
var _max_speed: float = 0.0
var _send_timer: Timer


func _ready() -> void:
	Network.ensure_started()
	if player != null:
		_spawn_point = player.global_position
	var player_config := load(PLAYER_CONFIG_PATH) as PlayerConfig
	_max_speed = player_config.sprint_speed
	if not Network.is_online():
		return
	Network.peer_disconnected.connect(_on_peer_disconnected)
	Network.connection_lost.connect(_on_connection_lost)
	_send_timer = Timer.new()
	_send_timer.wait_time = 1.0 / maxf(Network.config.position_updates_per_second, 1.0)
	_send_timer.timeout.connect(_on_send_tick)
	add_child(_send_timer)
	_send_timer.start()
	if Network.is_server():
		if Network.has_local_player():
			_names[multiplayer.get_unique_id()] = NameFilter.clean(Network.player_name, 1)
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_send_hello()
	else:
		Network.connected_to_server.connect(_send_hello, CONNECT_ONE_SHOT)


# --------------------------------------------------------------------------------------------
# Abfragen
# --------------------------------------------------------------------------------------------

## Anzeigenamen aller Spieler, die gerade da sind (inklusive der eigenen Figur).
func get_player_names() -> Array[String]:
	var result: Array[String] = []
	for player_name: String in _names.values():
		result.append(player_name)
	result.sort()
	return result


## Die Figur eines anderen Spielers (oder null).
func get_avatar(peer_id: int) -> RemotePlayer:
	return _avatars.get(peer_id)


func get_avatar_count() -> int:
	return _avatars.size()


# --------------------------------------------------------------------------------------------
# Senden (Taktgeber)
# --------------------------------------------------------------------------------------------

func _on_send_tick() -> void:
	if Network.is_server():
		_broadcast_transforms()
	elif _welcomed and player != null:
		_submit_transform.rpc_id(1, player.global_position, player.get_yaw())


func _broadcast_transforms() -> void:
	if _joined.is_empty():
		return
	var transforms: Dictionary = {}
	for peer_id: int in _joined:
		var entry: Dictionary = _joined[peer_id]
		transforms[peer_id] = [entry["position"], entry["yaw"]]
	if Network.has_local_player() and player != null:
		transforms[multiplayer.get_unique_id()] = [player.global_position, player.get_yaw()]
	for peer_id: int in _joined:
		_receive_transforms.rpc_id(peer_id, transforms)


func _send_hello() -> void:
	_hello.rpc_id(1, Network.player_name)


# --------------------------------------------------------------------------------------------
# Nachrichten an den Server
# --------------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _hello(wanted_name: String) -> void:
	if not multiplayer.is_server():
		return
	var peer_id: int = multiplayer.get_remote_sender_id()
	if _joined.has(peer_id):
		return
	var clean_name: String = NameFilter.clean(wanted_name, peer_id % 1000)
	var start_position: Vector3 = _next_spawn_position()
	_joined[peer_id] = {"position": start_position, "yaw": 0.0, "time": _now()}
	_names[peer_id] = clean_name
	_spawn_avatar(peer_id, clean_name)
	_welcome.rpc_id(peer_id, _names, start_position)
	for other_id: int in _joined:
		if other_id != peer_id:
			_player_joined.rpc_id(other_id, peer_id, clean_name)
	_announce("%s ist dabei." % clean_name)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_transform(new_position: Vector3, yaw: float) -> void:
	if not multiplayer.is_server():
		return
	var peer_id: int = multiplayer.get_remote_sender_id()
	if not _joined.has(peer_id):
		return
	var entry: Dictionary = _joined[peer_id]
	var now: float = _now()
	var plausible: bool = MovementCheck.is_plausible(entry["position"], new_position,
		now - float(entry["time"]), _max_speed, Network.config)
	# Nach einem Sturz über den Weltrand setzt sich die Figur selbst an ihren Startplatz zurück.
	var respawned: bool = new_position.distance_to(_spawn_point) \
		<= SPAWN_RING_RADIUS + Network.config.distance_tolerance
	if not plausible and not respawned:
		_correct_position.rpc_id(peer_id, entry["position"])
		return
	entry["position"] = new_position
	entry["yaw"] = yaw
	entry["time"] = now
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null:
		if not avatar.has_position():
			print("PlayerSync: Server sieht «%s»." % avatar.display_name)
		avatar.set_target(new_position, yaw)


# --------------------------------------------------------------------------------------------
# Nachrichten an die Clients
# --------------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _welcome(names: Dictionary, start_position: Vector3) -> void:
	_welcomed = true
	if player != null:
		player.restore_transform(start_position, player.get_yaw())
	var own_id: int = multiplayer.get_unique_id()
	_names = names
	for peer_id: int in names:
		if peer_id != own_id:
			_spawn_avatar(peer_id, names[peer_id])
	roster_changed.emit()
	print("PlayerSync: Beigetreten als «%s» – %d Spieler da." % [names.get(own_id, "?"), names.size()])


@rpc("authority", "call_remote", "reliable")
func _player_joined(peer_id: int, player_name: String) -> void:
	_names[peer_id] = player_name
	_spawn_avatar(peer_id, player_name)
	_announce("%s ist dabei." % player_name)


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
		avatar.set_target(data[0], data[1])
		if first_sight:
			print("PlayerSync: «%s» sieht «%s»." % [_names.get(own_id, "?"), avatar.display_name])


@rpc("authority", "call_remote", "reliable")
func _correct_position(valid_position: Vector3) -> void:
	if player != null:
		player.restore_transform(valid_position, player.get_yaw())


# --------------------------------------------------------------------------------------------
# Kommen und Gehen
# --------------------------------------------------------------------------------------------

func _on_peer_disconnected(peer_id: int) -> void:
	if not Network.is_server() or not _joined.has(peer_id):
		return
	_joined.erase(peer_id)
	for other_id: int in _joined:
		_player_left.rpc_id(other_id, peer_id)
	_remove_player(peer_id)


func _on_connection_lost(_reason: String) -> void:
	# Das Startmenü zeigt Network.last_error an.
	get_tree().change_scene_to_file.call_deferred(START_MENU_SCENE)


func _spawn_avatar(peer_id: int, player_name: String) -> void:
	if _avatars.has(peer_id):
		return
	var avatar := REMOTE_PLAYER_SCENE.instantiate() as RemotePlayer
	avatar.setup(peer_id, player_name, Network.config.remote_smoothing)
	add_child(avatar)
	_avatars[peer_id] = avatar
	roster_changed.emit()


func _remove_player(peer_id: int) -> void:
	var player_name: String = _names.get(peer_id, "")
	_names.erase(peer_id)
	var avatar: RemotePlayer = _avatars.get(peer_id)
	if avatar != null:
		avatar.queue_free()
	_avatars.erase(peer_id)
	if not player_name.is_empty():
		_announce("%s ist gegangen." % player_name)
	roster_changed.emit()


func _announce(text: String) -> void:
	Events.system_message.emit(text)
	print("PlayerSync: %s" % text)


# Freier Platz im Kreis um den Startpunkt (Platz 0 hat der Host).
func _next_spawn_position() -> Vector3:
	var slot: int = (_joined.size() + 1) % SPAWN_RING_SLOTS
	var angle: float = TAU * slot / SPAWN_RING_SLOTS
	return _spawn_point + Vector3(sin(angle), 0.0, cos(angle)) * SPAWN_RING_RADIUS


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
