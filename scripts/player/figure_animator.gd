# Wählt die passende Bewegung einer Figur: stehen, gehen, rennen, springen – oder eine Tätigkeit (perform).
#
# Das Skript schaut nur, wie schnell sich die Figur durch die Welt bewegt. Darum funktioniert es für die eigene
# Figur und für Mitspieler gleich, und der Server muss keine Animationen übertragen.
# Auf Wegen hebt es das Modell auf die gezeichnete Wegfläche, die etwas über dem begehbaren Boden liegt.
# Die Animationen kommen aus dem Blender-Modell (tools/blender/characters/, Bewegungen: tools/blender/lib/figure_moves.py).
class_name FigureAnimator
extends Node

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const RUN: StringName = &"run"
const JUMP: StringName = &"jump"
## Bricht nicht ab, wenn sich die Figur dabei bewegt.
const KEEPS_MOVING: Array[StringName] = [FigureMoves.CLIMB]
## Weiter als so viele Meter pro Schritt: Die Figur wurde versetzt (Laden, Zurücksetzen), nicht bewegt.
const TELEPORT_DISTANCE: float = 2.0
## So schnell folgt das gemessene Tempo dem echten (gleicht ruckelnde Netzwerk-Positionen aus).
const SMOOTHING: float = 12.0
## Erst nach so vielen Metern wird neu geschaut, ob die Figur auf einem Weg steht.
const PATH_CHECK_DISTANCE: float = 0.1

## Modell mit dem AnimationPlayer.
@export var model: Node3D
## Ab diesem Tempo (m/s) geht die Figur.
@export var walk_from: float = 0.3
## Ab diesem Tempo (m/s) rennt die Figur.
@export var run_from: float = 5.2
## Ab diesem senkrechten Tempo (m/s) springt oder fällt sie. Höher als beim Bergauf- und Treppengehen.
@export var jump_from: float = 3.0
## So viele Meter legt ein Schrittpaar der Animation zurück. Stimmt der Wert, rutschen die Füsse nicht.
@export var walk_stride: float = 1.9
@export var run_stride: float = 3.4
## Überblendung zwischen zwei Bewegungen in Sekunden.
@export var blend_time: float = 0.18

## Was die Figur tut, wenn sie steht (z. B. sitzen, kneten). Laut Tagesplan; sonst einfach stehen.
var rest_move: StringName = IDLE:
	set(value):
		rest_move = value
		if is_node_ready() and _tool == null:
			HandItem.give(model, _usual_item())
## Was sie immer in der Hand hat, wenn sie gerade kein Werkzeug braucht (null = nichts). Im Sitzen legt sie es weg.
var carried: ItemData = null

var _action: StringName = &""
var _action_left: float = 0.0
var _tool: ItemData = null
var _player: AnimationPlayer
var _last_position: Vector3
var _velocity: Vector3 = Vector3.ZERO
var _path_checked_at: Vector3 = Vector3.INF
var _path_lift: float = 0.0

@onready var _figure: Node3D = get_parent() as Node3D


func _ready() -> void:
	_player = model.get_node("AnimationPlayer") as AnimationPlayer
	_player.play(IDLE)
	HandItem.give(model, _usual_item())
	_last_position = _figure.global_position
	var steps := StepEffects.new()
	steps.name = "StepEffects"
	steps.figure = _figure
	steps.step_length = walk_stride * 0.5
	add_child(steps)


func _physics_process(delta: float) -> void:
	var moved: Vector3 = _figure.global_position - _last_position
	_last_position = _figure.global_position
	_stand_on_path(delta)
	if is_performing():
		_action_left -= delta
		if _action_left <= 0.0:
			stop_action()
	if moved.length() > TELEPORT_DISTANCE:
		_velocity = Vector3.ZERO
		return
	_velocity = _velocity.lerp(moved / delta, 1.0 - exp(-SMOOTHING * delta))
	update_animation(_velocity)


func _stand_on_path(delta: float) -> void:
	if _path_checked_at.distance_squared_to(_figure.global_position) > PATH_CHECK_DISTANCE * PATH_CHECK_DISTANCE:
		_path_checked_at = _figure.global_position
		var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
		_path_lift = world.path_lift_at(_figure.global_position) if world != null else 0.0
	model.position.y = lerpf(model.position.y, _path_lift, 1.0 - exp(-SMOOTHING * delta))


## Name der Animation, die gerade läuft.
func get_current() -> StringName:
	return StringName(_player.assigned_animation)


## Tätigkeit oder Geste (FigureMoves). tool: Gegenstand in der Hand. seconds: Dauer, 0 = einmal durchspielen.
## Wer dieselbe Tätigkeit noch macht, macht sie einfach weiter. Weggehen bricht ab.
func perform(move: StringName, tool: ItemData = null, seconds: float = 0.0) -> void:
	if not _player.has_animation(move):
		push_warning("FigureAnimator: Bewegung «%s» fehlt." % move)
		return
	var repeats: bool = _player.get_animation(move).loop_mode != Animation.LOOP_NONE
	if _action == move and not repeats and get_current() == move:
		_player.seek(0.0)
	_action = move
	_action_left = seconds if seconds > 0.0 else _player.get_animation(move).length
	if tool != _tool:
		_tool = tool
		HandItem.give(model, tool if tool != null else _usual_item())


func is_performing(move: StringName = &"") -> bool:
	return not _action.is_empty() and (move.is_empty() or _action == move)


## Restliche Sekunden der laufenden Tätigkeit.
func action_time_left() -> float:
	return _action_left if is_performing() else 0.0


func stop_action() -> void:
	_action = &""
	if _tool != null:
		_tool = null
		HandItem.give(model, _usual_item())


func _usual_item() -> ItemData:
	return null if rest_move in FigureMoves.SITTING else carried


## Spielt die Bewegung, die zu diesem Tempo passt. Gehen und Rennen laufen so schnell wie die Figur.
func update_animation(velocity: Vector3) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if is_performing():
		if speed < walk_from or _action in KEEPS_MOVING:
			_play(_action, 1.0)
			return
		stop_action()
	if absf(velocity.y) > jump_from:
		_play(JUMP, 1.0)
	elif speed < walk_from:
		_play(rest_move, 1.0)
	elif speed < run_from:
		_play(WALK, speed * _player.get_animation(WALK).length / walk_stride)
	else:
		_play(RUN, speed * _player.get_animation(RUN).length / run_stride)


func _play(animation: StringName, speed_scale: float) -> void:
	_player.speed_scale = speed_scale
	if get_current() != animation:
		_player.play(animation, blend_time)
