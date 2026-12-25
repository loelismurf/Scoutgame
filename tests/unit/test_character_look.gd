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


func test_dressed_figure_stays_within_triangle_budget() -> void:
	var budgets := load(PolygonBudgets.MAIN_PATH) as PolygonBudgets
	var figure: PlayerVisual = _figure()
	assert_lte(_visible_triangles(figure), budgets.dressed_figure, "Standard-Aussehen")
	var options: LookOptions = GameData.look_options
	var heaviest: Dictionary = {"hair": "", "garments": {}}
	var most: int = 0
	for hair_id: String in options.hair_ids:
		var count: int = _triangles(_mesh(figure, PlayerVisual.HAIR_PREFIX + hair_id))
		if count > most:
			most = count
			heaviest["hair"] = hair_id
	for slot: StringName in options.slots:
		most = 0
		for garment: GarmentData in GameData.get_garments_for(slot):
			var count: int = 0
			for mesh_name: String in garment.get_mesh_names():
				count += _triangles(_mesh(figure, mesh_name))
			if count > most:
				most = count
				heaviest["garments"][String(slot)] = garment.id
	figure.look = CharacterLook.from_dict(heaviest)
	assert_lte(_visible_triangles(figure), budgets.dressed_figure_most, "aufwendigstes Aussehen: %s" % heaviest)


func _visible_triangles(figure: PlayerVisual) -> int:
	var total: int = 0
	for child: Node in figure.get_node(PlayerVisual.SKELETON_PATH).get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).visible:
			total += _triangles(child as MeshInstance3D)
	return total


func _triangles(mesh: MeshInstance3D) -> int:
	@warning_ignore("integer_division")
	return mesh.mesh.get_faces().size() / 3


func test_options_are_complete() -> void:
	var options: LookOptions = GameData.look_options
	assert_eq(options.body_names.size(), options.body_shapes.size())
	assert_eq(options.hair_names.size(), options.hair_ids.size())
	assert_eq(options.hair_icons.size(), options.hair_ids.size())
	assert_eq(options.slot_names.size(), options.slots.size())
	assert_eq(CharacterLook.from_dict(GameData.default_look.to_dict()).to_dict(), GameData.default_look.to_dict(),
		"Standard-Aussehen ist gültig")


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
		assert_not_null(uniform.emblem, uniform.id)
		assert_false(uniform.display_name.is_empty(), uniform.id)
		for mesh_name: String in uniform.extra_meshes:
			assert_not_null(_mesh(figure, mesh_name), "%s: Netz %s" % [uniform.id, mesh_name])
	for stage: String in BadgeData.STAGES:
		assert_true(stage in stages, stage)
	assert_not_null(GameData.get_uniform(GameData.default_look.uniform))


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
	assert_true(_mesh(other, "Uniform_Emblem").visible)
	other.look = CharacterLook.from_dict({"uniform": "wolf", "garments": {"oberteil": "tshirt"}})
	assert_false(_mesh(other, "Uniform_Emblem").visible, "nur am Pfadihemd")
	assert_false(_mesh(other, "Uniform_Trim").visible)


func test_uniform_and_eyes_survive_saving_and_foreign_values() -> void:
	var look: CharacterLook = CharacterLook.from_dict({"uniform": "rover", "eyes": 3})
	var again: CharacterLook = CharacterLook.from_dict(JSON.parse_string(JSON.stringify(look.to_dict())))
	assert_eq([again.uniform, again.eyes], ["rover", 3])
	var foreign: CharacterLook = CharacterLook.from_dict({"uniform": "general", "eyes": 99})
	assert_eq([foreign.uniform, foreign.eyes], [GameData.default_look.uniform, 0], "fremd oder alt")


func test_choosing_a_uniform_puts_on_the_shirt() -> void:
	var look: CharacterLook = CharacterLook.from_dict({"garments": {"oberteil": "tshirt"}})
	ClientProfile.set_look(look)
	var panel := LookPanel.new()
	add_child_autofree(panel)
	panel.refresh()
	panel._show_uniforms()
	(panel.find_child("Uniform_rover", true, false) as Button).pressed.emit()
	assert_eq(panel.get_look().uniform, "rover")
	assert_eq(panel.get_look().garments[&"oberteil"], "pfadihemd_lang")


func test_window_saves_when_it_closes() -> void:
	var panel := LookPanel.new()
	add_child_autofree(panel)
	panel.refresh()
	panel.show()
	watch_signals(Events)
	for button: Node in panel.find_children("*", "Button", true, false):
		if (button as Button).text == "Haare":
			(button as Button).button_pressed = true
	for button: Node in panel.find_children("*", "Button", true, false):
		if (button as Button).tooltip_text == "Dutt":
			(button as Button).pressed.emit()
	assert_eq(panel.get_look().hair, "dutt")
	assert_ne(ClientProfile.get_look().hair, "dutt", "noch nicht gespeichert")
	panel.hide()
	assert_eq(ClientProfile.get_look().hair, "dutt")
	assert_signal_emit_count(Events, "look_changed", 1)
	panel.show()
	panel.hide()
	assert_signal_emit_count(Events, "look_changed", 1, "ohne Änderung keine Meldung")
