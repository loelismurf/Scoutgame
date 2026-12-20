# Verhalten eines Lasttest-Bots (siehe load_bot.gd). Nach dem Beitreten, bis die Zeit um ist:
#   • läuft in plausiblem Tempo zwischen zufälligen Punkten rund um den Treffpunkt (Positionsmeldungen),
#   • alle paar Sekunden eine Aktion: sammeln, Schnellchat, Emote, freier Chat (vor dem Einstieg vom
#     Server abgelehnt – auch das wird gezählt), in die Gruppe einladen oder Einladung annehmen.
# Am Ende eine Zeile «BOT n: FERTIG …» mit Zahlen; load_test.ps1 wertet sie aus.
extends Node

const TIMEOUT_JOIN_SECONDS: float = 60.0
const WALK_SPEED: float = 4.0
const ACTION_SECONDS: float = 2.5
## Rund um die Lagerwiese laufen alle durcheinander (viele sehen sich gegenseitig).
const AREA_CENTER := Vector3(8, 0, 10)
const AREA_RADIUS: float = 22.0

var number: int = 1
var run_seconds: float = 60.0

var _rng := RandomNumberGenerator.new()
var _joined: bool = false
var _join_time: float = 0.0
var _elapsed: float = 0.0
var _since_action: float = 0.0
var _goal: Vector3 = Vector3.ZERO
var _sent: int = 0
var _ok: int = 0
var _refused: int = 0
var _chat_received: int = 0
var _max_seen: int = 0
var _frame_ms_max: float = 0.0
var _lost: String = ""


func _ready() -> void:
	_rng.seed = number * 7919
	Client.inventory_changed.connect(func() -> void:
		if not _joined:
			_joined = true
			_join_time = _elapsed
			print("BOT %d: beigetreten nach %.1f s" % [number, _elapsed]))
	Client.request_finished.connect(func(_action: StringName, ok: bool, _target: Variant) -> void:
		if ok:
			_ok += 1
		else:
			_refused += 1)
	Client.chat_received.connect(func(_entry: Dictionary) -> void: _chat_received += 1)
	Network.connection_lost.connect(func(reason: String) -> void: _lost = reason)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_frame_ms_max = maxf(_frame_ms_max, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if not _lost.is_empty():
		_finish("BOT %d: VERBINDUNG VERLOREN (%s)" % [number, _lost], 1)
		return
	if not _joined:
		if _elapsed > TIMEOUT_JOIN_SECONDS:
			_finish("BOT %d: Zeitüberschreitung beim Beitreten." % number, 1)
		return
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	if player == null:
		return
	if _elapsed - _join_time > run_seconds:
		_finish("BOT %d: FERTIG anfragen=%d ok=%d abgelehnt=%d chat_empfangen=%d gesehen_max=%d physik_spitze_ms=%.1f" % [
			number, _sent, _ok, _refused, _chat_received, _max_seen, _frame_ms_max], 0)
		return
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	if sync != null:
		_max_seen = maxi(_max_seen, sync.get_avatar_ids().size())
	_walk(player, delta)
	_since_action += delta
	if _since_action >= ACTION_SECONDS + _rng.randf() * 1.5:
		_since_action = 0.0
		_act(player, sync)


func _walk(player: Player, delta: float) -> void:
	if _goal == Vector3.ZERO or Vector2(player.global_position.x - _goal.x, player.global_position.z - _goal.z).length() < 1.0:
		var angle: float = _rng.randf() * TAU
		_goal = AREA_CENTER + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf() * AREA_RADIUS
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var flat := Vector3(_goal.x - player.global_position.x, 0.0, _goal.z - player.global_position.z)
	var next: Vector3 = player.global_position + flat.normalized() * minf(WALK_SPEED * delta, flat.length())
	if world != null:
		next = world.ground_position(next, 0.05)
	player.restore_transform(next, atan2(-flat.x, -flat.z))


func _act(player: Player, sync: PlayerSync) -> void:
	_sent += 1
	match _rng.randi_range(0, 5):
		0:
			var point: GatherPoint = _nearest_point(player.global_position)
			if point != null and point.global_position.distance_to(player.global_position) < 2.5:
				Client.gather(point)
			else:
				Client.chat("quick", "local", _rng.randi_range(0, GameData.chat.quick_phrases.size() - 1))
		1:
			Client.chat("quick", "local", _rng.randi_range(0, GameData.chat.quick_phrases.size() - 1))
		2:
			var emotes: Array = GameData.chat.emotes.keys()
			Client.chat("emote", "", emotes[_rng.randi_range(0, emotes.size() - 1)])
		3:
			Client.chat("text", "local", "Hallo von Bot %d" % number)
		4:
			var invite: Dictionary = Client.get_group().get("invite", {})
			if not invite.is_empty():
				Client.group("answer", [true])
			elif sync != null and not sync.get_avatar_ids().is_empty():
				var others: Array[int] = sync.get_avatar_ids()
				Client.group("invite", [others[_rng.randi_range(0, others.size() - 1)]])
			else:
				Client.chat("quick", "local", 0)
		5:
			if not Client.get_group().get("members", []).is_empty():
				Client.chat("quick", "group", 3)
			else:
				Client.chat("emote", "", "winken")


func _nearest_point(from: Vector3) -> GatherPoint:
	var best: GatherPoint = null
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		if point.is_available() and (best == null
				or point.global_position.distance_to(from) < best.global_position.distance_to(from)):
			best = point
	return best


func _finish(text: String, exit_code: int) -> void:
	print(text)
	set_physics_process(false)
	get_tree().quit(exit_code)
