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
	WorldPosition.follow(self)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(_by: Vector3) -> void:
	refill(self)


## Partikel fliegen frei durch die Szene und bleiben zurück, wenn sie nachrückt. Dauernde Effekte (Rauch, Regen) entstehen darum
## am neuen Ort sofort wieder in voller Länge; ein kurzer Spritzer darf ausfallen.
static func refill(particles: GPUParticles3D) -> void:
	if particles.emitting and not particles.one_shot and particles.is_visible_in_tree():
		particles.restart(true)
		particles.request_particles_process(particles.lifetime)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = CHECK_SECONDS
	amount_ratio = Graphics.current_profile().effects_amount
	var camera: Camera3D = get_viewport().get_camera_3d()
	emitting = camera == null or camera.global_position.distance_squared_to(global_position) < active_distance * active_distance
