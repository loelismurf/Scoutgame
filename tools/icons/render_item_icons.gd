# Fotografiert Gegenstände (assets/models/items/) mit durchsichtigem Hintergrund – für Icons, zu denen es kein
# gemaltes Bild gibt, und zum Anschauen neuer Modelle.
#
#   godot --path . -s tools/icons/render_item_icons.gd -- <zielordner> <name> [<name> …]
#
# Zielordner z. B. «res://assets/icons/items». Ohne Namen werden alle Modelle fotografiert.
extends SceneTree

const MODELS: String = "res://assets/models/items/"
const SIZE: int = 512
## Blickrichtung: schräg von vorne oben; der Gegenstand liegt diagonal im Bild wie bei den gemalten Icons.
const VIEW := Vector3(0.62, 0.42, -1.0)
## Werkzeuge mit langem Stiel zeigen ihren Kopf von der Seite.
const TOOL_VIEW := Vector3(1.0, 0.12, -0.35)
const MARGIN: float = 0.05
const TILT_DEGREES: float = -38.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.is_empty():
		push_error("Zielordner fehlt")
		quit(1)
		return
	var names: PackedStringArray = arguments.slice(1)
	if names.is_empty():
		for file: String in ResourceLoader.list_directory(MODELS):
			if file.ends_with(".glb"):
				names.append(file.get_basename())
	var viewport := _make_studio()
	var camera: Camera3D = viewport.get_node("Camera")
	await process_frame
	for item_name: String in names:
		var model: Node3D = (load(MODELS + item_name + ".glb") as PackedScene).instantiate()
		viewport.add_child(model)
		var bounds: AABB = ArtStandards.mesh_bounds(model)
		var is_long: bool = bounds.size.y > maxf(bounds.size.x, bounds.size.z) * 1.8
		var direction: Vector3 = (TOOL_VIEW if is_long else VIEW).normalized()
		camera.position = bounds.get_center() + direction * 5.0
		camera.look_at(bounds.get_center())
		camera.rotate_object_local(Vector3.BACK, deg_to_rad(-TILT_DEGREES if is_long else 0.0))
		camera.size = _needed_size(bounds, camera) * 1.08
		for frame: int in 4:
			await process_frame
		var image: Image = viewport.get_texture().get_image()
		image = _crop(image)
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		var error: Error = image.save_png(arguments[0].path_join(item_name + ".png"))
		if error != OK:
			push_error("Speichern fehlgeschlagen: " + item_name)
		model.free()
	quit()


func _make_studio() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE) * 3
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.8, 0.8, 0.8, 0.0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.95, 0.95, 1.0)
	world.environment.ambient_light_energy = 0.75
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 195, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.96, 0.88)
	viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.05
	camera.far = 20.0
	viewport.add_child(camera)
	return viewport


# Schneidet auf den Gegenstand zu, mit gleichmässigem Rand.
func _crop(image: Image) -> Image:
	var used: Rect2i = image.get_used_rect()
	var side: int = roundi(maxi(used.size.x, used.size.y) / (1.0 - 2.0 * MARGIN))
	var square := Image.create_empty(side, side, false, image.get_format())
	square.blit_rect(image, used, (Vector2i(side, side) - used.size) / 2)
	return square


# Wie gross der Bildausschnitt sein muss, damit alle Ecken des Gegenstands hineinpassen.
func _needed_size(bounds: AABB, camera: Camera3D) -> float:
	var reach: float = 0.01
	for corner: int in 8:
		var point: Vector3 = camera.basis.inverse() * (bounds.get_endpoint(corner) - bounds.get_center())
		reach = maxf(reach, maxf(absf(point.x), absf(point.y)))
	return reach * 2.0
