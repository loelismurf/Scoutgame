# Ziehende Wolken: gemalte Wolkenbilder auf einer Kuppel um die Kamera, hinter den Bergen. Je stärker die Bewölkung des
# Wetters, desto mehr sind da. Farbe und Bewölkung stellt der SkyController ein (update_look).
class_name CloudLayer
extends MultiMeshInstance3D

@export var count: int = 34
## Entfernung der Kuppel (zwischen Panorama und Sichtweite der Kamera).
@export_range(1000.0, 3900.0, 10.0, "suffix:m") var radius: float = 3600.0
## Höhe über dem Horizont in Grad (tiefste und höchste Wolke).
@export var elevation: Vector2 = Vector2(9, 52)
## Breite der Wolken in Metern (kleinste und grösste).
@export var width: Vector2 = Vector2(900, 2300)
## Grad pro Sekunde, um die sie weiterziehen.
@export var drift: float = 0.10
@export var seed_value: int = 4


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build()


func _process(delta: float) -> void:
	rotate_y(deg_to_rad(drift) * delta)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_position = Vector3(camera.global_position.x, 0.0, camera.global_position.z)


## Farbe des Lichts auf den Wolken, Himmelsfarbe am Horizont und Bewölkung (0 = klar, 1 = zugezogen).
func update_look(light: Color, horizon: Color, cover: float) -> void:
	var material := material_override as ShaderMaterial
	material.set_shader_parameter(&"light_color", light)
	material.set_shader_parameter(&"haze_color", horizon)
	material.set_shader_parameter(&"cover", cover)


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 0.5)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	for i: int in count:
		var around: float = (float(i) + rng.randf_range(0.1, 0.9)) / count * TAU * 5.0  # fünf Runden: gut verteilt
		var up: float = deg_to_rad(lerpf(elevation.x, elevation.y, rng.randf()))
		var place: Vector3 = Vector3(sin(around) * cos(up), sin(up), cos(around) * cos(up)) * radius
		var size: float = rng.randf_range(width.x, width.y) * lerpf(0.75, 1.15, up)
		var facing: Basis = Basis.looking_at(place.normalized(), Vector3.UP).scaled_local(Vector3(size, size * rng.randf_range(0.8, 1.15), 1.0))
		multimesh.set_instance_transform(i, Transform3D(facing, place))
		# Zuerst kommen wenige Wolken, bei voller Bewölkung alle.
		multimesh.set_instance_custom_data(i, Color(lerpf(0.08, 0.9, float((i * 13) % count) / count), float(rng.randi() % 2), rng.randf_range(0.9, 1.05), 0.0))
