# Eine Figur, die in einer Runde rennt: Sie läuft weg (Kiwi) oder jemandem nach (Zöllner). Der Server lenkt sie.
#
# Die Runde sagt nur, was sie will: run() mit einem Wunsch pro Richtung, run_to() zu einem Ort, halt(). Den Weg um Hindernisse
# sucht ChaseSteering, mehrmals pro Sekunde. Kommt sie kaum vom Fleck, geht sie kurz zur Seite und versucht es neu.
# Aussehen und Bewegungen sind dieselben wie bei Mitspielern. Werte: data/balancing/chase.tres, Gruppe «Laufende Figuren».
# Der Körper allein (ohne «Visual») geht auch: So rennen die Bewohner bei den Streichen, zu sehen ist dann eine Npc (PrankWorld).
class_name ChaseFigure
extends CharacterBody3D

## Näher muss sie einem Ort nicht kommen.
const ARRIVED: float = 0.8
## Langsamer als dieser Anteil ihres Tempos heisst: Sie hängt fest.
const STUCK_SHARE: float = 0.25
const TURN_SPEED: float = 12.0
## Steckt sie so tief im Boden, wird sie daraufgesetzt.
const SUNK: float = 0.3
## Augenhöhe, und so hoch ist der Bauch: Sieht sie eines von beiden, sieht sie jemanden.
const EYES: float = 1.55
const BELLY: float = 0.8
## So nahe merkt sie jemanden auch hinter sich.
const FEELS_BEHIND: float = 2.0

var config: ChaseConfig
var world: GameWorld

var _speed: float = 0.0
var _reach: float = 0.0
var _wanted: Vector3 = Vector3.ZERO
var _wish: Callable = Callable()
var _heading: Vector3 = Vector3.ZERO
var _decide_in: float = 0.0
var _slow_for: float = 0.0
var _sidestep_left: float = 0.0
var _sidestep: Vector3 = Vector3.ZERO
var _side: float = 1.0
var _look_yaw: float = 0.0
var _yaw: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _visual: PlayerVisual = get_node_or_null(^"Visual")
@onready var _animator: FigureAnimator = get_node_or_null(^"Visual/Animator")
@onready var _figure_text: FigureText = get_node_or_null(^"Visual/FigureText")


## Name und Aussehen (aus einer NpcData oder eigens für die Runde). Erst aufrufen, wenn die Figur in der Welt ist.
func dress(title: String, look: CharacterLook) -> void:
	_figure_text.title = title
	_visual.look = look


func place_at(place: Vector3, yaw: float) -> void:
	halt()
	global_position = world.ground_position(place, 0.05)
	velocity = Vector3.ZERO
	_look_yaw = yaw
	_turn(yaw)
	reset_physics_interpolation()


## Rennen. wanted: am liebsten dorthin. wish: func(direction) -> float bewertet jede Richtung (−1 bis 1).
func run(speed: float, wanted: Vector3, wish: Callable, reach: float = config.look_ahead) -> void:
	_speed = speed
	_wanted = wanted
	_wish = wish
	_reach = reach


## Zu einem Ort rennen. Antwort: Ist sie dort?
func run_to(place: Vector3, speed: float) -> bool:
	var way := Vector3(place.x - global_position.x, 0.0, place.z - global_position.z)
	if way.length() < ARRIVED:
		halt()
		return true
	var direction: Vector3 = way.normalized()
	# Was hinter dem Ziel steht, ist kein Hindernis.
	run(speed, direction, func(other: Vector3) -> float: return direction.dot(other), minf(way.length(), config.look_ahead))
	return false


func halt() -> void:
	_speed = 0.0
	_slow_for = 0.0
	_sidestep_left = 0.0


## Dreht sich im Stehen zu diesem Ort.
func look_to(place: Vector3) -> void:
	_look_yaw = atan2(global_position.x - place.x, global_position.z - place.z)


## Dreht sich im Stehen um diesen Winkel weiter (Bogenmass).
func look_around(angle: float) -> void:
	_look_yaw = wrapf(_look_yaw + angle, -PI, PI)


func facing() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _yaw)


## Blickrichtung als Winkel (0 = nach −Z).
func get_yaw() -> float:
	return _yaw


## Sieht sie jemanden, der dort steht (Füsse)? So weit, mit diesem halben Blickwinkel, und nur, wenn nichts dazwischen ist.
func can_see(place: Vector3, reach: float, half_angle: float) -> bool:
	var way: Vector3 = place - global_position
	if way.length() > reach:
		return false
	if way.length() > FEELS_BEHIND and rad_to_deg(facing().angle_to(way.normalized())) > half_angle:
		return false
	for height: float in [EYES, BELLY]:
		var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * EYES, place + Vector3.UP * height, ChaseSteering.WORLD_LAYER)
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


func _turn(yaw: float) -> void:
	_yaw = yaw
	if _visual != null:
		_visual.rotation.y = yaw


func say(words: String, seconds: float = 2.0) -> void:
	_figure_text.say(words, seconds)


func perform(move: StringName, seconds: float = 0.0) -> void:
	_animator.perform(move, null, seconds)


func _physics_process(delta: float) -> void:
	if config == null or world == null:
		return
	_decide(delta)
	var target: Vector3 = _heading * _speed
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(target, config.acceleration * delta)
	velocity = Vector3(flat.x, velocity.y - _gravity * delta, flat.z)
	move_and_slide()
	_stay_on_ground()
	_watch_stuck(delta)
	if _speed > 0.0 and _heading != Vector3.ZERO:
		_look_yaw = atan2(-_heading.x, -_heading.z)
	_turn(lerp_angle(_yaw, _look_yaw, 1.0 - exp(-TURN_SPEED * delta)))


func _decide(delta: float) -> void:
	if _speed <= 0.0:
		_heading = Vector3.ZERO
		return
	_decide_in -= delta
	_sidestep_left -= delta
	if _decide_in > 0.0:
		return
	_decide_in = 1.0 / config.decisions_per_second
	var wanted: Vector3 = _wanted
	var wish: Callable = _wish
	if _sidestep_left > 0.0:
		wanted = _sidestep
		wish = func(direction: Vector3) -> float: return _sidestep.dot(direction)
	_heading = ChaseSteering.choose(wanted, _heading, wish,
		func(direction: Vector3) -> float: return ChaseSteering.free_share(self, world, config, direction, _reach))


# Hängt sie fest, geht sie abwechselnd links und rechts zur Seite.
func _watch_stuck(delta: float) -> void:
	var is_slow: bool = _speed > 0.0 and Vector2(get_real_velocity().x, get_real_velocity().z).length() < _speed * STUCK_SHARE
	_slow_for = _slow_for + delta if is_slow else 0.0
	if _slow_for > config.stuck_seconds:
		_slow_for = 0.0
		_side = -_side
		_sidestep = _wanted.normalized().rotated(Vector3.UP, _side * deg_to_rad(110.0))
		_sidestep_left = config.sidestep_seconds
		_decide_in = 0.0


func _stay_on_ground() -> void:
	var ground: float = world.ground_position(global_position).y
	if global_position.y < ground - SUNK:
		global_position.y = ground + 0.05
		velocity.y = 0.0
