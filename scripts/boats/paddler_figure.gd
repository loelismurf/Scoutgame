# Setzt eine Figur ins Kanu: Hüfte auf den Sitz, Füsse auf den Boden, Hände ans Paddel. Hängt unter «Visual» der Figur.
# Gleich für die eigene Figur und für Mitspieler. Wie schnell gepaddelt wird, folgt aus Fahrt und Drehung des Kanus.
class_name PaddlerFigure
extends Node3D

const PADDLE: PackedScene = preload("res://assets/models/props/paddle.glb")
const HIP_BONE: String = "Hips"
## Länge vom Blatt zum Griff und wo die untere Hand greift (vom Blatt aus, Meter).
const GRIP: float = 1.32
const LOWER_HAND: float = 0.68
## Ein Paddelschlag dauert so lange (Sekunden); davon ist das Blatt so lange im Wasser (Anteil).
const STROKE_SECONDS: float = 1.5
const PULL_SHARE: float = 0.55
## Allein wechselt man nach so vielen Schlägen die Seite.
const STROKES_PER_SIDE: int = 5
const MOVING: float = 0.25

var visual: PlayerVisual

var _canoe: Canoe
var _index: int = 0
var _model: Node3D
var _animator: FigureAnimator
var _pose: RiderPose
var _paddle: Node3D
var _phase: float = 0.0
var _effort: float = 0.0
var _side: float = 1.0
var _wanted_side: float = 1.0
var _strokes: int = 0


static func seat(figure: PlayerVisual, canoe: Canoe, index: int) -> PaddlerFigure:
	var paddler := PaddlerFigure.new()
	paddler.name = "PaddlerFigure"
	paddler.visual = figure
	paddler._canoe = canoe
	paddler._index = index
	paddler._phase = index * 0.04
	figure.add_child(paddler)
	paddler._sit_down()
	return paddler


func _sit_down() -> void:
	process_physics_priority = 20  # nach dem Kanu
	_model = visual.get_node(^"Model") as Node3D
	_animator = visual.get_node(^"Animator") as FigureAnimator
	_animator.is_riding = true
	_pose = RiderPose.new()
	_pose.name = "PaddlePose"
	_skeleton().add_child(_pose)
	_paddle = PADDLE.instantiate()
	for body: Node in _paddle.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = 0
	add_child(_paddle)
	_wanted_side = 1.0 if _index == 0 else -1.0
	_side = _wanted_side
	_place(0.0)


func leave() -> void:
	if not is_instance_valid(visual):
		return
	_animator.is_riding = false
	_model.transform = Transform3D.IDENTITY
	_model.reset_physics_interpolation()
	_pose.queue_free()
	visual.remove_child(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if is_instance_valid(_canoe) and _canoe.is_inside_tree():
		_place(delta)


func _place(delta: float) -> void:
	var is_busy: bool = absf(_canoe.speed) > MOVING or absf(_canoe.turning) > 0.12
	_effort = lerpf(_effort, 1.0 if is_busy else 0.0, 1.0 - exp(-4.0 * delta))
	var before: float = _phase
	if _effort > 0.05:
		_phase = fposmod(_phase + delta / STROKE_SECONDS * (-1.0 if _canoe.speed < -MOVING else 1.0), 1.0)
	if before < 0.05 and _phase >= 0.05 and _effort > 0.5:
		Sounds.play_at(&"swim", _canoe.global_position)
		_change_side()
	_side = move_toward(_side, _wanted_side, delta * 3.0)
	var hull: Transform3D = _canoe.hull_transform()
	var hips: Vector3 = _skeleton().get_bone_global_rest(_skeleton().find_bone(HIP_BONE)).origin
	var seat_place: Vector3 = Canoe.SEATS[_index]
	var place := Transform3D(Basis.IDENTITY, seat_place - hips)
	_model.global_transform = hull * place
	var pull: float = clampf(_phase / PULL_SHARE, 0.0, 1.0)
	var back: float = pull if _phase < PULL_SHARE else 1.0 - (_phase - PULL_SHARE) / (1.0 - PULL_SHARE)
	var lift: float = 0.0 if _phase < PULL_SHARE else sin(PI * (_phase - PULL_SHARE) / (1.0 - PULL_SHARE))
	# Alles im Raum des Kanus: Blatt aussen im Wasser, Griff vor der Brust.
	var blade := Vector3(_side * 0.66, lerpf(0.12, -0.26 + 0.34 * lift, _effort), seat_place.z + lerpf(-0.45, lerpf(-0.95, -0.10, back), _effort))
	var grip := Vector3(_side * 0.10, 0.98, seat_place.z + lerpf(-0.36, lerpf(-0.48, -0.30, back), _effort))
	var direction: Vector3 = (blade - grip).normalized()
	var foot: Vector3 = grip + direction * GRIP
	var up: Vector3 = -direction
	var side_axis: Vector3 = up.cross(Vector3.FORWARD).normalized()
	_paddle.global_transform = hull * Transform3D(Basis(side_axis, up, side_axis.cross(up)), foot)
	_pose.lean = lerpf(0.05, lerpf(0.24, 0.02, back), _effort)
	var lower: Vector3 = foot + up * LOWER_HAND
	var outer: int = 1 if _side > 0.0 else 0
	_pose.hands[outer] = lower - place.origin
	_pose.hands[1 - outer] = grip - place.origin
	for index: int in 2:
		_pose.feet[index] = Vector3((-0.13 if index == 0 else 0.13), 0.12, seat_place.z - 0.62) - place.origin


# Zu zweit paddelt jede Person auf ihrer Seite. Allein wechselt man ab, in der Kurve bleibt das Paddel aussen.
func _change_side() -> void:
	if _canoe.has_two():
		_wanted_side = 1.0 if _index == 0 else -1.0
		return
	_strokes += 1
	if absf(_canoe.turning) > 0.2:
		_wanted_side = signf(_canoe.turning)
		_strokes = 0
	elif _strokes >= STROKES_PER_SIDE:
		_wanted_side = -_wanted_side
		_strokes = 0


func _skeleton() -> Skeleton3D:
	return visual.get_node(PlayerVisual.SKELETON_PATH) as Skeleton3D
