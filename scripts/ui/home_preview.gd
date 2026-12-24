# Kleines Drehbild eines Bauelements im Heim-Fenster.
class_name HomePreview
extends SubViewportContainer

const TURN_SPEED: float = 0.6

var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D


func _ready() -> void:
	stretch = true
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	_camera = Camera3D.new()
	_camera.fov = 35.0
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dfe6ea")
	environment.ambient_light_energy = 0.7
	_camera.environment = environment
	_viewport.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	_viewport.add_child(sun)


func show_element(element: HomeElementData) -> void:
	if not is_node_ready():
		return
	for child: Node in _stage.get_children():
		child.queue_free()
	var model := Node3D.new()
	HomePiece.add_meshes(model, element)
	_stage.add_child(model)
	var mesh: Mesh = GameData.homes.model_of(element).mesh
	if mesh == null:
		return
	var bounds: AABB = mesh.get_aabb()
	model.position = -bounds.get_center()
	_stage.rotation.y = PI + 0.5  # Vorderseite zur Kamera
	var distance: float = maxf(bounds.size.length() * 0.5, 0.15) / sin(deg_to_rad(_camera.fov * 0.5)) * 1.05
	_camera.position = Vector3(0, 0.35, 1).normalized() * distance
	_camera.look_at_from_position(_camera.position, Vector3.ZERO)
	_camera.near = 0.02


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_stage.rotation.y += delta * TURN_SPEED
