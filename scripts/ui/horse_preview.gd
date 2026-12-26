# Drehbild eines Pferdes mit seinem Zubehör im Fenster des Stalls. Mit der Maus ziehen dreht es.
class_name HorsePreview
extends SubViewportContainer

const TURN_SPEED: float = 0.25
const DRAG_SPEED: float = 0.012
## So lange nach dem Ziehen steht es still (Sekunden).
const PAUSE_SECONDS: float = 3.0
const START_YAW: float = 2.3

var _viewport: SubViewport
var _horse: HorseVisual = null
var _pause: float = 0.0


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(380, 250)
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0.0, 1.55, 4.9)
	camera.rotation_degrees = Vector3(-5.0, 0.0, 0.0)
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("e8e4da")
	camera.environment.ambient_light_energy = 0.75
	_viewport.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.2
	_viewport.add_child(sun)


## look: {breed, tack, clean} wie HorseRecord.look().
func show_horse(look: Dictionary) -> void:
	if _horse == null:
		_horse = HorseVisual.create(look)
		_horse.rotation.y = START_YAW
		_viewport.add_child(_horse)
	else:
		_horse.show_horse(look)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT and _horse != null:
		_horse.rotation.y += motion.relative.x * DRAG_SPEED
		_pause = PAUSE_SECONDS


func _process(delta: float) -> void:
	_pause = maxf(_pause - delta, 0.0)
	if _horse != null and _pause <= 0.0 and is_visible_in_tree():
		_horse.rotation.y += delta * TURN_SPEED
