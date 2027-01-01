# Zeigt alles von den Streichen, was sich bewegt oder an Figuren hängt (E-174). Hängt in scenes/main/main.tscn, auf allen Programmen.
#
# Bewohner: Der Server lenkt einen unsichtbaren Körper (PrankResident) und meldet zehnmal pro Sekunde, wo er ist (_move). Zu sehen
#   ist überall eine gewöhnliche Dorffigur (Npc). Was er sagt, geht als Nummer übers Netz; jeder liest es in seiner Sprache.
# Scherze an Mitspielenden: PrankWear an der Figur, nach Client.get_prank_world().
# Ist man selbst der Übeltäter, schlagen die Trommeln (ChaseFeel), bis es ausgestanden ist.
class_name PrankWorld
extends Node3D

const GROUP: StringName = &"prank_world"
const RESIDENT: PackedScene = preload("res://scenes/pranks/prank_resident.tscn")
const FIGURE: PackedScene = preload("res://scenes/npc/npc.tscn")
const CHASE: ChaseConfig = preload("res://data/balancing/chase.tres")
const MOVES_PER_SECOND: float = 10.0
## Nur wer so nahe ist, bekommt die Bewegungen.
const SHOW_DISTANCE: float = 150.0
## So schnell gleitet die Figur bei Mitspielenden an die gemeldete Stelle. Weiter als SNAP springt sie.
const SMOOTHING: float = 12.0
const SNAP: float = 8.0
const SAY_SECONDS: float = 2.5
const MOVES: Dictionary[StringName, StringName] = {
	PrankResident.SPOTTED: FigureMoves.POINT, PrankResident.CAUGHT: FigureMoves.CLAP, PrankResident.LOST: FigureMoves.SHRUG,
	PrankResident.UNSEEN: FigureMoves.SHRUG, PrankResident.MASTER: FigureMoves.SHRUG, PrankResident.CLEAN: FigureMoves.SWEEP}

@export var player: Player
@export var player_sync: PlayerSync

var _last_number: int = 0
var _bodies: Dictionary[int, PrankResident] = {}  # nur auf dem Server
var _figures: Dictionary[int, Npc] = {}
# Nur bei Mitspielenden: Nummer → [Ort (WorldPosition), Blickrichtung]
var _targets: Dictionary[int, Array] = {}
var _wears: Dictionary[int, PrankWear] = {}
var _feel: ChaseFeel = null
var _move_in: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	WorldPosition.stay_at_zero(self)
	if Network.has_local_player():
		Client.prank_world_changed.connect(_show_wears)
		Client.pranks_changed.connect(_show_danger)
		player_sync.roster_changed.connect(_show_wears)
		_show_wears.call_deferred()


func config() -> PrankConfig:
	return GameData.pranks


# ------------------------------------------------------------------------------------------------------- Nur der Server

## Jemand kommt aus dieser Tür und sucht den Übeltäter (null = er ist schon weg).
func send_out(door: PrankDoor, culprit: Node3D) -> PrankResident:
	_last_number += 1
	var number: int = _last_number
	var body: PrankResident = RESIDENT.instantiate()
	body.name = "Bewohner%d" % number
	body.config = CHASE
	body.rules = config()
	body.world = GameWorld.of(self)
	body.culprit = culprit
	add_child(body)
	_bodies[number] = body
	var who: int = pick_resident(door.global_position, hash(String(Client.path_of(door))))
	_enter(number, who, WorldPosition.of(door.step_place()).pack(), door.yaw())
	if _has_guests():
		_enter.rpc(number, who, WorldPosition.of(door.step_place()).pack(), door.yaw())
	body.showed.connect(func(what: StringName) -> void: _show_for_all(number, what))
	body.tree_exiting.connect(_on_body_gone.bind(number))
	body.come_out(door.step_place(), door.yaw())
	return body


## Wer wohnt hier? Immer dieselbe Person, ausser sie steht gerade im Dorf. wish: irgendeine feste Zahl des Hauses.
func pick_resident(place: Vector3, wish: int) -> int:
	var people: Array[NpcData] = config().residents
	for step: int in people.size():
		var index: int = posmod(wish + step, people.size())
		if not _is_nearby(people[index].id, place):
			return index
	return posmod(wish, people.size())


func _is_nearby(npc_id: String, place: Vector3) -> bool:
	return get_tree().get_nodes_in_group(Npc.GROUP).any(func(npc: Npc) -> bool:
		return npc.data != null and npc.data.id == npc_id and npc.global_position.distance_to(place) < config().same_person_distance)


func _on_body_gone(number: int) -> void:
	_bodies.erase(number)
	_leave(number)
	if _has_guests():
		_leave.rpc(number)


func _show_for_all(number: int, what: StringName) -> void:
	var line: int = randi_range(0, 99)
	_show(number, what, line)
	if _has_guests():
		_show.rpc(number, what, line)


## Ein Geräusch an einer Stelle, für alle.
func play_for_all(sound: StringName, place: Vector3) -> void:
	Sounds.play_at(sound, place)
	if _has_guests():
		_play.rpc(sound, WorldPosition.of(place).pack())


func _has_guests() -> bool:
	return Network.is_online() and Network.is_server() and is_inside_tree()


func _physics_process(delta: float) -> void:
	if _bodies.is_empty():
		return
	for number: int in _bodies:
		if _figures.has(number):
			_put(_figures[number], _bodies[number].global_position, _bodies[number].get_yaw())
	_move_in -= delta
	if _move_in > 0.0 or not _has_guests():
		return
	_move_in = 1.0 / MOVES_PER_SECOND
	for number: int in _bodies:
		var body: PrankResident = _bodies[number]
		for peer_id: int in player_sync.get_joined_peers():
			var guest: Node3D = player_sync.get_avatar(peer_id)
			if guest != null and guest.global_position.distance_to(body.global_position) < SHOW_DISTANCE:
				_move.rpc_id(peer_id, number, WorldPosition.of(body.global_position).pack(), body.get_yaw())


# ------------------------------------------------------------------------------------------------------- Alle Programme

@rpc("authority", "call_remote", "reliable")
func _enter(number: int, who: int, place: PackedFloat64Array, yaw: float) -> void:
	var people: Array[NpcData] = config().residents
	var spot: WorldPosition = WorldPosition.from_list(place)
	if not Network.has_local_player() or _figures.has(number) or spot == null or who < 0 or who >= people.size():
		return
	var figure: Npc = FIGURE.instantiate()
	figure.data = people[who]
	figure.use_schedule = false
	figure.name = "Figur%d" % number
	figure.collision_layer = 0
	add_child(figure)
	figure.remove_from_group(Npc.GROUP)  # niemand, mit dem man sprechen oder eine Aufgabe lösen kann
	(figure.get_node(^"Interactable") as Interactable).enabled = false
	_figures[number] = figure
	_put(figure, spot.scene(), yaw)
	figure.reset_physics_interpolation()
	if Client.is_remote():
		figure.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # gleitet in _process
		_targets[number] = [spot, yaw]


@rpc("authority", "call_remote", "unreliable_ordered")
func _move(number: int, place: PackedFloat64Array, yaw: float) -> void:
	var spot: WorldPosition = WorldPosition.from_list(place)
	if _targets.has(number) and spot != null:
		_targets[number] = [spot, yaw]


@rpc("authority", "call_remote", "reliable")
func _show(number: int, what: StringName, line: int) -> void:
	if not _figures.has(number):
		return
	var figure: Npc = _figures[number]
	if what == PrankResident.COME_OUT:
		Sounds.play_at(&"door", figure.global_position + Vector3.UP)
	if MOVES.has(what):
		figure.perform(MOVES[what])
	var words: String = line_of(what, line)
	if not words.is_empty():
		figure.figure_text.say(tr(words), SAY_SECONDS)


@rpc("authority", "call_remote", "reliable")
func _play(sound: StringName, place: PackedFloat64Array) -> void:
	var spot: WorldPosition = WorldPosition.from_list(place)
	if spot != null:
		Sounds.play_at(sound, spot.scene())


@rpc("authority", "call_remote", "reliable")
func _leave(number: int) -> void:
	_targets.erase(number)
	if _figures.has(number):
		Sounds.play_at(&"door", _figures[number].global_position + Vector3.UP)
		_figures[number].queue_free()
		_figures.erase(number)


## Was jemand dazu sagt. number: irgendeine Zahl, daraus wird einer der Sätze.
func line_of(what: StringName, number: int) -> String:
	var lines: Array[String] = []
	match what:
		PrankResident.COME_OUT: lines = config().lines_come_out
		PrankResident.SPOTTED: lines = config().lines_spotted
		PrankResident.CAUGHT: lines = config().lines_caught
		PrankResident.LOST: lines = config().lines_lost
		PrankResident.UNSEEN, PrankResident.MASTER: lines = config().lines_unseen
	return lines[posmod(number, lines.size())] if not lines.is_empty() else ""


# Eine Npc geht nach +Z, der Körper nach −Z.
func _put(figure: Npc, place: Vector3, yaw: float) -> void:
	figure.global_position = place
	figure.rotation.y = yaw + PI


func _process(delta: float) -> void:
	var weight: float = 1.0 - exp(-SMOOTHING * delta)
	for number: int in _targets:
		var figure: Npc = _figures[number]
		var place: Vector3 = (_targets[number][0] as WorldPosition).scene()
		if figure.global_position.distance_to(place) < SNAP:
			place = figure.global_position.lerp(place, weight)
		_put(figure, place, lerp_angle(figure.rotation.y - PI, _targets[number][1], weight))


# ------------------------------------------------------------------------------------- Scherze an Figuren und Trommeln

func _show_wears() -> void:
	var worn: Dictionary = Client.get_prank_world().get("worn", {})
	for player_id: int in _wears.keys():
		if not worn.has(player_id) or not is_instance_valid(_wears[player_id]) or not _wears[player_id].shows(worn[player_id]):
			if is_instance_valid(_wears[player_id]):
				_wears[player_id].take_off()
			_wears.erase(player_id)
	for player_id: int in worn:
		var visual: PlayerVisual = _visual_of(player_id)
		if visual != null and not _wears.has(player_id):
			_wears[player_id] = PrankWear.put_on(visual, worn[player_id])


func _visual_of(player_id: int) -> PlayerVisual:
	if player_id == Client.my_id():
		return player.get_visual() if player != null else null
	var avatar: RemotePlayer = player_sync.get_avatar(player_id)
	return avatar.get_node_or_null(^"Visual") as PlayerVisual if avatar != null else null


func _show_danger() -> void:
	var danger: int = Client.get_pranks().get("danger", 0)
	if danger > 0 and _feel == null:
		_feel = ChaseFeel.new()
		_feel.name = "ChaseFeel"
		_feel.player = player
		add_child(_feel)
	elif danger <= 0 and _feel != null:
		_feel.queue_free()
		_feel = null
	if _feel != null:
		_feel.tension = danger
