# Fotografiert Pferderassen und Sattelzeug mit durchsichtigem Hintergrund – für die Bilder im Fenster des Stalls.
#
#   godot --path . res://tools/icons/render_horse_icons.tscn [-- <id> …]
#
# Ohne Namen werden alle fotografiert. Bilder: assets/icons/horses/ und assets/icons/tack/; danach Godot importieren lassen.
extends Node

const TACK_TARGET: String = "res://assets/icons/tack/"
const HORSE_TARGET: String = "res://assets/icons/horses/"
const SIZE: int = 256
const SHOT_SIZE: int = 768
const MARGIN: float = 0.04
## Blickrichtung je Abteilung; was hier fehlt, von schräg vorn rechts.
const VIEW: Vector3 = Vector3(1.0, 0.55, -0.55)
const VIEWS: Dictionary[String, Vector3] = {"bridle": Vector3(0.9, 0.2, -0.8), "care": Vector3(0.5, 0.8, 1.0), "legs": Vector3(0.3, 0.3, -1.0)}

var _viewport: SubViewport
var _camera: Camera3D


func _ready() -> void:
	SaveSession.enabled = false
	_make_studio()
	_run.call_deferred()


func _run() -> void:
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(TACK_TARGET)
	DirAccess.make_dir_recursive_absolute(HORSE_TARGET)
	for piece: TackData in GameData.get_all_tack():
		if not wanted.is_empty() and not piece.id in wanted:
			continue
		var stand := Node3D.new()
		for mesh_name: String in piece.meshes:
			var mesh: MeshInstance3D = HorseVisual.tack_mesh(mesh_name, piece)
			mesh.skin = null
			stand.add_child(mesh)
		await _shoot(stand, VIEWS.get(piece.category, VIEW), TACK_TARGET + piece.id + ".png")
	for breed: HorseBreed in GameData.get_all_breeds():
		if wanted.is_empty() or breed.id in wanted:
			await _shoot(HorseVisual.create({"breed": breed.id, "tack": {}}), Vector3(1.0, 0.25, -0.75), HORSE_TARGET + breed.id + ".png")
	get_tree().quit()


func _shoot(model: Node3D, view: Vector3, path: String) -> void:
	_viewport.add_child(model)
	await get_tree().process_frame
	var bounds: AABB = AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (mesh.global_transform * mesh.get_aabb()) if mesh.skin == null else mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	_camera.position = bounds.get_center() + view.normalized() * 10.0
	_camera.look_at(bounds.get_center())
	_camera.size = bounds.size.length() * 1.1
	for frame: int in 4:
		await get_tree().process_frame
	var image: Image = _viewport.get_texture().get_image()
	var used: Rect2i = image.get_used_rect()
	var side: int = roundi(maxi(used.size.x, used.size.y) / (1.0 - 2.0 * MARGIN))
	var square := Image.create_empty(side, side, false, image.get_format())
	square.blit_rect(image, used, (Vector2i(side, side) - used.size) / 2)
	square.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	if square.save_png(path) != OK:
		push_error("Speichern fehlgeschlagen: " + path)
	model.free()


func _make_studio() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SHOT_SIZE, SHOT_SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = 30.0
	_camera.environment = Environment.new()
	_camera.environment.background_mode = Environment.BG_COLOR
	_camera.environment.background_color = Color(0.8, 0.8, 0.8, 0.0)
	_camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_camera.environment.ambient_light_color = Color(0.95, 0.95, 1.0)
	_camera.environment.ambient_light_energy = 0.8
	_viewport.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 140, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.96, 0.88)
	_viewport.add_child(sun)
