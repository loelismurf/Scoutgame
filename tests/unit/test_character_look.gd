# Aussehen der Spielfigur: Daten passen zum Modell, fremde Werte werden abgewiesen, das Fenster speichert die Wahl.
extends GutTest

const VISUAL: PackedScene = preload("res://scenes/player/player_visual.tscn")
const PROFILE: String = "user://profile_look_test.json"


func before_each() -> void:
	ClientProfile.path_override = PROFILE


func after_each() -> void:
	ClientProfile.delete()
	ClientProfile.path_override = ""


func _figure() -> PlayerVisual:
	var figure := VISUAL.instantiate() as PlayerVisual
	add_child_autofree(figure)
	return figure


func _mesh(figure: PlayerVisual, mesh_name: String) -> MeshInstance3D:
	return figure.get_node(PlayerVisual.SKELETON_PATH).get_node_or_null(mesh_name) as MeshInstance3D


func test_every_choice_exists_in_the_model() -> void:
	var figure: PlayerVisual = _figure()
	var options: LookOptions = GameData.look_options
	for hair_id: String in options.hair_ids:
		assert_not_null(_mesh(figure, PlayerVisual.HAIR_PREFIX + hair_id), "Frisur " + hair_id)
	for slot: StringName in options.slots:
		var garments: Array[GarmentData] = GameData.get_garments_for(slot)
		assert_false(garments.is_empty(), "Platz %s hat Kleider" % slot)
		for garment: GarmentData in garments:
			assert_not_null(garment.icon, "Bild für " + garment.id)
			for mesh_name: String in garment.get_mesh_names() + garment.hides:
				assert_not_null(_mesh(figure, mesh_name), "%s: Netz %s" % [garment.id, mesh_name])
			if not garment.waistband.is_empty():
				assert_not_null(_mesh(figure, garment.waistband), garment.waistband)


func test_dressed_figure_stays_within_triangle_budget() -> void:
	var budgets := load(PolygonBudgets.MAIN_PATH) as PolygonBudgets
	var figure: PlayerVisual = _figure()
	assert_lte(_visible_triangles(figure), budgets.dressed_figure, "Standard-Aussehen")
	var options: LookOptions = GameData.look_options
	var heaviest: Dictionary = {"hair": "", "garments": {}}
	var most: int = 0
	for hair_id: String in options.hair_ids:
		var count: int = _triangles(figure.get_model(PlayerVisual.HAIR_PREFIX + hair_id))
		if count > most:
			most = count
			heaviest["hair"] = hair_id
	for slot: StringName in options.slots:
		most = 0
		for garment: GarmentData in GameData.get_garments_for(slot):
			var count: int = 0
			for mesh_name: String in garment.get_mesh_names():
				count += _triangles(figure.get_model(mesh_name))
			if count > most:
				most = count
				heaviest["garments"][String(slot)] = garment.id
	figure.look = CharacterLook.from_dict(heaviest)
	assert_lte(_visible_triangles(figure), budgets.dressed_figure_most, "aufwendigstes Aussehen: %s" % heaviest)


func _visible_triangles(figure: PlayerVisual) -> int:
	var total: int = 0
	for child: Node in figure.get_node(PlayerVisual.SKELETON_PATH).get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).visible:
			total += _triangles((child as MeshInstance3D).mesh)
	return total


func _triangles(mesh: Mesh) -> int:
	@warning_ignore("integer_division")
	return mesh.get_faces().size() / 3


func test_options_are_complete() -> void:
	var options: LookOptions = GameData.look_options
	assert_eq(options.body_names.size(), options.body_shapes.size())
	assert_eq(options.hair_names.size(), options.hair_ids.size())
	assert_eq(options.hair_icons.size(), options.hair_ids.size())
	assert_eq(options.slot_names.size(), options.slots.size())
	assert_eq(options.gender_names, ["Männlich", "Weiblich", "Divers"] as Array[String])
	assert_eq(options.gender_builds.size(), options.gender_names.size())
	assert_eq(options.cloth_colors[0].a, 0.0, "erste Farbe = wie gemalt")
	assert_eq(options.lens_colors[0].a, 0.0, "erste Farbe = Glas der Brille")
	assert_eq(CharacterLook.from_dict(GameData.default_look.to_dict()).to_dict(), GameData.default_look.to_dict(),
		"Standard-Aussehen ist gültig")
	assert_eq(options.gender_curves.size(), options.gender_names.size())
	for stage: String in BadgeData.STAGES:
		assert_true(options.stage_growth.has(stage), stage)
	for slot: StringName in options.required_slots:
		assert_true(GameData.default_look.garments.has(slot), "nie leer: %s" % slot)


func test_foreign_data_falls_back_to_the_default() -> void:
	var fallback: CharacterLook = GameData.default_look
	var look: CharacterLook = CharacterLook.from_dict({"body": -1, "face": 99, "skin": "blau", "hair": 7,
		"hair_color": NAN, "garments": {"oberteil": "ruestung", "unterteil": "cap", "schuhe": 3, "kopf": ["cap"],
		"fluegel": "cap"}})
	assert_eq([look.body, look.face, look.skin, look.hair, look.hair_color],
		[fallback.body, fallback.face, fallback.skin, fallback.hair, fallback.hair_color])
	assert_eq(look.garments[&"oberteil"], fallback.garments[&"oberteil"], "nie ohne Oberteil")
	assert_eq(look.garments[&"unterteil"], fallback.garments[&"unterteil"], "falscher Platz")
	assert_false(look.garments.has(&"kopf"))
	assert_false(look.garments.has(&"fluegel"))


func test_figure_wears_what_the_look_says() -> void:
	var figure: PlayerVisual = _figure()
	var look: CharacterLook = CharacterLook.from_dict({"body": 2, "hair": "bob", "garments": {"oberteil": "tshirt",
		"unterteil": "jeans", "schuhe": "gummistiefel", "kopf": "cap"}})
	figure.look = look
	assert_true(_mesh(figure, "tshirt").visible)
	assert_false(_mesh(figure, "pfadihemd_lang").visible)
	assert_true(_mesh(figure, "Hair_bob").visible)
	assert_false(_mesh(figure, "Hair_wuschel").visible)
	assert_true(_mesh(figure, "Body_Arms").visible, "kurze Ärmel zeigen die Arme")
	assert_false(_mesh(figure, "Body_Legs").visible, "lange Hosen verdecken die Beine")
	assert_false(_mesh(figure, "Neckerchief").visible, "ohne Krawatte")
	for shape: Array in [["Hair_bob", "under_hat"], ["jeans", "in_boots"], ["tshirt", "sturdy"]]:
		var mesh: MeshInstance3D = _mesh(figure, shape[0])
		assert_eq(mesh.get_blend_shape_value(mesh.find_blend_shape_by_name(shape[1])), 1.0, "%s: %s" % shape)


# Rock und Schürze stehen beim Sitzen nicht als steife Glocke ab, und im Stehen fallen sie wie gewohnt.
func test_skirt_and_apron_lie_on_bent_legs() -> void:
	for worn: Array in [["unterteil", "wanderrock"], ["oberteil", "baeckerschuerze"]]:
		var figure: PlayerVisual = _figure()
		figure.look = CharacterLook.from_dict({"garments": {worn[0]: worn[1]}})
		var animator := figure.get_node("Animator") as FigureAnimator
		animator.set_physics_process(false)
		var player := figure.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for pose: Array in [["idle", 0.0], ["sit_bench", 1.0], ["sit_ground", 1.0], ["idle", 0.0]]:
			player.play(pose[0], 0.0)
			player.advance(0.1)
			await wait_process_frames(3)
			for shape: StringName in ClothDrape.LAP_SHAPES:
				var cloth: MeshInstance3D = _mesh(figure, worn[1])
				assert_almost_eq(cloth.get_blend_shape_value(cloth.find_blend_shape_by_name(shape)), pose[1], 0.05, "%s: %s bei %s" % [worn[1], shape, pose[0]])


# In voller Fahrt ist nur ein Bein vorn: Jede Seite des Stoffs folgt ihrem eigenen Bein.
func test_each_side_of_the_skirt_follows_its_leg() -> void:
	var figure: PlayerVisual = _figure()
	figure.look = CharacterLook.from_dict({"garments": {"unterteil": "wanderrock"}})
	(figure.get_node("Animator") as FigureAnimator).set_physics_process(false)
	var player := figure.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.play("run", 0.0)
	player.advance(0.17)
	player.pause()
	await wait_process_frames(3)
	var skirt: MeshInstance3D = _mesh(figure, "wanderrock")
	var sides: Array = ClothDrape.LAP_SHAPES.map(func(shape: StringName) -> float: return skirt.get_blend_shape_value(skirt.find_blend_shape_by_name(shape)))
	assert_gt(absf(sides[0] - sides[1]), 0.5, "Ein Bein ist vorn, das andere hinten: %s" % str(sides))


# Röcke hängen an der Hüfte. Der Shader bekommt die Haltung der Beine und legt den Stoff vorn auf das vordere Bein.
func test_skirts_get_the_pose_of_the_legs() -> void:
	var figure: PlayerVisual = _figure()
	(figure.get_node("Animator") as FigureAnimator).set_physics_process(false)
	var player := figure.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var skeleton := figure.get_node(PlayerVisual.SKELETON_PATH) as Skeleton3D
	for garment: GarmentData in GameData.get_garments_for(&"unterteil"):
		if not PlayerVisual.SKIRT_SHORTS in garment.get_mesh_names():
			assert_false("rock" in garment.id, "Unter %s gehört die kurze Hose" % garment.id)
			continue
		figure.look = CharacterLook.from_dict({"garments": {"unterteil": garment.id}, "colors": {"unterteil": 5}})
		assert_true(_mesh(figure, PlayerVisual.SKIRT_SHORTS).visible, garment.id)
		var seen: Array[float] = []
		for moment: float in [0.05, 0.17, 0.29, 0.41]:
			player.play("run", 0.0)
			player.seek(moment, true)
			player.pause()
			await wait_process_frames(2)
			var skirt := _mesh(figure, garment.id).material_override as ShaderMaterial
			var ahead: float = skirt.get_shader_parameter(&"left_ahead")
			var left: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("LeftLowerLeg")).origin
			var right: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("RightLowerLeg")).origin
			if absf(left.z - right.z) > 0.15:
				assert_eq(signf(ahead), signf(right.z - left.z), "%s bei %.2f s: das vordere Bein" % [garment.id, moment])
			assert_eq((skirt.get_shader_parameter(&"leg_points") as PackedVector4Array).size(), 6)
			seen.append(ahead)
		assert_gt(seen.max() - seen.min(), 0.5, garment.id + ": beide Beine sind einmal vorn")
	figure.look = CharacterLook.from_dict({"garments": {"unterteil": "jeans"}})
	assert_false(_mesh(figure, PlayerVisual.SKIRT_SHORTS).visible, "unter Hosen braucht es sie nicht")


func test_figures_have_their_own_colors() -> void:
	var first: PlayerVisual = _figure()
	var second: PlayerVisual = _figure()
	first.look = CharacterLook.from_dict({"skin": 0})
	second.look = CharacterLook.from_dict({"skin": 6})
	var tone := func(figure: PlayerVisual) -> Color:
		return (_mesh(figure, "Body_Head").material_override as ShaderMaterial).get_shader_parameter(&"skin_color")
	assert_ne(tone.call(first), tone.call(second))


func _color(figure: PlayerVisual, mesh_name: String, parameter: StringName) -> Variant:
	return (_mesh(figure, mesh_name).material_override as ShaderMaterial).get_shader_parameter(parameter)


func test_every_stage_has_a_uniform() -> void:
	var stages: Array[String] = []
	var figure: PlayerVisual = _figure()
	for uniform: UniformData in GameData.get_all_uniforms():
		stages.append(uniform.stage)
		assert_false(uniform.display_name.is_empty(), uniform.id)
		for mesh_name: String in uniform.extra_meshes:
			assert_not_null(_mesh(figure, mesh_name), "%s: Netz %s" % [uniform.id, mesh_name])
	for stage: String in BadgeData.STAGES:
		assert_true(stage in stages, stage)
	assert_not_null(GameData.get_uniform(GameData.default_look.uniform))


func test_scouts_and_beige_pios_wear_the_same_shirt() -> void:
	var scouts: UniformData = GameData.get_uniform("pfadi")
	var pios: UniformData = GameData.get_uniform("pio_beige")
	assert_eq([pios.shirt_color, pios.trim_color, pios.has_pattern, pios.extra_meshes],
		[scouts.shirt_color, scouts.trim_color, scouts.has_pattern, scouts.extra_meshes])


func test_only_an_earned_step_is_on_the_sleeve() -> void:
	var figure: PlayerVisual = _figure()
	for uniform: UniformData in GameData.get_all_uniforms():
		figure.look = CharacterLook.from_dict({"uniform": uniform.id})
		assert_false(_mesh(figure, "Uniform_Emblem").visible, "%s: die Uniform allein bringt kein Abzeichen" % uniform.id)
	figure.look = CharacterLook.from_dict({"uniform": "pfadi", "step_badge": "pfadi_etappe_2"})
	assert_true(_mesh(figure, "Uniform_Emblem").visible)
	assert_eq((_mesh(figure, "Uniform_Emblem").material_override as StandardMaterial3D).albedo_texture, GameData.get_badge("pfadi_etappe_2").icon)
	assert_eq(CharacterLook.from_dict({"step_badge": "pfadi_kueche"}).step_badge, "", "nur Etappen")
	assert_eq(CharacterLook.from_dict({"step_badge": 7}).step_badge, "")


func test_sleeve_shows_the_highest_step_of_the_stage() -> void:
	var state := PlayerState.new(5, 10)
	assert_eq(state.get_step_badge("wolf"), "", "am Anfang leer")
	state.progression.badges.assign(["wolf_etappe_2", "wolf_etappe_1", "wolf_feuer", "pio_etappe_1"])
	assert_eq(state.get_step_badge("wolf"), "wolf_etappe_2")
	assert_eq(state.get_step_badge("pfadi"), "")
	assert_eq(state.get_step_badge("pio_beige"), "pio_etappe_1")
	assert_eq(state.get_step_badge("pio_rot"), "pio_etappe_1", "beide Hemden der Pios")
	assert_eq(state.fit_look(CharacterLook.from_dict({"uniform": "pfadi", "step_badge": "wolf_etappe_3"})).step_badge, "wolf_etappe_2",
		"gemogelt")


func test_uniform_colors_the_scout_shirt() -> void:
	var figure: PlayerVisual = _figure()
	var other: PlayerVisual = _figure()
	figure.look = CharacterLook.from_dict({"uniform": "pio_rot"})
	other.look = CharacterLook.from_dict({"uniform": "wolf"})
	assert_eq(_color(figure, "pfadihemd_lang", &"shirt_color"), GameData.get_uniform("pio_rot").shirt_color)
	assert_eq(_color(figure, "pfadihemd_lang", &"pattern_strength"), 1.0, "extra Design")
	assert_eq(_color(other, "pfadihemd_kurz", &"shirt_color"), GameData.get_uniform("wolf").shirt_color)
	assert_eq(_color(other, "pfadihemd_lang", &"pattern_strength"), 0.0)
	assert_true(_mesh(figure, "Uniform_Cord").visible, "Schulterschnur der Pios")
	assert_false(_mesh(other, "Uniform_Cord").visible)
	assert_true(_mesh(other, "Uniform_Trim").visible)
	other.look = CharacterLook.from_dict({"uniform": "wolf", "step_badge": "wolf_etappe_1", "garments": {"oberteil": "tshirt"}})
	assert_false(_mesh(other, "Uniform_Emblem").visible, "nur am Pfadihemd")
	assert_false(_mesh(other, "Uniform_Trim").visible)


func test_uniform_and_eyes_survive_saving_and_foreign_values() -> void:
	var look: CharacterLook = CharacterLook.from_dict({"uniform": "rover", "eyes": 3})
	var again: CharacterLook = CharacterLook.from_dict(JSON.parse_string(JSON.stringify(look.to_dict())))
	assert_eq([again.uniform, again.eyes], ["rover", 3])
	var foreign: CharacterLook = CharacterLook.from_dict({"uniform": "general", "eyes": 99})
	assert_eq([foreign.uniform, foreign.eyes], [GameData.default_look.uniform, 0], "fremd oder alt")
	look.step_badge = "rover_etappe_1"
	ClientProfile.set_look(look)
	assert_eq([ClientProfile.get_look().uniform, ClientProfile.get_look().step_badge], ["rover", ""], "Verdientes steht nicht im Profil")


# Eine Person ausserhalb des Spiels, wie sie das Startmenü vom Server bekommt.
func _person(stage: String, look: Dictionary = {}) -> PlayerState:
	var person := PlayerState.new(7, 10)
	person.progression.stage = stage
	person.look = CharacterLook.from_dict(look)
	return person


func _panel(person: PlayerState) -> LookPanel:
	var panel := LookPanel.new()
	panel.person = person
	add_child_autofree(panel)
	panel.refresh()
	return panel


func test_uniform_follows_the_stage() -> void:
	for stage: String in BadgeData.STAGES:
		var person: PlayerState = _person(stage, {"uniform": "rover", "step_badge": "rover_etappe_1"})
		var worn: CharacterLook = person.worn_look()
		assert_eq(GameData.get_uniform(worn.uniform).stage, stage, "gewünscht war Rover")
		assert_eq(worn.step_badge, "")
	var pio: PlayerState = _person("pio", {"uniform": "pio_rot"})
	assert_eq(pio.worn_look().uniform, "pio_rot", "Pios wählen zwischen Beige und Rot")
	var again := PlayerState.new(8, 10)
	again.load_from_dict(JSON.parse_string(JSON.stringify(pio.to_dict())))
	assert_eq(again.worn_look().to_dict(), pio.worn_look().to_dict(), "steht im Spielstand")
	assert_null(PlayerState.new(9, 10).look, "am Anfang noch nichts gewählt")


func test_only_pios_choose_between_uniforms() -> void:
	var panel: LookPanel = _panel(_person("wolf"))
	panel._show_uniforms()
	assert_eq(panel.find_children("Uniform_*", "Button", true, false).size(), 0, "als Wölfli gibt es nichts zu wählen")
	assert_not_null(panel.find_child("Uniform_wolf", true, false))
	panel = _panel(_person("pio", {"garments": {"oberteil": "tshirt"}}))
	panel._show_uniforms()
	assert_eq(panel.find_children("Uniform_*", "Button", true, false).size(), 2)
	(panel.find_child("Uniform_pio_rot", true, false) as Button).pressed.emit()
	assert_eq(panel.get_look().uniform, "pio_rot")
	assert_eq(panel.get_look().garments[&"oberteil"], "pfadihemd_lang", "sonst sähe man die Wahl nicht")


func _wheel(panel: LookPanel, button_index: MouseButton, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.pressed = true
	event.position = at
	panel._on_preview_input(event)


func _finger(panel: LookPanel, index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	panel._on_preview_input(event)


func test_preview_zooms_with_the_wheel_and_two_fingers() -> void:
	var panel: LookPanel = _panel(_person("wolf"))
	panel.show()
	var camera: Camera3D = panel._camera
	panel._focus(LookPanel.VIEW_BODY)
	panel._stop_camera()
	camera.position = Vector3(0, LookPanel.VIEW_BODY.x, LookPanel.VIEW_BODY.y)
	var head := Vector2(panel.preview_size.x / 2.0, panel.preview_size.y * 0.2)
	var height := func() -> float: return camera.position.y + (0.5 - head.y / panel.preview_size.y) * panel._visible_height()
	var before: float = height.call()
	for _step: int in 6:
		_wheel(panel, MOUSE_BUTTON_WHEEL_UP, head)
	assert_lt(camera.position.z, LookPanel.VIEW_BODY.y * 0.5, "näher")
	assert_almost_eq(height.call(), before, 0.05, "die Stelle unter der Maus bleibt")
	for _step: int in 40:
		_wheel(panel, MOUSE_BUTTON_WHEEL_UP, head)
	assert_almost_eq(camera.position.z, LookPanel.ZOOM_NEAR, 0.001, "nicht durch die Figur hindurch")
	for _step: int in 60:
		_wheel(panel, MOUSE_BUTTON_WHEEL_DOWN, head)
	assert_almost_eq(camera.position.z, LookPanel.ZOOM_FAR, 0.001)

	var turn: float = panel._figure.rotation.y
	_finger(panel, 0, Vector2(120, 200), true)
	_finger(panel, 1, Vector2(120, 260), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(120, 380)
	panel._on_preview_input(drag)
	assert_almost_eq(camera.position.z, LookPanel.ZOOM_FAR / 3.0, 0.01, "Finger dreimal so weit auseinander")
	var mouse := InputEventMouseMotion.new()  # Godot macht aus dem ersten Finger auch eine Maus
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
	mouse.relative = Vector2(50, 0)
	panel._on_preview_input(mouse)
	assert_eq(panel._figure.rotation.y, turn, "beim Zoomen dreht sich nichts")
	_finger(panel, 0, Vector2.ZERO, false)
	_finger(panel, 1, Vector2.ZERO, false)
	panel._on_preview_input(mouse)
	assert_ne(panel._figure.rotation.y, turn, "mit einem Finger schon")


func test_window_reports_when_it_closes() -> void:
	var person: PlayerState = _person("wolf")
	var panel: LookPanel = _panel(person)
	panel.show()
	watch_signals(panel)
	for button: Node in panel.find_children("*", "Button", true, false):
		if (button as Button).text == "Haare":
			(button as Button).button_pressed = true
	for button: Node in panel.find_children("*", "Button", true, false):
		if (button as Button).tooltip_text == "Dutt":
			(button as Button).pressed.emit()
	assert_eq(panel.get_look().hair, "dutt")
	assert_signal_not_emitted(panel, "look_chosen", "noch ist das Fenster offen")
	panel.hide()
	assert_signal_emit_count(panel, "look_chosen", 1)
	panel.show()
	panel.hide()
	assert_signal_emit_count(panel, "look_chosen", 1, "ohne Änderung keine Meldung")


# Jede Wahl trägt immer Oberteil und Hose oder Rock, egal was in den Daten steht.
func test_figure_is_always_dressed() -> void:
	var figure: PlayerVisual = _figure()
	for gender: int in GameData.look_options.gender_names.size():
		figure.look = CharacterLook.from_dict({"gender": gender, "garments": {"oberteil": "", "unterteil": ""}})
		for slot: StringName in [&"oberteil", &"unterteil"]:
			assert_true(_mesh(figure, figure.look.garments[slot]).visible, "Geschlecht %d: %s" % [gender, slot])


# Kinder der Wolfstufe sehen alle gleich aus. Danach wachsen sie Stufe für Stufe, der Stoff darüber immer genau gleich viel.
func test_gender_shows_only_from_the_second_stage_on() -> void:
	var figure: PlayerVisual = _figure()
	var options: LookOptions = GameData.look_options
	var last: float = -1.0
	for uniform: UniformData in [GameData.get_uniform("wolf"), GameData.get_uniform("pfadi"), GameData.get_uniform("pio_rot"), GameData.get_uniform("rover")]:
		var growth: float = options.stage_growth[uniform.stage]
		assert_gt(growth, last, uniform.id)
		last = growth
		for gender: int in options.gender_names.size():
			figure.look = CharacterLook.from_dict({"gender": gender, "uniform": uniform.id, "garments": {"oberteil": "tshirt"}})
			for mesh_name: String in ["tshirt", "wanderhose_lang", "Bund_wanderhose_lang", "guertel_lilie"]:
				var mesh: MeshInstance3D = _mesh(figure, mesh_name)
				var broad: int = mesh.find_blend_shape_by_name("broad")
				if broad >= 0:  # Bund und Gürtel sitzen bei jeder Breite gleich
					assert_almost_eq(mesh.get_blend_shape_value(broad), options.gender_builds[gender] * growth, 0.001)
				assert_almost_eq(mesh.get_blend_shape_value(mesh.find_blend_shape_by_name("curvy")), options.gender_curves[gender] * growth, 0.001)
	assert_eq(options.stage_growth["wolf"], 0.0)
	assert_eq(CharacterLook.from_dict({"gender": 1}).to_dict()["gender"], 1)
	assert_eq(CharacterLook.from_dict({"gender": 7}).gender, GameData.default_look.gender, "fremder Wert")
	assert_eq(CharacterLook.from_dict({}).gender, GameData.default_look.gender, "Profil von früher")


func test_trousers_skirts_and_lenses_can_be_dyed() -> void:
	var options: LookOptions = GameData.look_options
	for garment: GarmentData in GameData.get_garments_for(&"unterteil"):
		assert_eq(garment.dye, "cloth", garment.id)
	for garment: GarmentData in GameData.get_garments_for(&"augen"):
		assert_eq(garment.dye, "lens", garment.id)
	var first: PlayerVisual = _figure()
	var second: PlayerVisual = _figure()
	var worn: Dictionary = {"unterteil": "chino", "augen": "brille_pilot"}
	first.look = CharacterLook.from_dict({"garments": worn, "colors": {"unterteil": 3, "augen": 4}})
	second.look = CharacterLook.from_dict({"garments": worn})
	assert_eq(_color(first, "chino", &"dye_color"), options.cloth_colors[3])
	assert_eq((_color(second, "chino", &"dye_color") as Color).a, 0.0, "die andere Figur bleibt ungefärbt")
	assert_eq(_color(first, "brille_pilot_glas", &"lens_color"), options.lens_colors[4])
	assert_eq(_color(second, "brille_pilot_glas", &"lens_color"), GameData.get_garment("brille_pilot").lens_color)
	assert_eq(CharacterLook.from_dict(JSON.parse_string(JSON.stringify(first.look.to_dict()))).colors, first.look.colors)
	var foreign: CharacterLook = CharacterLook.from_dict({"garments": worn, "colors": {"unterteil": 99, "augen": "rot", "schuhe": 1}})
	assert_true(foreign.colors.is_empty(), "fremde Farben fallen weg: %s" % str(foreign.colors))


# Auch das dunkelste Glas lässt Licht durch.
func test_lenses_stay_see_through() -> void:
	assert_gt(float(PlayerVisual.LENS_MATERIAL.shader.get_code().get_slice("clearest : hint_range(0.0, 1.0) = ", 1).to_float()), 0.15)
	for color: Color in GameData.look_options.lens_colors:
		assert_lt(color.a, 1.0)


# Der Gürtel läuft durch Ösen: Ohne Ösen oder unter einem langen Oberteil sieht man ihn nicht. Sieht man ihn, steckt das Hemd in der Hose.
func test_belt_needs_loops_and_hides_under_long_tops() -> void:
	var figure: PlayerVisual = _figure()
	for garment: GarmentData in GameData.get_garments_for(&"oberteil"):
		figure.look = CharacterLook.from_dict({"garments": {"oberteil": garment.id, "unterteil": "jeans", "guertel": "guertel_lilie"}})
		assert_eq(_mesh(figure, "guertel_lilie").visible, not garment.covers_belt, garment.id)
		assert_eq(_mesh(figure, "Bund_jeans").visible, not garment.covers_belt, garment.id)
		var top: MeshInstance3D = _mesh(figure, garment.id)
		if not garment.covers_belt:
			assert_eq(top.get_blend_shape_value(top.find_blend_shape_by_name("tucked")), 1.0, garment.id)
	for garment: GarmentData in GameData.get_garments_for(&"unterteil"):
		figure.look = CharacterLook.from_dict({"garments": {"oberteil": "tshirt", "unterteil": garment.id, "guertel": "guertel_lilie"}, "colors": {"unterteil": 3}})
		var has_loops: bool = not garment.waistband.is_empty()
		assert_eq(_mesh(figure, "guertel_lilie").visible, has_loops, garment.id)
		if has_loops:
			assert_eq(_color(figure, garment.waistband, &"dye_color"), GameData.look_options.cloth_colors[3], "der Bund hat die Farbe der Hose")
			assert_eq(_color(figure, garment.waistband, &"dye_tone"), garment.dye_tone)
		else:
			var shirt: MeshInstance3D = _mesh(figure, "tshirt")
			assert_eq(shirt.get_blend_shape_value(shirt.find_blend_shape_by_name("tucked")), 0.0, garment.id)


func test_skirt_swings_and_comes_to_rest() -> void:
	var figure: PlayerVisual = _figure()
	figure.look = CharacterLook.from_dict({"garments": {"unterteil": "jeans"}})
	assert_null(figure.get_node_or_null("ClothSway"), "Hosen schwingen nicht")
	figure.look = CharacterLook.from_dict({"garments": {"unterteil": "faltenrock"}})
	var sway := figure.get_node("ClothSway") as ClothSway
	sway.set_process(false)
	for _step: int in 40:
		figure.position.z -= 0.1                     # 6 m/s nach −Z
		sway.step(1.0 / 60.0)
	assert_gt(sway.get_sway().z, 0.02, "beim Rennen bleibt der Saum zurück")
	assert_lt(sway.get_sway().length(), ClothSway.CONFIG.most * 1.6, "aber nicht beliebig weit")
	var swings: Array[float] = []
	for _step: int in 300:
		sway.step(1.0 / 60.0)
		swings.append(sway.get_sway().z)
	assert_lt(swings.min(), swings[-1], "schwingt nach dem Anhalten durch")
	assert_almost_eq(sway.get_sway().length(), 0.03, 0.03, "danach bewegt ihn nur noch der Wind")
	assert_eq(_color(figure, "faltenrock", &"sway"), figure.global_basis.inverse() * sway.get_sway())
	for garment_id: String in ["wanderrock", "faltenrock", "jeansrock", "langer_rock"]:
		figure.look = CharacterLook.from_dict({"garments": {"unterteil": garment_id}})
		assert_true(ClothSway.is_needed_for(_mesh(figure, garment_id)), garment_id)


# Kleider und Frisuren, die niemand trägt, belegen keinen Speicher. Beim Umziehen sind sie wieder da, samt Haarfarbe.
func test_figure_only_keeps_what_it_wears() -> void:
	var figure: PlayerVisual = _figure()
	figure.look = CharacterLook.from_dict({"hair": "bob", "hair_color": 3, "garments": {"unterteil": "jeans"}})
	assert_null(_mesh(figure, "Hair_iro").mesh)
	assert_null(_mesh(figure, "faltenrock").mesh)
	assert_not_null(_mesh(figure, "jeans").mesh)
	figure.look = CharacterLook.from_dict({"hair": "iro", "hair_color": 3, "garments": {"unterteil": "faltenrock"}})
	assert_null(_mesh(figure, "Hair_bob").mesh)
	figure.look = CharacterLook.from_dict({"hair": "bob", "hair_color": 5, "garments": {"unterteil": "jeans"}})
	var hair: MeshInstance3D = _mesh(figure, "Hair_bob")
	assert_eq(hair.mesh, figure.get_model("Hair_bob"))
	var own := hair.get_surface_override_material(0) as ShaderMaterial
	assert_eq(own.get_shader_parameter(&"hair_color"), GameData.look_options.hair_colors[5], "eigene Haarfarbe auch nach dem Wechsel")


# Jede Uniform zeigt ihre Hemden in der eigenen Farbe.
func test_shirt_pictures_match_the_stage() -> void:
	for uniform: UniformData in GameData.get_all_uniforms():
		for garment_id: String in ["pfadihemd_kurz", "pfadihemd_lang"]:
			var garment: GarmentData = GameData.get_garment(garment_id)
			var is_beige: bool = uniform.shirt_color.is_equal_approx(GameData.get_uniform("pfadi").shirt_color)
			assert_eq(uniform.icon_of(garment) == garment.icon, is_beige, "%s: %s" % [uniform.id, garment_id])
