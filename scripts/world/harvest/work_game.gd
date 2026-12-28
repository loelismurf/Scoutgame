# Arbeiten mit Beil und Säge (Kind von Player, E-128). Welches Werkzeug wie funktioniert, steht in ItemData.work_game:
#   swing (Beil)  Ein Balken fährt hin und her. «Benutzen» schlägt zu; im grünen Feld zählt der Schlag ganz, am Rand ein wenig.
#   saw (Säge)    Die Säge läuft von selbst. Beim Ziehen die Taste leicht drücken, beim Stossen loslassen – so sägt man wirklich:
#                 Die Zähne schneiden auf Zug, zurück gleitet das Blatt ohne Druck.
# Weggehen, ein Fenster öffnen oder lange nichts tun hört auf. Wie gut ein Schlag war (0–1), geht mit der Anfrage an den Server;
# der zählt ihn höchstens als einen guten. Werte: data/balancing/work_game.tres, Anzeige: WorkDisplay.
class_name WorkGame
extends Node

## Es gibt etwas Neues anzuzeigen (angefangen, zugeschlagen, aufgehört).
signal changed

enum Phase { OFF, AIM, BLOW, SAW }
## Wie der letzte Schlag oder Zug war.
enum Result { NONE, MISS, EDGE, GOOD }

const MOVE_LIMIT: float = 1.0

var phase: Phase = Phase.OFF
var step: HarvestStep
var tool: ItemData
var result: Result = Result.NONE
## Wo der Balken gerade steht (0 = links, 1 = rechts).
var marker: float = 0.0
## Mitte des Zielfelds.
var target: float = 0.5
## Säge: Zieht sie gerade (true) oder stösst sie?
var is_pulling: bool = true

var _player: Player
var _place: Vector3
var _strike: Callable
var _is_open: Callable
var _started_at: Vector3
var _time: float = 0.0
var _idle: float = 0.0
# Säge: Stelle im Zug beim letzten Bild, Zeit des Zugs und davon richtig gedrückt.
var _last_share: float = 0.0
var _stroke_seconds: float = 0.0
var _good_seconds: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	WorldPosition.follow(self)
	Events.menu_toggled.connect(func(is_open: bool) -> void:
		if is_open:
			stop())


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_place = WorldPosition.shifted(_place, by)
	_started_at = WorldPosition.shifted(_started_at, by)


func is_active() -> bool:
	return phase != Phase.OFF


## Fängt an. strike(quality, tool_id): ein Schlag sitzt; is_open(): Gibt es diese Arbeit noch?
func start(new_step: HarvestStep, new_tool: ItemData, place: Vector3, strike: Callable, is_open: Callable) -> void:
	step = new_step
	_place = place
	_strike = strike
	_is_open = is_open
	_started_at = _player.global_position
	result = Result.NONE
	_player.face(place)
	_take(new_tool)


func stop() -> void:
	if not is_active():
		return
	phase = Phase.OFF
	_player.set_work_speed(1.0)
	_player.stop_performing()
	changed.emit()


## Die Taste «Benutzen», während gearbeitet wird. Nur das Beil wartet darauf.
func press() -> void:
	_idle = 0.0
	if phase != Phase.AIM:
		return
	result = _judge()
	phase = Phase.BLOW
	_time = 0.0
	var quality: float = {Result.GOOD: 1.0, Result.EDGE: Accessibility.work_game().edge_quality}.get(result, 0.0)
	_player.strike(_move(), tool, _place, func() -> void:
		if quality > 0.0:
			_strike.call(quality, tool.id))
	changed.emit()


## Das andere Werkzeug aus dem Rucksack, das hier auch geht (null = keines).
func other_tool() -> ItemData:
	var state: PlayerState = Client.get_state()
	for candidate: ItemData in step.tools_in(state.inventory) if state != null and step != null else [] as Array[ItemData]:
		if candidate != tool and candidate.work_game != "none":
			return candidate
	return null


## Beil gegen Säge tauschen und umgekehrt (Taste switch_tool).
func switch_tool() -> void:
	if phase in [Phase.AIM, Phase.SAW] and other_tool() != null:
		_take(other_tool())


## Letztes gewähltes Werkzeug: Damit fängt der nächste Baum an.
func favourite() -> String:
	return tool.id if tool != null else ""


func _take(new_tool: ItemData) -> void:
	tool = new_tool
	_idle = 0.0
	if tool.work_game == "saw":
		phase = Phase.SAW
		_last_share = 0.0
		_stroke_seconds = 0.0
		_good_seconds = 0.0
		_player.set_work_speed(Accessibility.work_game().saw_speed)
	else:
		_player.set_work_speed(1.0)
		_aim()
	changed.emit()


func _aim() -> void:
	var config: WorkGameConfig = Accessibility.work_game()
	phase = Phase.AIM
	_time = 0.0
	target = randf_range(config.target_range.x, config.target_range.y)


func _move() -> StringName:
	return tool.standing_move if step.is_standing and not tool.standing_move.is_empty() else tool.work_move


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	_time += delta
	_idle += delta
	if _player.global_position.distance_to(_started_at) > MOVE_LIMIT or _player.is_swimming() or _player.wants_to_walk() \
			or _idle > Accessibility.work_game().idle_seconds or (phase != Phase.BLOW and not _is_open.call()):
		stop()
		return
	match phase:
		Phase.AIM:
			marker = pingpong(_time / Accessibility.work_game().sweep_seconds, 1.0)
			_player.keep_performing(FigureMoves.AXE_READY, tool)
		Phase.BLOW:
			if not _player.is_striking():
				_aim()
				changed.emit()
		Phase.SAW:
			_player.keep_performing(_move(), tool)
			_saw(delta)


func _judge() -> Result:
	var config: WorkGameConfig = Accessibility.work_game()
	var off: float = absf(marker - target)
	if off <= config.target_width * 0.5:
		return Result.GOOD
	return Result.EDGE if off <= config.target_width * 0.5 + config.edge_width else Result.MISS


# Ein Zug hin und her: Die erste Hälfte der Bewegung zieht, die zweite stösst. Am Ende zählt, wie lange richtig gedrückt war.
func _saw(delta: float) -> void:
	var share: float = _player.work_share(_move())
	if share <= 0.0 and _last_share <= 0.0:
		return  # die Figur setzt die Säge erst an
	var is_held: bool = Accessibility.is_held(&"interact")
	is_pulling = share < 0.5
	marker = share * 2.0 if is_pulling else 2.0 - share * 2.0
	_stroke_seconds += delta
	if is_held == is_pulling:
		_good_seconds += delta
	if is_held:
		_idle = 0.0
	if share >= _last_share:
		_last_share = share
		return
	_last_share = share
	var needed: Vector2 = Accessibility.work_game().saw_share
	var quality: float = clampf(inverse_lerp(needed.x, needed.y, _good_seconds / maxf(_stroke_seconds, 0.001)), 0.0, 1.0)
	_stroke_seconds = 0.0
	_good_seconds = 0.0
	result = Result.GOOD if quality >= 1.0 else Result.EDGE if quality > 0.0 else Result.MISS
	if quality > 0.0:
		_strike.call(quality, tool.id)
	changed.emit()
