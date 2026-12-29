# Der «Probe-Spieler» (siehe client_probe.gd). Ablauf:
#   0. vor dem Beitreten: an den eigenen Landschaftsdateien drehen (nur im Speicher), als hätte dieser Rechner einen anderen Stand
#   1. warten, bis der Server Rucksack und Welt geschickt hat; das Land muss trotzdem genau das des Servers sein (Landbuch)
#   2. zum nächsten vollen Brennnessel-Busch «laufen» (in kleinen, plausiblen Schritten)
#   3. sammeln → Server muss zustimmen, Fasern landen im Rucksack (Kopie vom Server)
#   4. den nächsten Stein der Landschaft abklopfen → Server zählt die Schläge, der Stein verschwindet auch hier
#   5. schummeln: Sammel-Anfrage mit erfundener Position weit weg → Server muss ablehnen
# Ausgaben mit «PROBE:» prüft two_instances.ps1.
extends Node

const TIMEOUT_SECONDS: float = 25.0
## Meter pro Physikbild beim Laufen (~15 m/s – je Positionsmeldung unter der erlaubten Strecke).
const STEP: float = 0.25
const CHEAT_POINT: NodePath = ^"World/GatherPoints/Steine1"
const CHEAT_POSITION := Vector3(19, 0.1, -17)

var _phase: String = "warten"
var _elapsed: float = 0.0
var _phase_time: float = 0.0
var _state_received: bool = false
var _point: GatherPoint = null
var _fibers_before: int = 0
var _rock: HarvestSpot = null
var _own_world: WorldData = null  # die geänderten Dateien; solange sie jemand festhält, bekommt sie auch das Spiel
var _real_world: WorldData = null  # so, wie sie wirklich sind und wie sie auch der Server hat


func _ready() -> void:
	Client.inventory_changed.connect(func() -> void: _state_received = true)
	Client.request_finished.connect(_on_request_finished)


## Andere Gegenden, andere Dörfer: So sähe das Land hier ohne den Server aus.
func change_own_land() -> void:
	_own_world = load(GameVersion.WORLD)
	_real_world = _own_world.duplicate()
	_real_world.wildland = _own_world.wildland.duplicate()
	_own_world.wildland.regions = _own_world.wildland.regions.slice(3)
	_own_world.wildland.cell_size = 700.0


func _check_land(world: GameWorld) -> void:
	var land := LandKey.new(world.streamer.land.seed, world.streamer.land.layout)
	var on_server := WildPlanner.new(_real_world, land)
	var from_own_files := WildPlanner.new(_own_world, land)
	var here: WildPlanner = world.streamer.sampler.planner
	var differs: bool = false
	for step: int in 60:
		var x: float = 500.0 + step * 900.0
		if here.base_height(x, x * 0.5) != on_server.base_height(x, x * 0.5):
			print("PROBE: FEHLER – Das Land ist bei %d m anders als auf dem Server." % x)
			return
		differs = differs or from_own_files.base_height(x, x * 0.5) != on_server.base_height(x, x * 0.5)
	var village: Vector2i = Vector2i(3, 3)
	if differs and here.config.cell_size == on_server.config.cell_size and (here.village_in(village) == null) == (on_server.village_in(village) == null):
		print("PROBE: Land wie auf dem Server.")


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_phase_time += delta
	if _elapsed > TIMEOUT_SECONDS:
		_finish("PROBE: Zeitüberschreitung in Phase «%s»." % _phase, 1)
		return
	if _phase != "warten" and not Client.is_remote():
		_finish("PROBE: Verbindung verloren in Phase «%s»." % _phase, 1)
		return
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	match _phase:
		"warten":
			if _state_received and _phase_time > 1.0 and player != null:
				# Neue Gäste kommen am Bahnhof an. Die Probe beginnt vor dem Pfadiheim, dort ist alles in der Nähe
				# (der Server erlaubt den Sprung an diesen Platz immer, siehe PlayerSync.accept_position).
				var world := get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
				_check_land(world)
				player.restore_transform(world.ground_position(Vector3(0.0, 0.0, 8.0), 0.1), 0.0)
				_point = _find_full_nettle(player.global_position)
				_fibers_before = Client.get_state().inventory.count("fasern")
				_set_phase("laufen" if _point != null else "schummeln")
		"laufen":
			var goal: Vector3 = _point.global_position \
				+ (player.global_position - _point.global_position).normalized() * 1.5
			goal.y = _point.global_position.y + 0.1
			var next: Vector3 = player.global_position.move_toward(goal, STEP)
			player.restore_transform(next, player.get_yaw())
			if next.distance_to(goal) < 0.05 and _phase_time > 0.3:
				_set_phase("sammeln")
				Client.gather(_point)
		"zaehlen":
			if _phase_time > 0.6:
				var fibers: int = Client.get_state().inventory.count("fasern")
				print("PROBE: Ehrlich gesammelt – Fasern %d → %d." % [_fibers_before, fibers])
				_rock = _find_rock(player.global_position)
				_set_phase("zum_stein" if _rock != null else "schummeln")
		"zum_stein":
			var beside: Vector3 = _rock.transform.origin + Vector3(1.0, 0.1, 0.0)
			player.restore_transform(player.global_position.move_toward(beside, STEP), player.get_yaw())
			if player.global_position.distance_to(beside) < 0.1:
				_set_phase("abklopfen")
		"abklopfen":
			if Server.harvest_field().phase_of(_rock.id) != HarvestField.Phase.STANDING:
				_set_phase("steine_zaehlen")
			elif _phase_time > GameData.rules.hit_interval_seconds:
				_phase_time = 0.0
				Client.harvest(_rock.id)
		"steine_zaehlen":
			if _phase_time > 0.6:
				print("PROBE: Stein abgeklopft – Steine: %d." % Client.get_state().inventory.count("stein"))
				_set_phase("schummeln")
		"schummeln":
			_set_phase("schummeln_wartet")
			Client._rpc_gather.rpc_id(1, CHEAT_POINT, 1.0, "", WorldPosition.of(CHEAT_POSITION).pack())


func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action != &"gather":
		return
	if _phase == "sammeln":
		if ok:
			_set_phase("zaehlen")
		else:
			_finish("PROBE: Ehrliches Sammeln wurde abgelehnt.", 1)
	elif _phase == "schummeln_wartet":
		if ok:
			_finish("PROBE: FEHLER – Schummeln wurde angenommen!", 1)
		else:
			print("PROBE: Schummeln abgewiesen (Stein: %d)." % Client.get_state().inventory.count("stein"))
			_finish("PROBE: FERTIG", 0)


func _find_rock(from: Vector3) -> HarvestSpot:
	var best: HarvestSpot = null
	for spot: HarvestSpot in Server.harvest_field().spots_near(from, 60.0):
		if spot.data.id == "feldstein" and (best == null
				or spot.transform.origin.distance_to(from) < best.transform.origin.distance_to(from)):
			best = spot
	return best


func _find_full_nettle(from: Vector3) -> GatherPoint:
	var best: GatherPoint = null
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		if point.source.id == "brennnesseln" and point.is_available() and (best == null
				or point.global_position.distance_to(from) < best.global_position.distance_to(from)):
			best = point
	return best


func _set_phase(phase: String) -> void:
	_phase = phase
	_phase_time = 0.0


func _finish(text: String, exit_code: int) -> void:
	print(text)
	set_physics_process(false)
	get_tree().quit(exit_code)
