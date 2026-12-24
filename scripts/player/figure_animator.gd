# Wählt die passende Bewegung einer Figur: stehen, gehen, rennen, springen.
#
# Das Skript schaut nur, wie schnell sich die Figur durch die Welt bewegt. Darum funktioniert es für die eigene
# Figur und für Mitspieler gleich, und der Server muss keine Animationen übertragen.
# Auf Wegen hebt es das Modell auf die gezeichnete Wegfläche, die etwas über dem begehbaren Boden liegt.
# Die Animationen kommen aus dem Blender-Modell (tools/blender/characters/make_char_scout_teen.py).
class_name FigureAnimator
extends Node

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const RUN: StringName = &"run"
const JUMP: StringName = &"jump"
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

var _player: AnimationPlayer
var _last_position: Vector3
var _velocity: Vector3 = Vector3.ZERO
var _path_checked_at: Vector3 = Vector3.INF
var _path_lift: float = 0.0

@onready var _figure: Node3D = get_parent() as Node3D


func _ready() -> void:
	_player = model.get_node("AnimationPlayer") as AnimationPlayer
	_player.play(IDLE)
	_last_position = _figure.global_position


func _physics_process(delta: float) -> void:
	var moved: Vector3 = _figure.global_position - _last_position
	_last_position = _figure.global_position
	_stand_on_path(delta)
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


## Spielt die Bewegung, die zu diesem Tempo passt. Gehen und Rennen laufen so schnell wie die Figur.
func update_animation(velocity: Vector3) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if absf(velocity.y) > jump_from:
		_play(JUMP, 1.0)
	elif speed < walk_from:
		_play(IDLE, 1.0)
	elif speed < run_from:
		_play(WALK, speed * _player.get_animation(WALK).length / walk_stride)
	else:
		_play(RUN, speed * _player.get_animation(RUN).length / run_stride)


func _play(animation: StringName, speed_scale: float) -> void:
	_player.speed_scale = speed_scale
	if get_current() != animation:
		_player.play(animation, blend_time)
