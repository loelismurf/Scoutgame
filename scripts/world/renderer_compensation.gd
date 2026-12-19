# Gleicht Licht für den Compatibility-Renderer aus (siehe GraphicsConfig). Hängt am WorldEnvironment.
# In Forward+ ändert dieses Skript nichts.
class_name RendererCompensation
extends WorldEnvironment

const CONFIG_PATH: String = "res://data/balancing/graphics.tres"
const COMPATIBILITY: String = "gl_compatibility"

## Die Sonne der Zone.
@export var sun: DirectionalLight3D


func _ready() -> void:
	if RenderingServer.get_current_rendering_method() != COMPATIBILITY:
		return
	var config := load(CONFIG_PATH) as GraphicsConfig
	environment = environment.duplicate()  # die gespeicherte Szene bleibt unverändert
	environment.ambient_light_energy *= config.compatibility_ambient_factor
	environment.adjustment_enabled = true
	environment.adjustment_brightness = config.compatibility_brightness
	environment.adjustment_saturation = config.compatibility_saturation
	if sun != null:
		sun.light_energy *= config.compatibility_sun_factor
