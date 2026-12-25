# Fotostudio für das Aussehen der Spielfigur: stellt Frisuren, Kleider und Hüte vor grauem Hintergrund in Reihen auf
# und speichert Bilder von vorn und von hinten. Zum Prüfen nach Änderungen an tools/blender/lib/player_*.py.
#
#   <godot> --path . res://tests/art/look_studio.tscn -- --out=<Ordner>
#   … --only=uniform,kopf   nur diese Reihen (haare, uniform, uniform_nah, augen_farbe, gemischt, nah, ein Platz wie kopf
#                          oder dialog = alle Schritte von «Gestalte deine Figur»)
extends Node3D

const FIGURE: PackedScene = preload("res://scenes/player/player_visual.tscn")
const COLUMNS: int = 6

var _folder: String = "user://"
var _only: PackedStringArray = []
var _camera := Camera3D.new()


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_folder = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.62, 0.66, 0.70)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.75, 0.80, 0.90)
	environment.environment.ambient_light_energy = 1.0
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 152, 0)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	add_child(sun)
	_camera.fov = 22.0
	_camera.near = 0.02
	add_child(_camera)
	await _photograph_everything()
	await _photograph_close()
	await _photograph_dialog()
	get_tree().quit()


func _photograph_everything() -> void:
	var options: LookOptions = GameData.look_options
	var hair: Array[Dictionary] = []
	for index: int in options.hair_ids.size():
		hair.append({"hair": options.hair_ids[index], "face": index % 6, "skin": index % 7, "hair_color": index % 10,
			"garments": _worn({"ruecken": "", "hals": "", "oberteil": "tshirt"})})
	await _photograph(hair, 1.50, 0.42, "haare")
	var uniforms: Array[Dictionary] = []
	var eyes: Array[Dictionary] = []
	for uniform: UniformData in GameData.get_all_uniforms():
		uniforms.append({"uniform": uniform.id, "face": uniforms.size(), "hair": options.hair_ids[uniforms.size()],
			"garments": _worn({"ruecken": "", "oberteil": "pfadihemd_lang" if uniforms.size() % 2 == 0 else "pfadihemd_kurz"})})
	await _photograph(uniforms, 0.87, 1.80, "uniform")
	await _photograph(uniforms, 1.20, 0.62, "uniform_nah")
	for index: int in options.eye_colors.size():
		eyes.append({"eyes": index, "face": index % 6, "hair": "kurz"})
	await _photograph(eyes, 1.56, 0.26, "augen_farbe")
	for slot: StringName in options.slots:
		var looks: Array[Dictionary] = []
		var is_head: bool = slot in [&"kopf", &"augen"]
		for garment: GarmentData in GameData.get_garments_for(slot):
			looks.append({"garments": _worn({"ruecken": "", "hals": "krawatte" if is_head else "", String(slot): garment.id}),
				"face": looks.size() % 6, "hair": options.hair_ids[looks.size()], "hair_color": 2 + looks.size() % 4})
		await _photograph(looks, 1.48 if is_head else 0.87, 0.5 if is_head else 1.80, slot)
	var mixed: Array[Dictionary] = []
	for index: int in COLUMNS:
		var worn: Dictionary = {}
		for slot: StringName in options.slots:
			var choices: Array[GarmentData] = GameData.get_garments_for(slot)
			worn[String(slot)] = choices[(index * 3 + 1) % choices.size()].id
		mixed.append({"body": index % 3, "face": index, "skin": index, "hair": options.hair_ids[index * 2 % 11],
			"hair_color": index, "garments": worn})
	await _photograph(mixed, 0.87, 1.80, "gemischt")


# Nahaufnahmen einzelner Körperteile. Jede Zeile: Name, Mitte in Metern (Figur schaut nach −Z), Blickrichtung in Grad, Bildhöhe.
func _photograph_close() -> void:
	if not _only.is_empty() and not "nah" in _only:
		return
	var options: LookOptions = GameData.look_options
	var shots: Array[Array] = [["gesicht", Vector3(0, 1.545, 0), 0.0, 0.30], ["profil", Vector3(0, 1.545, 0), 90.0, 0.32],
		["halb", Vector3(0, 1.545, 0), 38.0, 0.30], ["ohr", Vector3(-0.08, 1.53, 0), 75.0, 0.11], ["auge", Vector3(-0.035, 1.542, -0.1), 8.0, 0.09],
		["hand", Vector3.ZERO, 60.0, 0.30], ["hand_innen", Vector3.ZERO, 240.0, 0.30], ["fuss", Vector3(-0.13, 0.06, -0.04), 35.0, 0.24],
		["arm", Vector3(-0.23, 1.02, 0), 60.0, 0.55], ["bein", Vector3(-0.12, 0.40, 0), 30.0, 0.70], ["brust", Vector3(0, 1.22, 0), 20.0, 0.60], ["rueckseite", Vector3(0, 1.32, 0), 200.0, 0.80]]
	for index: int in 3:
		var figure := FIGURE.instantiate() as PlayerVisual
		figure.look = CharacterLook.from_dict({"face": index * 2, "skin": index * 2, "hair": options.hair_ids[index * 2], "hair_color": index * 3,
			"garments": _worn({"ruecken": "", "schuhe": "sandalen", "unterteil": "wanderhose_kurz", "oberteil": "pfadihemd_kurz"})})
		add_child(figure)
		for shot: Array in shots:
			if index > 0 and not shot[0] in ["gesicht", "halb"]:
				continue
			if String(shot[0]).begins_with("hand"):          # Hände bewegen sich mit der Haltung
				var skeleton := figure.get_node(PlayerVisual.SKELETON_PATH) as Skeleton3D
				var bone: int = skeleton.find_bone("LeftHand")
				shot[1] = skeleton.global_transform * skeleton.get_bone_global_pose(bone) * Vector3(0, 0.08, 0)
			var look := Basis(Vector3.UP, deg_to_rad(shot[2])) * Vector3(0, 0, -1)
			_camera.look_at_from_position(shot[1] + look * float(shot[3]) / 2.0 / tan(deg_to_rad(11.0)), shot[1])
			for _frame: int in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/nah_%s_%d.png" % [_folder, shot[0], index + 1])
		figure.free()
	_camera.rotation = Vector3.ZERO


func _photograph_dialog() -> void:
	if not _only.is_empty() and not "dialog" in _only:
		return
	var layer := CenterContainer.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.theme = load(StartMenu.GAME_THEME) as Theme
	add_child(layer)
	var creator := CharacterCreator.new()
	layer.add_child(creator)
	creator.refresh()
	creator.show()
	for step: int in 5:
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/dialog_%d.png" % [_folder, step + 1])
		if step == 0:
			(creator.find_child("Uniform_pio_rot", true, false) as Button).pressed.emit()
		if step < 4:
			(creator.find_child("NextButton", true, false) as Button).pressed.emit()
	layer.queue_free()


func _worn(changes: Dictionary) -> Dictionary:
	var worn: Dictionary = GameData.default_look.to_dict()["garments"]
	worn.merge(changes, true)
	return worn


# height: Bildmitte in Metern über Boden, size: Höhe des Ausschnitts pro Figur.
func _photograph(looks: Array[Dictionary], height: float, size: float, photo_name: String) -> void:
	if not _only.is_empty() and not photo_name in _only:
		return
	var figures: Array[PlayerVisual] = []
	@warning_ignore("integer_division")
	var rows: int = (looks.size() - 1) / COLUMNS + 1
	var gap := Vector2(maxf(size * 0.52, 0.40), size * 1.05 if rows > 1 else 0.0)
	var columns: int = mini(looks.size(), COLUMNS)
	for index: int in looks.size():
		var figure := FIGURE.instantiate() as PlayerVisual
		figure.look = CharacterLook.from_dict(looks[index])
		add_child(figure)
		@warning_ignore("integer_division")
		figure.position = Vector3((index % COLUMNS - (columns - 1) / 2.0) * gap.x, -(index / COLUMNS) * maxf(gap.y, 3.0), 0)
		figures.append(figure)
	for view: Array in [["vorn", PI - 0.25], ["hinten", -0.7]]:
		for figure: PlayerVisual in figures:
			figure.rotation.y = view[1]
		for row: int in rows:
			var wide: float = maxf(gap.x * columns / 1.777, size)
			_camera.position = Vector3(0, height - row * maxf(gap.y, 3.0), wide / 2.0 / tan(deg_to_rad(11.0)))
			for _frame: int in 12:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var suffix: String = "" if rows == 1 else str(row + 1)
			get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [_folder, photo_name, suffix, view[0]])
	for figure: PlayerVisual in figures:
		figure.queue_free()
