# Fangtest (Schritt 0 von Konzept 13, E-173): gemeinsamer Ablauf beider Runden. Nur in der Testwelt, gestartet von TestWorld.run.
#
#   Countdown → Spiel → vorbei → «Nochmals» (again) oder Schluss (stop)
#
# Was im Spiel passiert, steht in den Unterklassen: HareRound (Kiwi rennt weg) und SmugglerRound (ein Zöllner rennt dir nach).
# Die Runde gehört zum Server: Sie lenkt die Figuren und entscheidet, wer wen erwischt. Die Testwelt läuft immer allein, darum
# wird noch nichts übers Netz geschickt. Anzeige (RoundDisplay), Fenster (RoundPanel) und Tempogefühl (ChaseFeel) lesen nur.
# Gespeichert wird nichts. Die Bestzeit gilt, bis man das Spiel schliesst.
class_name ChaseRound
extends Node3D

enum Phase { COUNTDOWN, PLAY, OVER }

const CONFIG: ChaseConfig = preload("res://data/balancing/chase.tres")
const FIGURE: PackedScene = preload("res://scenes/rounds/chase_figure.tscn")
## So weit ausserhalb des Spielfelds endet die Runde.
const LEAVE_MARGIN: float = 45.0
const SHOUT_SECONDS: float = 2.5
const AWAY: StringName = &"round"

## Die laufende Runde (null = keine).
static var current: ChaseRound = null
## Kennung der Runde → beste Zeit und Anzahl Starts, seit das Spiel offen ist.
static var best_times: Dictionary[String, float] = {}
static var starts: Dictionary[String, int] = {}

var data: RoundData
var config: ChaseConfig = CONFIG
var player: Player
var world: GameWorld
var opponent: ChaseFigure
var phase: Phase = Phase.COUNTDOWN
## Sekunden bis zum Start und Sekunden im Spiel.
var countdown: float = 0.0
var seconds: float = 0.0
## Wie ernst ist die Lage? 0 ruhig, 1 unruhig, 2 ernst. Davon hängen die Trommeln ab.
var tension: int = 0
var has_won: bool = false
## Hat diese Runde die Bestzeit verbessert?
var is_best: bool = false
## Kurzer Zuruf oben im Bild, z. B. «Erwischt!», und wie lange er noch steht.
var shout: String = ""
var shout_left: float = 0.0

# So schnell ist die eigene Figur gerade (gemessen wie beim Server: an ihren Orten, nicht an ihren Tasten).
var _player_speed: float = 0.0
var _last_place: Vector3
var _feel: ChaseFeel


## Beginnt eine Runde und beendet die vorherige.
static func begin(for_player: Player, round_data: RoundData) -> ChaseRound:
	stop_current()
	var chase: ChaseRound = HareRound.new() if round_data.kind == RoundData.Kind.HARE else SmugglerRound.new()
	chase.data = round_data
	chase.player = for_player
	current = chase
	for_player.get_parent().add_child(chase)
	return chase


static func stop_current() -> void:
	if current != null:
		current.stop()


func _ready() -> void:
	world = GameWorld.of(self)
	_show_usual_figure(false)
	opponent = FIGURE.instantiate()
	opponent.config = config
	opponent.world = world
	add_child(opponent)
	opponent.dress(data.opponent.display_name, data.opponent.look)
	_feel = ChaseFeel.new()
	_feel.name = "ChaseFeel"
	_feel.player = player
	add_child(_feel)
	_build()
	# Ist ein Fenster offen, wartet die Runde (in der Testwelt spielt man allein).
	Events.menu_toggled.connect(_on_menu_toggled)
	again()


# Auch wenn die ganze Welt zugeht (Spiel verlassen).
func _exit_tree() -> void:
	if current == self:
		_let_go()


## Von vorne, am gleichen Ort. Ein Knopf genügt.
func again() -> void:
	starts[data.id] = starts.get(data.id, 0) + 1
	phase = Phase.COUNTDOWN
	process_mode = Node.PROCESS_MODE_INHERIT
	countdown = config.countdown_seconds
	seconds = 0.0
	tension = 0
	shout_left = 0.0
	has_won = false
	is_best = false
	player.stamina = Stamina.new(config)
	player.waits_for_start = true
	var start: Vector3 = place_of(data.start)
	var middle: Vector3 = place_of(_first_look())
	Server.teleport_player(player.player_id, WorldPosition.of(start), atan2(start.x - middle.x, start.z - middle.z))
	_last_place = player.global_position
	_prepare()
	_note("Runde %d beginnt" % starts[data.id])


func stop() -> void:
	if current == self:
		_let_go()
	queue_free()


# Sofort, nicht erst beim Löschen: Sonst nähme die alte Runde der nächsten die Puste wieder weg.
func _let_go() -> void:
	current = null
	phase = Phase.OVER
	_show_usual_figure(true)
	if is_instance_valid(player):
		player.stamina = null
		player.waits_for_start = false


## Stelle im Tannental → Punkt der Szene auf dem Boden.
func place_of(spot: Vector2) -> Vector3:
	return world.ground_position(WorldPosition.scene_of(Vector3(spot.x, 0.0, spot.y)), 0.05)


func is_player_running() -> bool:
	return _player_speed > (player.config.walk_speed + player.config.sprint_speed) * 0.5


## Mit «Entspannt» sind Gegner langsamer.
func pace(speed: float) -> float:
	return speed * (config.relaxed_speed if Accessibility.relaxed else 1.0)


func _process(_delta: float) -> void:
	_feel.tension = tension
	_feel.is_heart_heard = is_heart_heard()


func _physics_process(delta: float) -> void:
	_measure_player(delta)
	if phase == Phase.COUNTDOWN:
		countdown -= delta
		if countdown <= 0.0:
			phase = Phase.PLAY
			player.waits_for_start = false
		return
	if phase == Phase.OVER:
		return
	if player.is_riding() or player.is_boating() or player.global_position.distance_to(place_of(data.center)) > data.radius + LEAVE_MARGIN:
		Events.message_requested.emit(data.display_name, "Runde beendet: Du bist weggegangen. Mit F10 kannst du neu beginnen.")
		stop()
		return
	seconds += delta
	shout_left -= delta
	_play(delta)
	if phase == Phase.PLAY and seconds >= data.time_limit:
		finish(false)


func finish(won: bool) -> void:
	phase = Phase.OVER
	has_won = won
	tension = 0
	opponent.halt()
	if won and seconds < best_times.get(data.id, INF):
		best_times[data.id] = seconds
		is_best = true
	Sounds.play(&"quest_done" if won else &"ui_refused")
	_note("%s nach %d s" % ["gewonnen" if won else "verloren", roundi(seconds)])


func call_out(text: String) -> void:
	shout = text
	shout_left = SHOUT_SECONDS


func distance_to_opponent() -> float:
	return player.global_position.distance_to(opponent.global_position)


## Das eigene Herz ist zu hören (Versteck).
func is_heart_heard() -> bool:
	return false


# ---------------------------------------------------------------------------------------------- Je nach Runde

## Dinge, die während der ganzen Runde stehen (Gebüsch, Ziel).
func _build() -> void:
	pass


## Alles an den Anfang stellen.
func _prepare() -> void:
	pass


## Ein Schritt im Spiel.
func _play(_delta: float) -> void:
	pass


## Dorthin schaut die eigene Figur am Anfang.
func _first_look() -> Vector2:
	return data.opponent_points[0]


## Zeile oben im Bild, z. B. «Eier 1 von 3».
func status_text() -> String:
	return ""


## Satz im Fenster nach der Runde.
func result_text() -> String:
	return ""


## Pfeile am Rand für alles, was man im Auge behalten muss: [Ort, Farbe].
func pointers() -> Array[Array]:
	return []


# ---------------------------------------------------------------------------------------------- Intern

# Ins Protokoll des Spieltests («-- --spieltest»): Beginnt jemand von sich aus eine zweite Runde?
func _note(text: String) -> void:
	var session := player.get_parent().get_node_or_null(^"PlaytestSession") as PlaytestSession
	if session != null:
		session.write("%s: %s" % [data.display_name, text])


func _measure_player(delta: float) -> void:
	var moved: Vector3 = player.global_position - _last_place
	_last_place = player.global_position
	_player_speed = lerpf(_player_speed, Vector2(moved.x, moved.z).length() / delta, 1.0 - exp(-10.0 * delta))


func _on_menu_toggled(is_open: bool) -> void:
	if phase != Phase.OVER:
		process_mode = Node.PROCESS_MODE_DISABLED if is_open else Node.PROCESS_MODE_INHERIT


# Steht dieselbe Figur sonst im Dorf (Kiwi), ist sie während der Runde nicht dort.
func _show_usual_figure(is_there: bool) -> void:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == data.opponent.id and not npc.is_companion():
			npc.set_away(AWAY, not is_there)
