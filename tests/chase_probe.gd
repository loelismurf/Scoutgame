# Misst, wie schwer der Fangtest ist (E-173): Bots spielen beide Runden mehrmals im Zeitraffer, jeder auf seine Art.
# So sieht man nach einer Änderung in data/balancing/chase.tres sofort, ob blindes Rennen verliert und überlegtes Spielen gewinnt.
#
#   godot --headless --fixed-fps 60 --path . res://tests/chase_probe.tscn -- --runden=6 [--nur=hase] [--bot=schlau] [--saat=1] [--genau]
#   Werte ausprobieren, ohne die Datei zu ändern: --werte=notice_seconds:0.8,sight_distance:26
#
# Die erste Runde des Zöllners beginnt immer gleich; erst ab der zweiten wechselt sein Startpunkt.
# Ein Bot ist kein Mensch: Die Zahlen taugen zum Vergleichen, nicht als Beweis, dass es Spass macht.
extends Node

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")
const BOTS: Dictionary[String, Array] = {"hase": ["blind", "schlau"], "zoellner": ["rennt", "geht", "schleicht"]}
const DT: float = 1.0 / 60.0
const BLOCKED_SPEED: float = 1.0
const DETOUR_SECONDS: float = 0.7

var _main: Node
var _player: Player
var _rounds: int = 6
var _only: String = ""
var _only_bot: String = ""
# Mit --genau: jede Änderung der Laternen mit Zeit und Orten ausgeben.
var _tells: bool = false
var _last_lanterns: int = 0
# Umweg um ein Hindernis: wie lange schon blockiert, wie lange noch schräg und in welche Richtung.
var _blocked_for: float = 0.0
var _detour_left: float = 0.0
var _detour_turn: float = 0.0
# Der Weg des schleichenden Bots: von Versteck zu Versteck.
var _stops: Array[Vector3] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--runden="):
			_rounds = int(arg.trim_prefix("--runden="))
		elif arg.begins_with("--nur="):
			_only = arg.trim_prefix("--nur=")
		elif arg.begins_with("--bot="):
			_only_bot = arg.trim_prefix("--bot=")
		elif arg.begins_with("--werte="):
			for pair: String in arg.trim_prefix("--werte=").split(","):
				assert(pair.get_slice(":", 0) in ChaseRound.CONFIG, "Diesen Wert gibt es nicht: " + pair)
				ChaseRound.CONFIG.set(pair.get_slice(":", 0), float(pair.get_slice(":", 1)))
		elif arg == "--genau":
			_tells = true
		elif arg.begins_with("--saat="):
			seed(int(arg.trim_prefix("--saat=")))
	_run.call_deferred()


func _run() -> void:
	TestWorld.start()
	_main = MAIN.instantiate()
	add_child(_main)
	for frame: int in 30:
		await get_tree().physics_frame
	_player = _main.get_node("Player") as Player
	for setup_id: String in BOTS:
		if not _only.is_empty() and setup_id != _only:
			continue
		for bot: String in BOTS[setup_id]:
			if _only_bot.is_empty() or bot == _only_bot:
				await _measure(setup_id, bot)
	TestWorld.stop()
	get_tree().quit()


func _measure(setup_id: String, bot: String) -> void:
	var wins: int = 0
	var times: Array[String] = []
	var scores: Array[int] = []
	var stuck: float = 0.0
	var played: float = 0.0
	TestWorld.run(_player, TestWorld.get_setup(setup_id))
	for index: int in _rounds:
		if index > 0:
			ChaseRound.current.again()
		var chase: ChaseRound = ChaseRound.current
		_stops.clear()
		var was: Vector3 = chase.opponent.global_position
		while is_instance_valid(chase) and ChaseRound.current == chase and chase.phase != ChaseRound.Phase.OVER:
			_steer(chase, bot)
			await get_tree().physics_frame
			if not is_instance_valid(chase) or chase.phase != ChaseRound.Phase.PLAY:
				continue
			played += DT
			if chase.opponent._speed > 0.0 and chase.opponent.global_position.distance_to(was) < chase.opponent._speed * DT * 0.25:
				stuck += DT
			was = chase.opponent.global_position
			if _tells and chase is SmugglerRound:
				_tell(chase as SmugglerRound)
		_release()
		if not is_instance_valid(chase) or ChaseRound.current != chase:
			times.append("abgebrochen")
			TestWorld.run(_player, TestWorld.get_setup(setup_id))
			continue
		wins += int(chase.has_won)
		times.append(("+" if chase.has_won else "-") + RoundDisplay.time_text(chase.seconds))
		scores.append((chase as HareRound).eggs if chase is HareRound else (chase as SmugglerRound).bands)
	print("%s / %s: %d von %d gewonnen, Zeiten %s, %s %s, Gegner hängt %.1f %% der Zeit" % [setup_id, bot, wins, _rounds, times,
		"Eier" if setup_id == "hase" else "Bändeli übrig", scores, 100.0 * stuck / maxf(played, 0.01)])


func _tell(chase: SmugglerRound) -> void:
	if chase.lanterns == _last_lanterns and fmod(chase.seconds, 30.0) > DT:
		return
	_last_lanterns = chase.lanterns
	var me: WorldPosition = WorldPosition.of(_player.global_position)
	var him: WorldPosition = WorldPosition.of(chase.opponent.global_position)
	print("  %s Laternen %d, ich (%d, %d), Zöllner (%d, %d), Bändeli %d, versteckt %s, Bündel %s" % [RoundDisplay.time_text(chase.seconds), chase.lanterns,
		roundi(me.x), roundi(me.z), roundi(him.x), roundi(him.z), chase.bands, chase.is_hidden,
		"dabei" if chase.has_bundle else "liegt"])


func _steer(chase: ChaseRound, bot: String) -> void:
	match bot:
		"blind":
			_go(chase.opponent.global_position, true)
		"schlau":
			_hunt(chase as HareRound)
		"rennt":
			_go(_goal(chase as SmugglerRound), true)
		"geht":
			_go(_goal(chase as SmugglerRound), false)
		"schleicht":
			_sneak(chase as SmugglerRound)


# Anschleichen, solange Kiwi steht. Rennt Kiwi, dorthin laufen, wo Kiwi gleich ist, und erst sprinten, wenn es sich lohnt.
func _hunt(chase: HareRound) -> void:
	var hare: ChaseFigure = chase.opponent
	var distance: float = chase.distance_to_opponent()
	if chase.is_resting:
		_go(hare.global_position, distance > 16.0 and _player.stamina.share > 0.9)
		return
	var ahead: float = clampf(distance / _player.config.sprint_speed, 0.0, 1.5)
	_go(hare.global_position + hare.velocity * ahead, distance < 11.0 or _player.stamina.share > 0.8)


# Von Gebüsch zu Gebüsch, warten bis es ruhig ist. Rennt er einem nach, weglaufen; liegt das Bündel irgendwo, es später holen.
func _sneak(chase: SmugglerRound) -> void:
	if _stops.is_empty():
		for spot: Vector2 in chase.data.bushes:
			_stops.append(chase.place_of(spot))
		_stops.append(chase.place_of(chase.data.goal))
	var officer: Vector3 = chase.opponent.global_position
	if chase.lanterns == 2 or chase._pause_left > 0.0:
		_go(_escape(chase), chase.distance_to_opponent() < 25.0)
		return
	if not chase.has_bundle and officer.distance_to(chase._bundle.global_position) > 14.0:
		_go(chase._bundle.global_position, false)
		return
	# Nach einer Flucht zurück zum nächsten Gebüsch.
	var next: Vector3 = _stops[0]
	var is_there: bool = Vector2(next.x - _player.global_position.x, next.z - _player.global_position.z).length() < 0.8
	var is_calm: bool = chase.lanterns == 0 and chase.has_bundle \
		and (chase.distance_to_opponent() > 34.0 or chase.opponent.facing().dot(_player.global_position - officer) < 0.0)
	if is_there and is_calm and _stops.size() > 1:
		_stops.remove_at(0)
	if is_there and _stops.size() > 1:
		_release()
	else:
		_go(next, false)


# Hinter den Heuballen oder das Gebüsch, das man deutlich vor dem Zöllner erreicht; dort ist er ausser Sicht.
func _escape(chase: SmugglerRound) -> Vector3:
	var officer: Vector3 = chase.opponent.global_position
	var best: Vector3 = _player.global_position
	var best_lead: float = -INF
	for spot: Vector2 in chase.data.bales + chase.data.bushes:
		var place: Vector3 = chase.place_of(spot)
		var behind: Vector3 = place + (place - officer).normalized() * 2.5
		var lead: float = behind.distance_to(officer) - behind.distance_to(_player.global_position)
		if behind.distance_to(_player.global_position) > 3.0 and lead > best_lead:
			best_lead = lead
			best = behind
	return best


# Liegt das Bündel irgendwo, zuerst dorthin.
func _goal(chase: SmugglerRound) -> Vector3:
	return chase.place_of(chase.data.goal) if chase.has_bundle else chase._bundle.global_position


# Geradeaus zum Ort. Kommt der Bot nicht vom Fleck, geht er wie ein Mensch eine Weile schräg am Hindernis vorbei.
func _go(place: Vector3, runs: bool) -> void:
	var way: Vector3 = place - _player.global_position
	_detour_left -= DT
	var is_blocked: bool = way.length() > 1.0 and _player.get_real_velocity().length() < BLOCKED_SPEED
	_blocked_for = _blocked_for + DT if is_blocked else 0.0
	if _blocked_for > 0.3 and _detour_left <= 0.0:
		_detour_left = DETOUR_SECONDS
		_detour_turn = PI * 0.45 * (1.0 if randf() < 0.5 else -1.0)
	_player.get_camera_rig()._yaw = atan2(-way.x, -way.z) + (_detour_turn if _detour_left > 0.0 else 0.0)
	Input.action_press(&"move_forward")
	if runs:
		Input.action_press(&"sprint")
	else:
		Input.action_release(&"sprint")


func _release() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
