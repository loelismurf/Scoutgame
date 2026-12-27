# Fotostudio für die Leute im Dorf: stellt die Modelle npc_*.glb vor grauem Hintergrund auf und speichert Bilder.
# Zum Prüfen nach Änderungen an tools/blender/characters/make_npcs.py oder tools/blender/lib/human.py.
#
#   <godot> --path . res://tests/art/people_studio.tscn -- --out=<Ordner>
#   … --only=npc_luca,npc_eule   nur diese Personen
extends Node3D

const FOLDER: String = "res://assets/models/characters/"
## Name → Kamera: Winkel ab vorn (Grad), Abstand (m), Höhe des Ziels (Anteil der Körpergrösse), Bewegung
const SHOTS: Dictionary[String, Array] = {
	"nah": [20.0, 0.52, 0.925, &"idle"], "gesicht": [12.0, 1.05, 0.90, &"idle"], "profil": [80.0, 1.05, 0.90, &"idle"],
	"ganz": [25.0, 3.6, 0.52, &"idle"], "hinten": [200.0, 3.6, 0.52, &"walk"]}

var _folder: String = "user://"
var _only: PackedStringArray = []
var _camera := Camera3D.new()


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_folder = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(_folder)
	RenderingServer.global_shader_parameter_set(&"natural_colors", 0.8)
	RenderingServer.global_shader_parameter_set(&"figure_detail", 1.0)
	# Wie im Profil Ultra: geglättet über mehrere Bilder, Licht dringt in die Haut
	get_viewport().use_taa = true
	RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH)
	_light()
	add_child(_camera)
	_camera.fov = 32.0
	for file: String in ResourceLoader.list_directory(FOLDER):
		var person: String = file.get_basename()
		if file.begins_with("npc_") and (_only.is_empty() or person in _only):
			await _photograph(person)
	get_tree().quit()


func _light() -> void:
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0.62, 0.66, 0.69)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color(0.80, 0.86, 0.95)
	surroundings.environment.ambient_light_energy = 0.55
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -145.0, 0.0)          # die Modelle schauen nach −Z
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	add_child(sun)


func _photograph(person: String) -> void:
	var model := (load(FOLDER + person + ".glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	var height: float = ArtStandards.mesh_bounds(model).end.y
	var moves := model.get_node("AnimationPlayer") as AnimationPlayer
	for shot: String in SHOTS:
		var angle: float = deg_to_rad(SHOTS[shot][0])
		var target := Vector3(0.0, height * float(SHOTS[shot][2]), 0.0)
		_camera.look_at_from_position(target + Vector3(sin(angle), 0.06, -cos(angle)) * float(SHOTS[shot][1]), target)
		moves.play(SHOTS[shot][3])
		moves.seek(0.3, true)
		moves.pause()
		for frame: int in 20:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_folder, person, shot])
	model.free()
