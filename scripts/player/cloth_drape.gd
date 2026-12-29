# Legt Rock und Schürze auf gebeugte Beine: Im Stehen fällt der Stoff als Glocke, beim Sitzen, Knien, Reiten und Rennen liegt er
# am Oberschenkel an, und was über das Knie reicht, hängt davor herunter.
#
# Die Formen stecken als Blend Shapes im Modell, für jedes Bein einzeln (add_lap_shapes in tools/blender/lib/human.py). Dieses
# Skript liest nach jeder Bewegung die Haltung der Beine und stellt sie ein. Darum gilt es für jede Bewegung, auch für neue.
#
# Röcke hängen zudem nur an der Hüfte (hang_free in human.py). Ihr Shader bekommt von hier, wo die Beine sind: Er spannt den Stoff
# vorn über das vordere und hinten über das hintere Bein und drückt ihn nach aussen, wo sonst ein Bein durchkäme.
class_name ClothDrape
extends Node

const SIDES: Array[String] = ["Left", "Right"]
const LAP_SHAPES: Array[StringName] = [&"lap_left", &"lap_right"]
const KNEE_SHAPES: Array[StringName] = [&"knee_left", &"knee_right"]
## Von dieser bis zu dieser Beugung der Hüfte legt sich der Stoff an (Grad).
const LAP_FROM: float = 10.0
const LAP_FULL: float = 60.0
## Kleinere Änderungen sieht man nicht.
const SMALLEST_STEP: float = 0.01
## So viel weiter vorn (Bogenmass) muss ein Bein sein, damit der Stoff vorn ganz auf ihm liegt.
const FULLY_AHEAD: float = 0.6
## So viel weiter hinten (Meter) muss ein Fuss sein, damit der Stoff hinten ganz auf dieser Wade liegt.
const FAR_BEHIND: float = 0.35

var _skeleton: Skeleton3D
var _cloths: Array[MeshInstance3D] = []
var _skirts: Array[ShaderMaterial] = []
var _hips: int = -1
# Knochen je Seite: Oberschenkel, Unterschenkel, Fuss
var _legs: Array[PackedInt32Array] = []
var _shown: PackedFloat32Array = [-1.0, -1.0, -1.0, -1.0]


## Hat dieses Kleidungsstück Formen für gebeugte Beine?
static func is_needed_for(mesh: MeshInstance3D) -> bool:
	return mesh.find_blend_shape_by_name(LAP_SHAPES[0]) >= 0


func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	_hips = skeleton.find_bone("Hips")
	for side: String in SIDES:
		_legs.append(PackedInt32Array([skeleton.find_bone(side + "UpperLeg"), skeleton.find_bone(side + "LowerLeg"), skeleton.find_bone(side + "Foot")]))


## Diese Stücke trägt die Figur gerade (leer = nichts zu tun).
func set_cloths(cloths: Array[MeshInstance3D]) -> void:
	_cloths = cloths
	_shown.fill(-1.0)
	# skeleton_updated kommt, wenn die ganze Haltung feststeht: nach der Animation und nach Reiten, Paddeln und Tragen.
	if _skeleton.skeleton_updated.is_connected(drape):
		_skeleton.skeleton_updated.disconnect(drape)
	if not cloths.is_empty():
		_skeleton.skeleton_updated.connect(drape)
		drape()


## Materialien der Röcke unter diesen Stücken (leer = kein Rock).
func set_skirts(materials: Array[ShaderMaterial]) -> void:
	_skirts = materials
	drape()


## Stellt die Formen nach der jetzigen Haltung ein.
func drape() -> void:
	for side: int in SIDES.size():
		var hip_bend: float = _hip_bend(_legs[side])
		_show(side, LAP_SHAPES[side], smoothstep(LAP_FROM, LAP_FULL, rad_to_deg(hip_bend)))
		# Der Stoff hängt vom Knie gerade herunter, ausser das Schienbein ist davor.
		var hangs: float = clampf(minf(hip_bend, _knee_bend(_legs[side])), 0.0, PI / 2.0)
		_show(side + 2, KNEE_SHAPES[side], sin(hangs) / (sin(hangs) + cos(hangs)))
	if not _skirts.is_empty():
		_lay_skirts_over_legs()


func _lay_skirts_over_legs() -> void:
	var from_hips: Transform3D = _moved(_hips).affine_inverse()
	var points: PackedVector4Array = []
	var ahead: Array[float] = []
	var behind: Array[float] = []
	for leg: PackedInt32Array in _legs:
		for joint: int in 3:
			var at: Vector3 = _skeleton.get_bone_global_pose(leg[joint]).origin
			points.append(Vector4(at.x, at.y, at.z, ClothSway.CONFIG.leg_thickness[joint]))
		var thigh: Vector3 = _skeleton.get_bone_global_pose(_hips).basis.orthonormalized().inverse() * _direction(leg[0], leg[1])
		var rest: Vector3 = _skeleton.get_bone_global_rest(_hips).basis.orthonormalized() * thigh
		ahead.append(atan2(-rest.z, -rest.y))
		behind.append((from_hips * _skeleton.get_bone_global_pose(leg[2]).origin).z)
	var down: Vector3 = -_moved(_hips).basis.y.normalized()
	var knees: Vector3 = _moved(_hips) * _skeleton.get_bone_global_rest(_legs[0][1]).origin
	for skirt: ShaderMaterial in _skirts:
		skirt.set_shader_parameter(&"left_leg", Projection(_moved(_legs[0][0]) * from_hips))
		skirt.set_shader_parameter(&"right_leg", Projection(_moved(_legs[1][0]) * from_hips))
		skirt.set_shader_parameter(&"left_ahead", clampf((ahead[0] - ahead[1]) / FULLY_AHEAD, -1.0, 1.0))
		skirt.set_shader_parameter(&"left_shin", Projection(_moved(_legs[0][1]) * from_hips))
		skirt.set_shader_parameter(&"right_shin", Projection(_moved(_legs[1][1]) * from_hips))
		skirt.set_shader_parameter(&"left_behind", clampf((behind[0] - behind[1]) / FAR_BEHIND, -1.0, 1.0))
		skirt.set_shader_parameter(&"knee_plane", Vector4(down.x, down.y, down.z, down.dot(knees)))
		skirt.set_shader_parameter(&"leg_points", points)
		skirt.set_shader_parameter(&"over_knees", clampf(maxf(_shown[2], _shown[3]), 0.0, 1.0))


# So hat sich ein Knochen gegenüber der Grundhaltung bewegt.
func _moved(bone: int) -> Transform3D:
	return _skeleton.get_bone_global_pose(bone) * _skeleton.get_bone_global_rest(bone).affine_inverse()


# So weit ist der Oberschenkel nach vorn gehoben (Bogenmass, 0 = stehen).
func _hip_bend(leg: PackedInt32Array) -> float:
	var turned: Basis = _skeleton.get_bone_global_pose(_hips).basis * _skeleton.get_bone_global_rest(_hips).basis.inverse()
	var thigh: Vector3 = turned.inverse() * _direction(leg[0], leg[1])
	return maxf(atan2(-thigh.z, -thigh.y), 0.0)


func _knee_bend(leg: PackedInt32Array) -> float:
	return _direction(leg[0], leg[1]).angle_to(_direction(leg[1], leg[2]))


func _direction(from: int, to: int) -> Vector3:
	return _skeleton.get_bone_global_pose(from).origin.direction_to(_skeleton.get_bone_global_pose(to).origin)


func _show(place: int, shape: StringName, amount: float) -> void:
	if absf(amount - _shown[place]) < SMALLEST_STEP:
		return
	_shown[place] = amount
	for cloth: MeshInstance3D in _cloths:
		var index: int = cloth.find_blend_shape_by_name(shape)
		if index >= 0:
			cloth.set_blend_shape_value(index, amount)
