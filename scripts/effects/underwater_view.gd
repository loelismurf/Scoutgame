# Blick unter Wasser: Liegt die Kamera unter dem Spiegel eines Sees, färbt ein Viereck vor der Kamera das ganze Bild
# (assets/materials/underwater.tres). Reine Darstellung, wird vom EffectLayer angelegt.
class_name UnderwaterView
extends MeshInstance3D

const MATERIAL: ShaderMaterial = preload("res://assets/materials/underwater.tres")
## Schon so weit über dem Wasser wird gezeichnet: Die untere Bildkante taucht vor der Kamera ein.
const REACH: float = 0.35

var world: GameWorld


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mesh = quad
	material_override = MATERIAL
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0  # deckt immer das ganze Bild, egal wo der Knoten steht
	visible = false


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or world == null:
		visible = false
		return
	var here: Vector3 = camera.global_position
	var level: float = world.streamer.sampler.lake_level_at(here.x, here.z)
	visible = here.y < level + REACH and not StoryInstances.is_instance_position(here)
	if visible:
		MATERIAL.set_shader_parameter(&"water_level", level)
