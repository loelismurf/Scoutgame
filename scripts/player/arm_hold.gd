# Hebt den Unterarm an, solange die Figur etwas Aufrechtes trägt (Stock, Fackel, Laterne).
# Läuft nach der Animation: Beine und Oberkörper bewegen sich weiter, nur dieser Arm bleibt in der Haltung.
class_name ArmHold
extends SkeletonModifier3D

## Drehung nach vorn in Grad, zusätzlich zur Haltung im Stehen.
const UPPER_ARM_TURN: float = 14.0
const LOWER_ARM_TURN: float = 94.0

## Knochen → Haltung (lokale Drehung), vorbereitet von HandItem.
var poses: Dictionary[int, Quaternion] = {}


func _process_modification() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	for bone: int in poses:
		skeleton.set_bone_pose_rotation(bone, poses[bone])
