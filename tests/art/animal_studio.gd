# Fotostudio für die Tiere: stellt die Modelle animal_*.glb auf eine Wiese und speichert Bilder.
# Zum Prüfen nach Änderungen an tools/blender/animals/ oder tools/blender/lib/animal_coat.py.
#
#   <godot> --path . res://tests/art/animal_studio.tscn -- --out=<Ordner>
#   … --only=animal_cow,animal_fox   nur diese Tiere
#   … --fur=0                        ohne einzelne Haare (sonst so viele Schichten wie im Profil Ultra)
extends Node3D

const FOLDER: String = "res://assets/models/animals/"
## Name → Kamera: Winkel ab vorn (Grad), Abstand (Anteil der Tiergrösse), Ziel nach vorn und hoch (Anteile), Bewegung
const SHOTS: Dictionary[String, Array] = {
	"schraeg": [38.0, 2.5, 0.0, 0.5, &"idle"], "seite": [90.0, 2.4, 0.0, 0.5, &"walk"],
	"kopf": [50.0, 0.95, 0.40, 0.78, &"idle"], "hinten": [205.0, 2.5, 0.0, 0.5, &"idle"]}

var _folder: String = "user://"
var _only: PackedStringArray = []
var _layers: int = 16
var _camera := Camera3D.new()


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_folder = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
		elif argument.begins_with("--fur="):
			_layers = argument.trim_prefix("--fur=").to_int()
	DirAccess.make_dir_recursive_absolute(_folder)
	RenderingServer.global_shader_parameter_set(&"natural_colors", 0.8)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_light()
	add_child(_camera)
	_camera.fov = 30.0
	_camera.near = 0.01
	for file: String in ResourceLoader.list_directory(FOLDER):
		var animal: String = file.get_basename()
		if file.ends_with(".glb") and animal.begins_with("animal_") and (_only.is_empty() or animal in _only):
			await _photograph(animal)
	get_tree().quit()


func _light() -> void:
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0.55, 0.62, 0.66)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color(0.80, 0.86, 0.95)
	surroundings.environment.ambient_light_energy = 0.55
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -150.0, 0.0)          # die Modelle schauen nach −Z
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(60, 60)
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color(0.20, 0.23, 0.12)
	soil.roughness = 1.0
	ground.material_override = soil
	add_child(ground)


func _photograph(animal: String) -> void:
	var model := (load(FOLDER + animal + ".glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	AnimalFur.put_on(model, _layers)
	var bounds: AABB = ArtStandards.mesh_bounds(model)
	var size: float = maxf(bounds.size.y, minf(bounds.size.z, bounds.size.y * 1.5))
	var moves := model.get_node("AnimationPlayer") as AnimationPlayer
	for shot: String in SHOTS:
		var angle: float = deg_to_rad(SHOTS[shot][0])
		var target := Vector3(0.0, bounds.end.y * float(SHOTS[shot][3]), bounds.position.z * 2.0 * float(SHOTS[shot][2]))
		_camera.look_at_from_position(target + Vector3(sin(angle), 0.14, -cos(angle)) * size * float(SHOTS[shot][1]), target)
		moves.play(SHOTS[shot][4])
		moves.seek(0.3, true)
		moves.pause()
		for frame: int in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_folder, animal, shot])
	model.free()
