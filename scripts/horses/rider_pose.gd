# Haltung im Sattel: Beine um das Pferd, Füsse in den Steigbügeln, Hände an den Zügeln, Oberkörper je nach Gangart.
# Läuft nach der Animation der Figur. Wohin Füsse und Hände gehören, sagt RiderFigure in jedem Bild neu.
class_name RiderPose
extends SkeletonModifier3D

const SIDES: Array[String] = ["Left", "Right"]
## Zehen etwas nach aussen und leicht nach oben (Absatz tief).
const TOES_OUT: float = 0.22
const HEEL_DOWN: float = 0.18
## So viel der Neigung des Oberkörpers gleicht der Kopf aus, damit der Blick nach vorn geht.
const HEAD_LEVEL: float = 0.75

## Ziele für links und rechts, im Raum des Skeletts.
var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Neigung des Oberkörpers nach vorn (Bogenmass).
var lean: float = 0.0


func _process_modification() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	_turn(skeleton, "Spine", -lean)
	_turn(skeleton, "Head", lean * HEAD_LEVEL)
	for index: int in 2:
		var side: String = SIDES[index]
		var out: float = -1.0 if index == 0 else 1.0
		_reach(skeleton, side + "UpperLeg", side + "LowerLeg", side + "Foot", feet[index], Vector3(out * 0.9, 0.35, -1.0))
		var foot: int = skeleton.find_bone(side + "Foot")
		var toes := Basis(Vector3.UP, -out * TOES_OUT) * Basis(Vector3.RIGHT, HEEL_DOWN)
		skeleton.set_bone_global_pose(foot, Transform3D(toes * skeleton.get_bone_global_rest(foot).basis, skeleton.get_bone_global_pose(foot).origin))
		_reach(skeleton, side + "UpperArm", side + "LowerArm", side + "Hand", hands[index], Vector3(out * 0.45, -1.0, 0.35))
		# Die Hand setzt den Unterarm gerade fort.
		var hand: int = skeleton.find_bone(side + "Hand")
		var lower: int = skeleton.find_bone(side + "LowerArm")
		var bent: Basis = skeleton.get_bone_global_pose(lower).basis * skeleton.get_bone_global_rest(lower).basis.inverse()
		skeleton.set_bone_global_pose(hand, Transform3D(bent * skeleton.get_bone_global_rest(hand).basis, skeleton.get_bone_global_pose(hand).origin))


func _turn(skeleton: Skeleton3D, bone_name: String, angle: float) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(Basis(Vector3.RIGHT, angle) * pose.basis, pose.origin))


# Beugt ein Glied aus zwei Knochen so, dass sein Ende am Ziel ist. «bend» ist die Richtung, in die Knie oder Ellbogen zeigen.
func _reach(skeleton: Skeleton3D, upper_name: String, lower_name: String, end_name: String, target: Vector3, bend: Vector3) -> void:
	var upper: int = skeleton.find_bone(upper_name)
	var lower: int = skeleton.find_bone(lower_name)
	var end: int = skeleton.find_bone(end_name)
	var rest_upper: Vector3 = skeleton.get_bone_global_rest(upper).origin
	var rest_lower: Vector3 = skeleton.get_bone_global_rest(lower).origin
	var rest_end: Vector3 = skeleton.get_bone_global_rest(end).origin
	var first: float = rest_upper.distance_to(rest_lower)
	var second: float = rest_lower.distance_to(rest_end)
	var start: Vector3 = skeleton.get_bone_global_pose(upper).origin
	var way: Vector3 = target - start
	var length: float = clampf(way.length(), absf(first - second) + 0.01, (first + second) * 0.995)
	var straight: Vector3 = way.normalized()
	var side: Vector3 = (bend - straight * bend.dot(straight)).normalized()
	var angle: float = acos(clampf((first * first + length * length - second * second) / (2.0 * first * length), -1.0, 1.0))
	var joint: Vector3 = start + (straight * cos(angle) + side * sin(angle)) * first
	_aim(skeleton, upper, rest_lower - rest_upper, joint - start)
	_aim(skeleton, lower, rest_end - rest_lower, start + straight * length - joint)


func _aim(skeleton: Skeleton3D, bone: int, rest_direction: Vector3, direction: Vector3) -> void:
	var turn := Basis(Quaternion(rest_direction.normalized(), direction.normalized()))
	skeleton.set_bone_global_pose(bone, Transform3D(turn * skeleton.get_bone_global_rest(bone).basis, skeleton.get_bone_global_pose(bone).origin))
