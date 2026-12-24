# Partikel eines Effekts (scenes/effects/). Wie viele es sind, hängt vom Grafikprofil ab (GraphicsProfile.effects_amount).
# Weit entfernte Dauereffekte (Rauch, Gischt) machen Pause.
class_name EffectParticles
extends GPUParticles3D

const CHECK_SECONDS: float = 1.0

## Weiter weg läuft der Effekt nicht (Meter).
@export var active_distance: float = 120.0

var _timer: float = 0.0


func _ready() -> void:
	_timer = randf() * CHECK_SECONDS
	amount_ratio = Graphics.current_profile().effects_amount
	set_process(not one_shot)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = CHECK_SECONDS
	amount_ratio = Graphics.current_profile().effects_amount
	var camera: Camera3D = get_viewport().get_camera_3d()
	emitting = camera == null or camera.global_position.distance_squared_to(global_position) < active_distance * active_distance
