# Fotostudio für das Aussehen der Spielfigur: stellt Frisuren, Kleider und Hüte vor grauem Hintergrund in Reihen auf
# und speichert Bilder von vorn und von hinten. Zum Prüfen nach Änderungen an tools/blender/lib/player_*.py.
#
#   <godot> --path . res://tests/art/look_studio.tscn -- --out=<Ordner>
extends Node3D

const FIGURE: PackedScene = preload("res://scenes/player/player_visual.tscn")
const COLUMNS: int = 6

var _folder: String = "user://"
var _camera := Camera3D.new()


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_folder = argument.trim_prefix("--out=")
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
	add_child(_camera)
	await _photograph_everything()
	get_tree().quit()


func _photograph_everything() -> void:
	var options: LookOptions = GameData.look_options
	var hair: Array[Dictionary] = []
	for index: int in options.hair_ids.size():
		hair.append({"hair": options.hair_ids[index], "face": index % 6, "skin": index % 7, "hair_color": index % 10,
			"garments": _worn({"ruecken": "", "hals": "", "oberteil": "tshirt"})})
	await _photograph(hair, 1.50, 0.42, "haare")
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


func _worn(changes: Dictionary) -> Dictionary:
	var worn: Dictionary = GameData.default_look.to_dict()["garments"]
	worn.merge(changes, true)
	return worn


# height: Bildmitte in Metern über Boden, size: Höhe des Ausschnitts pro Figur.
func _photograph(looks: Array[Dictionary], height: float, size: float, photo_name: String) -> void:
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
