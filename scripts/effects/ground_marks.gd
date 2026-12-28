# Viele kleine Bilder flach am Boden in einem einzigen Zeichenschritt: Fussspuren oder Regenringe. Ist der Vorrat voll,
# ersetzt das neuste Zeichen das älteste.
class_name GroundMarks
extends MultiMeshInstance3D

## So hoch über dem Boden liegen die Zeichen (sonst flimmern sie mit ihm).
const LIFT: float = 0.025
const EVERYWHERE: AABB = AABB(Vector3(-5000, -5000, -5000), Vector3(10000, 10000, 10000))

var _next: int = 0
var _time: float = 0.0
var _material: ShaderMaterial


func setup(material: ShaderMaterial, capacity: int) -> void:
	_material = material.duplicate() as ShaderMaterial
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2.ONE
	quad.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = capacity
	multimesh.custom_aabb = EVERYWHERE
	WorldPosition.stay_at_zero(self)
	WorldPosition.follow(self)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i: int in capacity:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.DOWN * 1000.0))


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	for i: int in multimesh.instance_count:
		var mark: Transform3D = multimesh.get_instance_transform(i)
		mark.origin += by
		multimesh.set_instance_transform(i, mark)


func _process(delta: float) -> void:
	_time += delta
	_material.set_shader_parameter(&"now", _time)


## Neues Zeichen. forward: Laufrichtung, normal: Neigung des Bodens, frame: Bild in der Textur, seconds: 0 = bleibt.
func add(place: Vector3, forward: Vector3, normal: Vector3, size: float, frame: int, seconds: float, strength: float = 1.0) -> void:
	var side: Vector3 = forward.cross(normal).normalized()
	var ahead: Vector3 = normal.cross(side).normalized()
	multimesh.set_instance_transform(_next, Transform3D(Basis(side, normal, -ahead).scaled(Vector3.ONE * size), place + normal * LIFT))
	multimesh.set_instance_custom_data(_next, Color(frame, _time, seconds, strength))
	_next = (_next + 1) % multimesh.instance_count


## So viele Zeichen wurden schon gesetzt (höchstens bis zum Vorrat, dann von vorn) – für Tests.
func next_index() -> int:
	return _next
