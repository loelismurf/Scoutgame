# Räumliche Wolken für das Profil Ultra: eine Kuppel um die Kamera, der Shader cloud_volume.gdshader rechnet die Wolken.
# Ersetzt dort die gemalten Wolken (CloudLayer). Der SkyController legt sie an und stellt Licht und Bewölkung ein.
class_name CloudVolume
extends MeshInstance3D

const MATERIAL: ShaderMaterial = preload("res://assets/materials/effects/cloud_volume.tres")
## Entfernung der Kuppel: hinter den Bergen, aber innerhalb der Sichtweite der Kamera.
const RADIUS: float = 3700.0

## Windrichtung und -tempo in Metern pro Sekunde (x, z).
@export var wind: Vector2 = Vector2(9.0, 4.0)

var _drift: Vector2 = Vector2.ZERO


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var dome := SphereMesh.new()
	dome.radius = RADIUS
	dome.height = RADIUS
	dome.is_hemisphere = true
	mesh = dome
	material_override = MATERIAL


func _process(delta: float) -> void:
	_drift += wind * delta
	MATERIAL.set_shader_parameter(&"drift", _drift)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position


## Rechenschritte pro Bildpunkt (GraphicsProfile.cloud_steps).
func set_steps(steps: int) -> void:
	MATERIAL.set_shader_parameter(&"steps", steps)


## «to_sun» zeigt zur Sonne (oder zum Mond), «cover» ist die Bewölkung (0 = klar, 1 = zugezogen).
func update_look(to_sun: Vector3, sun_light: Color, sky_light: Color, horizon: Color, cover: float) -> void:
	MATERIAL.set_shader_parameter(&"sun_direction", to_sun)
	MATERIAL.set_shader_parameter(&"sun_color", _linear(sun_light))
	MATERIAL.set_shader_parameter(&"sky_color", _linear(sky_light))
	MATERIAL.set_shader_parameter(&"haze_color", _linear(horizon))
	MATERIAL.set_shader_parameter(&"cover", cover)


static func _linear(color: Color) -> Vector3:
	var linear: Color = color.srgb_to_linear()
	return Vector3(linear.r, linear.g, linear.b)
