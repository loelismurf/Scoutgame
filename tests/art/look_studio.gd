# Fotostudio für das Aussehen der Spielfigur: stellt Frisuren, Kleider und Hüte vor grauem Hintergrund in Reihen auf
# und speichert Bilder von vorn und von hinten. Zum Prüfen nach Änderungen an tools/blender/lib/player_*.py.
#
#   <godot> --path . res://tests/art/look_studio.tscn -- --out=<Ordner>
#   … --only=uniform,kopf   nur diese Reihen (haare, uniform, uniform_nah, stufen = Geschlecht je Stufe, etappen, augen_farbe, gemischt, nah, ein Platz wie kopf
#                          dialog = alle Schritte von «Gestalte deine Figur», leute = alle Dorfleute,
#                          schritt = alle Hosen und Röcke nah von vorn, hinten und in Bewegung,
#                          rock = alle Röcke im Wind, beim Gehen, Rennen, Anhalten, Sitzen, Knien und Reiten
#                                 (rock,kraeftig = dasselbe mit kräftiger Statur, rock,sitzen = nur Sitzen, Knien und Reiten),
#                          krawatte = Krawatteneditor und Vorlagen an der Figur,
#                          bilder = Knopfbilder nach assets/icons/looks/ (Gesichter, Frisuren, ICON_GARMENTS, Pfadihemden), danach --import,
#                          hemden = davon nur die Pfadihemden der Stufen, kragen = Hals und Schultern aller Oberteile)
#   … --only=frisur --hair=tolle,iro   diese Frisuren gross, von vorn, von der Seite und von hinten
extends Node3D

const FIGURE: PackedScene = preload("res://scenes/player/player_visual.tscn")
const COLUMNS: int = 6
const ICON_SIZE: int = 192
## Frisur (Nummer in options.tres) auf dem Bild jedes Gesichts.
const ICON_HAIR: Array[int] = [1, 6, 2, 7, 0, 10, 3, 5, 1, 9]
## Kleider, deren Knopfbild hier fotografiert wird (die übrigen Bilder sind gemalt).
const ICON_GARMENTS: Array[String] = ["chino", "cargohose", "leggings", "schlaghose", "dreiviertelhose", "sportshorts", "badeshorts", "faltenrock",
	"jeansrock", "langer_rock", "brille_rund", "brille_eckig", "brille_pilot", "brille_katzenauge", "brille_sport", "guertel_lilie", "guertel_kleeblatt"]
const PEOPLE_FOLDER: String = "res://assets/models/characters/"

var _folder: String = "user://"
var _only: PackedStringArray = []
var _hair: PackedStringArray = []
var _camera := Camera3D.new()


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_folder = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
		elif argument.begins_with("--hair="):
			_hair = argument.trim_prefix("--hair=").split(",")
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
	await _photograph_skirts()
	await _photograph_ties()
	await _photograph_people()
	await _photograph_icons()
	get_tree().quit()


func _photograph_everything() -> void:
	var options: LookOptions = GameData.look_options
	var hair: Array[Dictionary] = []
	for index: int in options.hair_ids.size():
		hair.append({"hair": options.hair_ids[index], "face": index % options.face_skins.size(), "skin": index % 7, "hair_color": index % 10,
			"garments": _worn({"ruecken": "", "hals": "", "oberteil": "tshirt"})})
	await _photograph(hair, 1.50, 0.42, "haare")
	var chosen: Array[Dictionary] = []
	for hair_id: String in _hair:
		chosen.append({"hair": hair_id, "face": 1, "skin": 1, "hair_color": 2 + chosen.size() % 3, "garments": _worn({"ruecken": "", "hals": "", "oberteil": "tshirt"})})
	if not chosen.is_empty():
		await _photograph(chosen, 1.47, 0.42, "frisur", [["vorn", PI - 0.35], ["seite", PI / 2.0], ["hinten", -0.5]])
	var bottoms: Array[Dictionary] = []
	for garment: GarmentData in GameData.get_garments_for(&"unterteil"):
		bottoms.append({"garments": _worn({"ruecken": "", "hals": "", "oberteil": "tshirt", "unterteil": garment.id}), "hair": "kurz"})
	await _photograph(bottoms, 0.80, 0.62, "schritt", [["vorn", PI], ["seite", PI / 2.0 + 0.4], ["hinten", 0.3]])
	if "kragen" in _only:
		var tops: Array[Dictionary] = []
		for garment: GarmentData in GameData.get_garments_for(&"oberteil"):
			tops.append({"garments": _worn({"ruecken": "", "hals": "", "oberteil": garment.id}), "hair": "stoppeln", "uniform": "wolf"})
		await _photograph(tops, 1.42, 0.40, "kragen", [["vorn", PI - 0.3], ["seite", PI / 2.0], ["hinten", 0.3]])
	var uniforms: Array[Dictionary] = []
	var eyes: Array[Dictionary] = []
	for uniform: UniformData in GameData.get_all_uniforms():
		uniforms.append({"uniform": uniform.id, "face": uniforms.size(), "hair": options.hair_ids[uniforms.size()],
			"garments": _worn({"ruecken": "", "oberteil": "pfadihemd_lang" if uniforms.size() % 2 == 0 else "pfadihemd_kurz"})})
	await _photograph(uniforms, 0.87, 1.80, "uniform")
	await _photograph(uniforms, 1.20, 0.62, "uniform_nah")
	for clothes: Array in [["hemd", {}], ["tshirt", {"hals": "", "ruecken": "", "oberteil": "tshirt", "unterteil": "jeans"}]]:
		var builds: Array[Dictionary] = []  # Männlich, Weiblich, Divers in jeder Stufe
		for stage: String in ["wolf", "pfadi", "pio_beige", "rover"]:
			for gender: int in options.gender_names.size():
				builds.append({"uniform": stage, "gender": gender, "face": gender, "hair": ["kurz", "pferdeschwanz", "bob"][gender], "garments": _worn(clothes[1])})
		await _photograph(builds, 1.05, 1.15, "stufen", [[clothes[0] + "_vorn", PI - 0.3], [clothes[0] + "_seite", PI / 2.0]])
	var steps: Array[Dictionary] = [{"uniform": "pfadi"}]          # ohne Etappe bleibt der Ärmel leer
	for step_badge: String in ["pfadi_etappe_1", "pfadi_etappe_2", "pfadi_etappe_3", "wolf_etappe_2"]:
		steps.append({"uniform": step_badge.get_slice("_", 0), "step_badge": step_badge})
	for look: Dictionary in steps:
		look["garments"] = _worn({"ruecken": "", "oberteil": "pfadihemd_kurz"})
	await _photograph(steps, 1.27, 0.62, "etappen", [["seite", PI - 1.15]])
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
	for step: int in creator._get_steps().size():
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/dialog_%d.png" % [_folder, step + 1])
		if step < creator._get_steps().size() - 1:
			(creator.find_child("NextButton", true, false) as Button).pressed.emit()
	layer.queue_free()


# Röcke in Bewegung: Die Figuren gehen wirklich los, die Kamera geht mit. Je Bild ein Tempo (m/s), von schräg vorn und von hinten.
func _photograph_skirts() -> void:
	if not "rock" in _only:
		return
	var figures: Array[PlayerVisual] = []
	var riders: Array[RiderPose] = []
	for garment: GarmentData in GameData.get_garments_for(&"unterteil"):
		if not "rock" in garment.id:
			continue
		var figure := FIGURE.instantiate() as PlayerVisual
		figure.look = CharacterLook.from_dict({"garments": _worn({"ruecken": "", "hals": "", "oberteil": "tshirt", "unterteil": garment.id}), "hair": "kurz",
			"body": 2 if "kraeftig" in _only else 1})
		add_child(figure)
		figures.append(figure)
	for view: Array in [["vorn", PI - 0.6], ["seite", PI / 2.0], ["hinten", 0.5]]:
		for figure: PlayerVisual in figures:
			figure.rotation.y = view[1]
			figure.position = Vector3((figures.find(figure) - (figures.size() - 1) / 2.0) * 0.95, 0, 0)
		var middle := Vector3.ZERO
		for pace: Array in [["stehen", 0.0, 60], ["gehen", 1.5, 100], ["gehen_2", 1.5, 16], ["rennen", 5.0, 70], ["rennen_2", 5.0, 7],
				["rennen_3", 5.0, 7], ["anhalten", 0.0, 9]]:
			if "sitzen" in _only and pace[0] != "stehen":
				continue
			var moving: Vector3 = -figures[0].global_basis.z * pace[1]
			for frame: int in pace[2]:
				var by: Vector3 = moving * get_process_delta_time()
				middle += by
				for figure: PlayerVisual in figures:
					figure.position += by
				_camera.position = middle + Vector3(0, 0.62, 5.6 * maxf(1.0, 1.75 * get_viewport().get_visible_rect().size.aspect() ** -1))
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/rock_%s_%s.png" % [_folder, view[0], pace[0]])
		for pose: String in ["sit_bench", "sit_ground", "gather", "brush", "milk", "ride"]:
			for figure: PlayerVisual in figures:
				(figure.get_node("Animator") as FigureAnimator).set_physics_process(false)
				var player := figure.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
				figure.wears_helmet = pose == "ride"
				if pose == "ride":  # wie im Sattel (RiderPose)
					var legs := RiderPose.new()
					legs.feet = [Vector3(-0.34, 0.42, -0.22), Vector3(0.34, 0.42, -0.22)]
					legs.hands = [Vector3(-0.09, 1.02, -0.36), Vector3(0.09, 1.02, -0.36)]
					figure.get_node(PlayerVisual.SKELETON_PATH).add_child(legs)
					riders.append(legs)
				player.play("idle" if pose == "ride" else pose, 0.0)
			for _frame: int in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/rock_%s_%s.png" % [_folder, view[0], pose])
		for legs: RiderPose in riders:
			legs.free()
		riders.clear()
		for figure: PlayerVisual in figures:
			figure.wears_helmet = false
			(figure.get_node("Animator") as FigureAnimator).set_physics_process(true)
	for figure: PlayerVisual in figures:
		figure.queue_free()


# Krawatteneditor mit zwei Mustern, dann sechs Vorlagen an der Figur.
func _photograph_ties() -> void:
	if not _only.is_empty() and not "krawatte" in _only:
		return
	var layer := CenterContainer.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.theme = load(StartMenu.GAME_THEME) as Theme
	add_child(layer)
	var window := PanelContainer.new()
	layer.add_child(window)
	var editor := TieEditor.new({"members": TiePattern.checked(GameData.tie_templates[2]), "leaders": {}})
	editor.custom_minimum_size.x = 820
	window.add_child(editor)
	await _save("krawatte_editor")
	editor.set_own_for_leaders(true)
	editor.use_template(GameData.tie_templates[-1])
	await _save("krawatte_editor_leitende")
	layer.free()
	var figures: Array[PlayerVisual] = []
	for index: int in COLUMNS:
		var figure := FIGURE.instantiate() as PlayerVisual
		figure.look = CharacterLook.from_dict({"gender": index % 3, "face": index, "garments": _worn({"ruecken": ""})})
		add_child(figure)
		figure.tie_pattern = TiePattern.checked(GameData.tie_templates[index * 5])
		figure.position.x = (index - (COLUMNS - 1) / 2.0) * 0.5
		figures.append(figure)
	for view: Array in [["vorn", PI], ["hinten", 0.0]]:
		for figure: PlayerVisual in figures:
			figure.rotation.y = view[1]
		_camera.position = Vector3(0, 1.30, 3.0 / 1.777 / 2.0 / tan(deg_to_rad(11.0)))
		for _round: int in 4:
			await _save("krawatte_%s" % view[0])
	for figure: PlayerVisual in figures:
		figure.free()


# Alle Dorfleute: je fünf von vorn und von hinten, dazu das Gesicht.
func _photograph_people() -> void:
	if not "leute" in _only:
		return
	var files: Array[String] = []
	for file: String in ResourceLoader.list_directory(PEOPLE_FOLDER):
		if file.begins_with("npc_") and file.ends_with(".glb"):
			files.append(file)
	for start: int in range(0, files.size(), 5):
		var figures: Array[Node3D] = []
		for file: String in files.slice(start, start + 5):
			var figure := (load(PEOPLE_FOLDER + file) as PackedScene).instantiate() as Node3D
			add_child(figure)
			figure.position.x = (figures.size() - 2) * 0.9
			var player := figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
			player.play(player.get_animation_list()[0] if not player.has_animation("idle") else &"idle")
			figures.append(figure)
		for view: Array in [["vorn", PI - 0.25], ["hinten", -0.7]]:
			for figure: Node3D in figures:
				figure.rotation.y = view[1]
			_camera.position = Vector3(0, 0.95, 2.55 / 2.0 / tan(deg_to_rad(11.0)))
			await _save("leute%d_%s" % [start, view[0]])
		for index: int in figures.size():
			var head := figures[index].find_child("Skeleton3D", true, false) as Skeleton3D
			var place: Vector3 = head.global_transform * head.get_bone_global_pose(head.find_bone("Head")).origin + Vector3(0, 0.09, 0)
			figures[index].rotation.y = PI - 0.35
			_camera.position = place + Vector3(0, 0, 0.42 / 2.0 / tan(deg_to_rad(11.0)))
			await _save("nah_" + files[start + index].get_basename())
		for figure: Node3D in figures:
			figure.free()


# Bilder für die Knöpfe im Fenster «Aussehen»: So zeigt der Knopf genau das, was die Figur nachher trägt.
func _photograph_icons() -> void:
	if not "bilder" in _only and not "hemden" in _only:
		return
	var options: LookOptions = GameData.look_options
	var room := SubViewport.new()
	room.size = Vector2i.ONE * ICON_SIZE * 4
	room.transparent_bg = true
	room.own_world_3d = true
	room.msaa_3d = Viewport.MSAA_4X
	room.mesh_lod_threshold = 0.0  # volles Modell, sonst schaut die Haut durch Haare und Kragen
	RenderingServer.global_shader_parameter_set(&"figure_detail", 1.0)
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	world.environment.ambient_light_energy = 0.9
	room.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 28, 0)
	sun.light_energy = 1.2
	room.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 14.0
	room.add_child(camera)
	var plain: Dictionary = _worn({"ruecken": "", "hals": "", "kopf": "", "oberteil": "tshirt"})
	for index: int in options.face_icons.size() if "bilder" in _only else 0:
		var look := {"face": index, "skin": index % 5, "hair": options.hair_ids[ICON_HAIR[index]], "hair_color": index % 7, "garments": plain}
		await _save_icon(room, camera, look, Vector3(0, 1.555, 0), 0.30, PI - 0.2, options.face_icons[index].resource_path)
	for index: int in options.hair_ids.size() if "bilder" in _only else 0:
		var look := {"face": 1, "skin": 1, "hair": options.hair_ids[index], "hair_color": 2, "garments": plain}
		await _save_icon(room, camera, look, Vector3(0, 1.52, 0), 0.42, PI - 0.75, options.hair_icons[index].resource_path)
	for garment_id: String in ICON_GARMENTS if "bilder" in _only else [] as Array[String]:
		var garment: GarmentData = GameData.get_garment(garment_id)
		await _save_garment_icon(room, camera, garment)
	for uniform: UniformData in GameData.get_all_uniforms():
		for garment_id: String in uniform.shirt_icons:
			await _save_garment_icon(room, camera, GameData.get_garment(garment_id), uniform)
	room.free()


# Ein Kleidungsstück allein, wie auf einem Ständer: Alles andere an der Figur ist unsichtbar.
# uniform: Pfadihemd in den Farben dieser Stufe, samt Besatz.
func _save_garment_icon(room: SubViewport, camera: Camera3D, garment: GarmentData, uniform: UniformData = null) -> void:
	var box := AABB()
	var look := {"garments": _worn({String(garment.slot): garment.id})}
	var shown: Array[String] = [garment.id]
	var path: String = garment.icon.resource_path
	if uniform != null:
		look["uniform"] = uniform.id
		shown.append(PlayerVisual.TRIM_MESH)
		shown.append_array(uniform.extra_meshes)
		path = uniform.shirt_icons[garment.id].resource_path
	var figure := FIGURE.instantiate() as PlayerVisual
	figure.look = CharacterLook.from_dict(look)
	room.add_child(figure)
	for part: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		if mesh.mesh != null and String(mesh.name).trim_suffix("_glas") == garment.id:
			box = mesh.get_aabb() if box.size == Vector3.ZERO else box.merge(mesh.get_aabb())
	figure.free()
	var middle: Vector3 = box.get_center()
	var size: float = maxf(box.size.x, box.size.y) * 1.12
	if garment.slot == &"guertel":                      # nur die Schnalle, sonst erkennt man sie nicht
		middle.z = 0.0
		size = 0.16
	await _save_icon(room, camera, look, Vector3(middle.x, middle.y, 0), size, PI, path, shown, uniform != null)


# only: nur diese Teile zeigen. fill: Das Bild auf den Umriss zuschneiden.
func _save_icon(room: SubViewport, camera: Camera3D, look: Dictionary, middle: Vector3, size: float, turn: float, path: String,
		only: Array[String] = [], fill: bool = false) -> void:
	var figure := FIGURE.instantiate() as PlayerVisual
	figure.look = CharacterLook.from_dict(look)
	figure.rotation.y = turn
	room.add_child(figure)
	for part: Node in figure.find_children("*", "MeshInstance3D", true, false):
		if String(part.name).ends_with("_glas"):  # echtes Glas wird vor leerem Hintergrund schwarz
			(part as MeshInstance3D).material_override = _icon_glass()
		if not only.is_empty() and not String(part.name).trim_suffix("_glas") in only:
			(part as MeshInstance3D).transparency = 1.0
			(part as MeshInstance3D).layers = 0
	camera.position = middle + Vector3(0, 0, size / 2.0 / tan(deg_to_rad(camera.fov / 2.0)))
	for _frame: int in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = room.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	if fill:
		var used: Rect2i = picture.get_used_rect()
		var side: int = roundi(maxi(used.size.x, used.size.y) * 1.06)
		var square := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
		@warning_ignore("integer_division")
		square.blit_rect(picture, used, (Vector2i(side, side) - used.size) / 2)
		picture = square
	picture.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
	picture.save_png(ProjectSettings.globalize_path(path))
	figure.free()


func _save(photo_name: String) -> void:
	for _frame: int in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, photo_name])


func _worn(changes: Dictionary) -> Dictionary:
	var worn: Dictionary = GameData.default_look.to_dict()["garments"]
	worn.merge(changes, true)
	return worn


# height: Bildmitte in Metern über Boden, size: Höhe des Ausschnitts pro Figur, views: Name und Drehung jeder Aufnahme.
func _photograph(looks: Array[Dictionary], height: float, size: float, photo_name: String,
		views: Array[Array] = [["vorn", PI - 0.25], ["hinten", -0.7]]) -> void:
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
	for view: Array in views:
		for figure: PlayerVisual in figures:
			figure.rotation.y = view[1]
		for row: int in rows:
			var wide: float = maxf(gap.x * columns / 1.777, size)
			_camera.position = Vector3(0, height - row * maxf(gap.y, 3.0), wide / 2.0 / tan(deg_to_rad(11.0)))
			for _frame: int in 40:                      # bis die Kantenglättung die vorige Ansicht vergessen hat
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var suffix: String = "" if rows == 1 else str(row + 1)
			get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [_folder, photo_name, suffix, view[0]])
	for figure: PlayerVisual in figures:
		figure.queue_free()


func _icon_glass() -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(0.72, 0.84, 0.92, 0.35)
	return glass
