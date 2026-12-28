# Legt einer Figur einen Gegenstand in die Hand (Werkzeug, Stock, Laterne).
#
# Der Gegenstand hängt am Handknochen und macht jede Bewegung mit. Seine Lage wird einmal aus der Haltung im Stehen
# bestimmt, damit er richtig herum liegt: Werkzeuge zeigen nach vorn mit der Schneide nach unten, aufrechte Gegenstände (ItemData.held_upright)
# senkrecht nach oben und Lampen (ItemData.beam) nach vorn; für beides hebt ArmHold den Unterarm. Die Modelle haben ihren Ursprung am Griff (tools/blender/items/make_tools.py).
class_name HandItem
extends BoneAttachment3D

const RIGHT: StringName = &"RightHand"
const LEFT: StringName = &"LeftHand"
const HIPS: StringName = &"Hips"
const PLACES: Array[StringName] = [RIGHT, LEFT, HIPS]
## Lage der Gitarre im Sitzen, von der Hüfte aus: Der Körper liegt auf den Knien, der Hals zeigt nach links oben.
const LAP: Transform3D = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), 0.88), Vector3(0.25, -0.04, -0.25))
## So weit vom Handgelenk liegt die Mitte der Faust (Meter, bei einer 1,70 m grossen Figur).
const GRIP_DISTANCE: float = 0.085
## Fehlen einem Stock im Stehen höchstens so viele Meter bis zum Boden, wandert die Faust am Stock entlang, bis er unten ansteht.
const GROUND_GAP: float = 0.2

var item: ItemData
## Das Modell in der Hand (Ursprung am Griff).
var thing: Node3D


## Gibt der Figur «model» (Modell mit Skeleton3D und AnimationPlayer) den Gegenstand; null = Hände leeren.
## In welche Hand er kommt, steht in ItemData.hand.
static func give(model: Node3D, new_item: ItemData) -> HandItem:
	var place: StringName = StringName(new_item.hand) if new_item != null else &""
	for other: StringName in PLACES:
		if other != place:
			_put(model, null, other)
	return _put(model, new_item, place) if new_item != null else null


## Zusätzlich etwas in diese Hand legen (der Fisch beim Zeigen), bis zum nächsten give.
static func also_give(model: Node3D, new_item: ItemData, hand: StringName) -> HandItem:
	return _put(model, new_item, hand)


## Was in dieser Hand liegt (null = nichts).
static func held_in(model: Node3D, hand: StringName) -> HandItem:
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	return skeleton.get_node_or_null(NodePath("Held" + hand)) as HandItem if skeleton != null else null


static func _put(model: Node3D, new_item: ItemData, hand: StringName) -> HandItem:
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return null
	var old := skeleton.get_node_or_null(NodePath("Held" + hand)) as HandItem
	if old != null:
		if new_item == old.item:
			return old
		for node: Node in [old, skeleton.get_node_or_null(NodePath("Hold" + hand))]:
			if node != null:
				skeleton.remove_child(node)
				node.queue_free()
	if new_item == null or new_item.model == null:
		return null
	var held := HandItem.new()
	held.name = "Held" + hand
	held.item = new_item
	skeleton.add_child(held)
	held.bone_name = hand
	held.thing = new_item.model.instantiate() as Node3D
	held.thing.transform = LAP if hand == HIPS else _grip(model, skeleton, hand, new_item, _length_below(held.thing))
	held.add_child(held.thing)
	if new_item.is_held_up():
		skeleton.add_child(_arm_hold(model, skeleton, hand))
	return held


# So weit reicht der Gegenstand unter den Griff (Meter).
static func _length_below(thing: Node3D) -> float:
	var lowest: float = 0.0
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var place: Transform3D = mesh.transform
		var parent: Node = mesh.get_parent()
		while mesh != thing and parent is Node3D and parent != thing:
			place = (parent as Node3D).transform * place
			parent = parent.get_parent()
		lowest = minf(lowest, (place * mesh.get_aabb()).position.y)
	return -lowest


# Lage des Gegenstands im Raum des Handknochens. below: so weit reicht er unter den Griff.
static func _grip(model: Node3D, skeleton: Skeleton3D, hand: StringName, new_item: ItemData, below: float) -> Transform3D:
	var upright: bool = new_item.held_upright
	var bone: int = skeleton.find_bone(hand)
	var elbow: int = skeleton.get_bone_parent(bone)
	var turns: Dictionary[int, float] = {}
	if new_item.is_held_up():
		turns = _arm_turns(skeleton, hand)
	var wrist: Transform3D = _standing_pose(model, skeleton, bone, turns)
	var along: Vector3 = (wrist.origin - _standing_pose(model, skeleton, elbow, turns).origin).normalized()
	var up: Vector3 = Vector3.UP if upright else Vector3.FORWARD
	var edge: Vector3 = Vector3.LEFT if upright else Vector3.DOWN if new_item.beam != null else along      # Arbeitsseite des Werkzeugs (−Z im Modell)
	var side: Vector3 = up.cross(-edge).normalized()
	var turned := Basis(side, up, side.cross(up))
	var place: Vector3 = wrist.origin + along * GRIP_DISTANCE
	if upright and absf(place.y - below) < GROUND_GAP:
		place.y = below
	return wrist.affine_inverse() * Transform3D(turned, place)


# Lage eines Knochens im Skelett, wenn die Figur ruhig steht (erstes Bild der Animation «idle»).
# turns: Knochen → zusätzliche Drehung nach vorn in Grad.
static func _standing_pose(model: Node3D, skeleton: Skeleton3D, bone: int, turns: Dictionary[int, float]) -> Transform3D:
	var pose := Transform3D.IDENTITY
	while bone >= 0:
		var local := Transform3D(Basis(_standing_rotation(model, skeleton, bone, turns.get(bone, 0.0))),
			skeleton.get_bone_rest(bone).origin)
		pose = local * pose
		bone = skeleton.get_bone_parent(bone)
	return pose


# Lokale Drehung eines Knochens im Stehen, dazu «turn» Grad nach vorn (um die Querachse der Figur).
static func _standing_rotation(model: Node3D, skeleton: Skeleton3D, bone: int, turn: float) -> Quaternion:
	var idle: Animation = (model.get_node("AnimationPlayer") as AnimationPlayer).get_animation(FigureAnimator.IDLE)
	var rest: Quaternion = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var local: Quaternion = rest
	for track: int in idle.get_track_count():
		if idle.track_get_path(track).get_concatenated_subnames() == skeleton.get_bone_name(bone) \
				and idle.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			local = idle.rotation_track_interpolate(track, 0.0)
	var in_model: Quaternion = skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
	var forward := Quaternion(Vector3.RIGHT, deg_to_rad(turn))
	return rest * in_model.inverse() * forward * in_model * rest.inverse() * local


static func _arm_turns(skeleton: Skeleton3D, hand: StringName) -> Dictionary[int, float]:
	var side: String = String(hand).trim_suffix("Hand")
	return {skeleton.find_bone(side + "UpperArm"): ArmHold.UPPER_ARM_TURN,
		skeleton.find_bone(side + "LowerArm"): ArmHold.LOWER_ARM_TURN}


static func _arm_hold(model: Node3D, skeleton: Skeleton3D, hand: StringName) -> ArmHold:
	var hold := ArmHold.new()
	hold.name = "Hold" + hand
	var turns: Dictionary[int, float] = _arm_turns(skeleton, hand)
	for bone: int in turns:
		hold.poses[bone] = _standing_rotation(model, skeleton, bone, turns[bone])
	return hold
