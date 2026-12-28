# NPC-Begleiter (Konzept Balancing 6: Koop-Missionen solo mit Luca oder Ayla). Hängt als «Companions»
# in der Welt (scenes/world/tannental.tscn).
#
# Der Server entscheidet, wer wen begleitet (request_come / request_dismiss / send_to); alle Programme
# bewegen die Begleiter danach gleich: folgen der Spielfigur (etwas langsamer) oder gehen zu einem Ziel.
# Solange eine Figur begleitet, ist sie an ihrem Platz im Dorf nicht zu sehen.
# Nichts davon wird gespeichert: Nach dem Neustart sind alle wieder zuhause.
class_name CompanionManager
extends Node3D

const GROUP: StringName = &"companion_managers"
const NPC_SCENE: PackedScene = preload("res://scenes/npc/npc.tscn")
const MODE_FOLLOW: String = "follow"
const MODE_GO: String = "go"

# npc_id → {owner: Spieler-ID, mode, target: WorldPosition, figure: Npc, home: Npc}
var _companions: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	WorldPosition.stay_at_zero(self)
	if Network.is_online() and Network.is_server():
		var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
		if sync != null:
			sync.player_entered.connect(_send_all)


func config() -> GroupConfig:
	return GameData.groups


## Begleiter dieses Spielers (oder null).
func companion_of(player_id: int) -> Npc:
	for npc_id: String in _companions:
		if int(_companions[npc_id]["owner"]) == player_id:
			return _companions[npc_id]["figure"]
	return null


## Wen begleitet diese Figur gerade? (−1 = niemanden)
func owner_of(npc_id: String) -> int:
	return int(_companions[npc_id]["owner"]) if _companions.has(npc_id) else -1


# --- Server -----------------------------------------------------------------------------------

func request_come(player_id: int, npc_id: String) -> RequestResult:
	var npc: NpcData = GameData.get_npc(npc_id)
	if npc == null or not npc.can_accompany:
		return RequestResult.failure(TranslationServer.translate("Diese Figur kommt nicht mit."))
	if not Server._is_near_npc(player_id, npc_id):
		return Server._fail(player_id, TranslationServer.translate("Geh näher hin."))
	if owner_of(npc_id) >= 0:
		return Server._fail(player_id, TranslationServer.translate("%s ist schon mit jemandem unterwegs.") % npc.display_name)
	if companion_of(player_id) != null:
		return Server._fail(player_id, TranslationServer.translate("Du hast schon eine Begleitung."))
	_apply(npc_id, player_id, MODE_FOLLOW, Vector3.ZERO)
	Server._notify(player_id, "%s: %s" % [npc.display_name, TranslationServer.translate(npc.accompany_text)])
	return RequestResult.success()


func request_dismiss(player_id: int) -> RequestResult:
	var figure: Npc = companion_of(player_id)
	if figure == null:
		return RequestResult.failure(TranslationServer.translate("Du hast keine Begleitung."))
	Server._notify(player_id, "%s: %s" % [figure.data.display_name, TranslationServer.translate(figure.data.dismiss_text)])
	_apply(figure.data.id, -1, MODE_FOLLOW, Vector3.ZERO)
	return RequestResult.success()


## Begleiter zu einem Ort schicken (z. B. ans andere Ufer). Gibt die geschätzte Gehzeit (s) zurück.
func send_to(player_id: int, target: Vector3) -> float:
	var figure: Npc = companion_of(player_id)
	if figure == null:
		return -1.0
	_apply(figure.data.id, player_id, MODE_GO, target)
	return figure.global_position.distance_to(target) / maxf(config().companion_speed, 0.1)


## Begleiter wieder folgen lassen.
func follow(player_id: int) -> void:
	var figure: Npc = companion_of(player_id)
	if figure != null:
		_apply(figure.data.id, player_id, MODE_FOLLOW, Vector3.ZERO)


## Ist der Begleiter dieses Spielers nahe bei diesem Ort?
func is_companion_at(player_id: int, position: Vector3, distance: float) -> bool:
	var figure: Npc = companion_of(player_id)
	return figure != null and _flat_distance(figure.global_position, position) <= distance


## Spieler ist gegangen: Begleiter geht nach Hause.
func release(player_id: int) -> void:
	var figure: Npc = companion_of(player_id)
	if figure != null:
		_apply(figure.data.id, -1, MODE_FOLLOW, Vector3.ZERO)


func _apply(npc_id: String, owner: int, mode: String, target: Vector3) -> void:
	_set_state(npc_id, owner, mode, target)
	if Network.is_online() and Network.is_server():
		_sync.rpc(npc_id, owner, mode, WorldPosition.of(target).pack())


func _send_all(peer_id: int) -> void:
	for npc_id: String in _companions:
		var entry: Dictionary = _companions[npc_id]
		_sync.rpc_id(peer_id, npc_id, int(entry["owner"]), String(entry["mode"]), (entry["target"] as WorldPosition).pack())


@rpc("authority", "call_remote", "reliable")
func _sync(npc_id: String, owner: int, mode: String, target: PackedFloat64Array) -> void:
	_set_state(npc_id, owner, mode, WorldPosition.from_list(target).scene())


# --- Alle Programme: Figuren anlegen, bewegen ----------------------------------------------------

func _set_state(npc_id: String, owner: int, mode: String, target: Vector3) -> void:
	var home: Npc = _home_of(npc_id)
	if owner < 0:
		if _companions.has(npc_id):
			var figure: Npc = _companions[npc_id]["figure"]
			remove_child(figure)
			figure.queue_free()
			_companions.erase(npc_id)
		_set_homes_away(npc_id, false)
		return
	if not _companions.has(npc_id):
		var figure: Npc = NPC_SCENE.instantiate()
		figure.data = GameData.get_npc(npc_id)
		figure.use_schedule = false  # der Begleiter folgt der Spielfigur, nicht dem Tagesplan
		figure.name = "Companion_%s" % npc_id
		add_child(figure)
		figure.global_position = home.global_position if home != null else _owner_position(owner)
		_companions[npc_id] = {"figure": figure}
		_set_homes_away(npc_id, true)
	_companions[npc_id]["owner"] = owner
	_companions[npc_id]["mode"] = mode
	_companions[npc_id]["target"] = WorldPosition.of(target)


func _physics_process(delta: float) -> void:
	for npc_id: String in _companions:
		var entry: Dictionary = _companions[npc_id]
		var figure: Npc = entry["figure"]
		var goal: Vector3 = (entry["target"] as WorldPosition).scene()
		var stop_at: float = 0.3
		if entry["mode"] == MODE_FOLLOW:
			var owner_figure: Node3D = _owner_figure(int(entry["owner"]))
			if owner_figure == null:
				continue
			goal = owner_figure.global_position
			stop_at = config().companion_follow_distance
			if _flat_distance(figure.global_position, goal) > config().companion_catch_up_distance:
				figure.global_position = _ground(goal + owner_figure.global_basis.z * stop_at)
				continue
		_step(figure, goal, stop_at, delta)


func _step(figure: Npc, goal: Vector3, stop_at: float, delta: float) -> void:
	var to_goal := Vector3(goal.x - figure.global_position.x, 0.0, goal.z - figure.global_position.z)
	var distance: float = to_goal.length()
	if distance <= stop_at:
		return
	var step: float = minf(config().companion_speed * delta, distance - stop_at)
	var next: Vector3 = figure.global_position + to_goal / distance * step
	figure.global_position = _ground(next)
	figure.rotation.y = atan2(to_goal.x, to_goal.z)


func _owner_figure(owner: int) -> Node3D:
	var registered: Node3D = Server.get_player_node(owner)
	if registered != null:
		return registered
	if Client.is_remote() and owner == multiplayer.get_unique_id():
		return get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	return sync.get_avatar(owner) if sync != null else null


func _owner_position(owner: int) -> Vector3:
	var figure: Node3D = _owner_figure(owner)
	return figure.global_position if figure != null else global_position


func _home_of(npc_id: String) -> Npc:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data != null and npc.data.id == npc_id and not npc.is_companion():
			return npc
	return null


# Solange die Figur mitgeht, steht sie nirgends sonst – weder im Dorf noch in einer Szene der Geschichte.
func _set_homes_away(npc_id: String, away: bool) -> void:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data != null and npc.data.id == npc_id and not npc.is_companion():
			npc.set_away(&"companion", away)


func _ground(position: Vector3) -> Vector3:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	return world.ground_position(position) if world != null else position


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
