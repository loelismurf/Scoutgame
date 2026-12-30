# Touch-Steuerung (E-159): Stick, Wischen und Knöpfe mit künstlichen Fingern.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const TEST_SETTINGS: String = "user://test_touch.cfg"
const SCREEN: Vector2i = Vector2i(1280, 720)
const WALK: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]

var _main: Node
var _player: Player
var _hud: Hud
var _rig: CameraRig
var _touch: TouchControls
var _root: Control
var _stick: TouchStick
var _size_before: Vector2i
var _path_before: String
var _gut_layer: CanvasLayer


func before_all() -> void:
	InputMode.settings.path = TEST_SETTINGS
	SaveSession.enabled = false
	_path_before = Graphics.settings_path
	Graphics.settings_path = TEST_SETTINGS
	# Ohne Bildschirm ist das Fenster winzig, und Berührungen daneben zählen nicht.
	_size_before = get_window().size
	get_window().size = SCREEN
	# Das Fenster von GUT liegt über allem und finge die Finger in der rechten Hälfte ab.
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer.hide()
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_hud = _main.get_node("HUD")
	_rig = _player.get_camera_rig()
	_touch = _main.get_node("TouchControls")
	_root = _touch.get_node("Root")
	_stick = _root.get_node("Stick")
	await wait_physics_frames(5)


func after_all() -> void:
	InputMode.settings.reset()
	InputMode.settings.path = TouchSettings.SETTINGS_PATH
	InputMode.set_touch(false)
	Graphics.settings_path = _path_before
	DirAccess.remove_absolute(TEST_SETTINGS)
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()
	get_window().size = _size_before
	if _gut_layer != null:
		_gut_layer.show()


func before_each() -> void:
	InputMode.set_touch(true)
	await wait_process_frames(3)


func after_each() -> void:
	_hud.close_panel()
	for finger: int in 3:
		await _touch_at(finger, _free_place(), false)


# ---------------------------------------------------------------------------------------------- Finger

func _touch_at(finger: int, place: Vector2, is_down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = place
	event.pressed = is_down
	Input.parse_input_event(event)
	await wait_process_frames(2)


func _drag(finger: int, place: Vector2, way: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = place
	event.relative = way
	Input.parse_input_event(event)
	await wait_process_frames(2)


# Freie Stelle in der Mitte: kein Knopf, kein Stick.
func _free_place() -> Vector2:
	return Vector2(SCREEN) * Vector2(0.55, 0.4)


func _button(node_name: String) -> TouchButton:
	return _root.get_node(node_name) as TouchButton


func _center(node_name: String) -> Vector2:
	return _button(node_name).get_global_rect().get_center()


func _stick_center() -> Vector2:
	return _stick.get_global_rect().get_center()


func _walk_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


# ---------------------------------------------------------------------------------------------- Umschalten

func test_controls_follow_the_input_in_use() -> void:
	assert_true(_root.visible)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F24
	key.pressed = true
	Input.parse_input_event(key)
	await wait_process_frames(2)
	assert_false(InputMode.is_touch, "eine Taste schaltet zurück")
	assert_false(_root.visible)
	await _touch_at(0, _free_place(), true)
	assert_true(InputMode.is_touch, "der erste Finger schaltet ein")
	assert_true(_root.visible)


func test_typing_keeps_the_touch_controls() -> void:
	var field := LineEdit.new()
	add_child_autofree(field)
	field.grab_focus()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	Input.parse_input_event(key)
	await wait_process_frames(2)
	assert_true(InputMode.is_touch, "die Bildschirmtastatur schickt auch Tasten")


# ---------------------------------------------------------------------------------------------- Gehen und umsehen

func test_three_fingers_walk_look_and_jump() -> void:
	var yaw: float = _rig.rotation.y
	await _touch_at(0, _stick_center(), true)
	await _drag(0, _stick_center() + Vector2(0, -100), Vector2(0, -100))
	assert_almost_eq(_walk_vector().y, -1.0, 0.05, "der Stick geht vorwärts")
	await _touch_at(1, _free_place(), true)
	await _drag(1, _free_place() + Vector2(50, 0), Vector2(50, 0))
	assert_almost_eq(angle_difference(yaw, _rig.rotation.y), -deg_to_rad(50.0 * TouchControls.CONFIG.look_degrees_per_px), 0.01, "Wischen dreht")
	await _touch_at(2, _center("Jump"), true)
	assert_true(Input.is_action_pressed(&"jump"), "der dritte Finger springt")
	assert_almost_eq(_walk_vector().y, -1.0, 0.05, "der Stick bleibt")
	await _touch_at(2, _center("Jump"), false)
	assert_false(Input.is_action_pressed(&"jump"))
	await _touch_at(0, _stick_center(), false)
	assert_eq(_walk_vector(), Vector2.ZERO, "losgelassen steht man still")


func test_figure_really_walks() -> void:
	var before: Vector3 = _player.global_position
	await _touch_at(0, _stick_center(), true)
	await _drag(0, _stick_center() + Vector2(0, -100), Vector2(0, -100))
	await wait_physics_frames(30)
	assert_gt(before.distance_to(_player.global_position), 0.5)


func test_pushing_past_the_ring_runs() -> void:
	var radius: float = TouchControls.CONFIG.stick_size / 2.0
	await _touch_at(0, _stick_center(), true)
	await _drag(0, _stick_center() + Vector2(0, -radius), Vector2(0, -radius))
	assert_false(Input.is_action_pressed(&"sprint"), "am Rand des Rings geht man")
	await _drag(0, _stick_center() + Vector2(0, -radius * 1.5), Vector2(0, -radius * 0.5))
	assert_true(Input.is_action_pressed(&"sprint"), "darüber hinaus rennt man")
	await _drag(0, _stick_center() + Vector2(0, -radius * 0.8), Vector2(0, radius * 0.7))
	assert_false(Input.is_action_pressed(&"sprint"), "zurückgezogen geht man wieder")


func test_running_stops_with_toggled_holds() -> void:
	var settings_before: String = Accessibility.settings_path
	Accessibility.settings_path = TEST_SETTINGS
	Accessibility.set_toggle_holds(true)
	var radius: float = TouchControls.CONFIG.stick_size / 2.0
	await _touch_at(0, _stick_center(), true)
	for round_number: int in 2:
		await _drag(0, _stick_center() + Vector2(0, -radius * 1.5), Vector2(0, -radius))
		assert_true(Accessibility.is_held(&"sprint"), "Runde %d: rennt" % round_number)
		await _drag(0, _stick_center() + Vector2(0, -radius * 0.8), Vector2(0, radius))
		assert_false(Accessibility.is_held(&"sprint"), "Runde %d: geht" % round_number)
	Accessibility.set_toggle_holds(false)
	Accessibility.settings_path = settings_before


func test_two_fingers_zoom() -> void:
	var before: float = _rig._distance
	var yaw: float = _rig.rotation.y
	await _touch_at(0, _free_place(), true)
	await _touch_at(1, _free_place() + Vector2(100, 0), true)
	await _drag(1, _free_place() + Vector2(170, 0), Vector2(70, 0))
	assert_almost_eq(_rig._distance, before - 70.0 / TouchControls.CONFIG.zoom_px_per_meter, 0.01, "auseinander = näher")
	assert_almost_eq(_rig.rotation.y, yaw, 0.001, "dabei dreht sich nichts")


# ---------------------------------------------------------------------------------------------- Nichts Ungewolltes

func test_looking_around_clicks_nothing_in_the_world() -> void:
	var clicks: Array[InputEvent] = []
	var spy := ClickSpy.new()
	spy.clicks = clicks
	add_child_autofree(spy)
	await _touch_at(0, _free_place(), true)
	await _drag(0, _free_place() + Vector2(30, 0), Vector2(30, 0))
	await _touch_at(0, _free_place(), false)
	assert_eq((_root.get_node("LookArea") as Control).size, _root.size, "die Wischfläche deckt alles ab")
	assert_eq(clicks.size(), 0, "kein unechter Mausklick kommt in der Welt an – er würde sonst bauen")
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "die Maus wird nicht eingefangen")


func test_opening_a_window_lets_everything_go() -> void:
	var radius: float = TouchControls.CONFIG.stick_size / 2.0
	await _touch_at(0, _stick_center(), true)
	await _drag(0, _stick_center() + Vector2(0, -radius * 1.5), Vector2(0, -radius * 1.5))
	await _touch_at(1, _center("Interact"), true)
	_hud.open_panel(_hud.find_child("JournalPanel", true, false) as MenuPanel)
	await wait_process_frames(3)
	assert_false(_root.visible, "hinter einem Fenster gibt es keine Knöpfe")
	for action: StringName in WALK + [&"sprint", &"interact"] as Array[StringName]:
		assert_false(Input.is_action_pressed(action), "%s ist losgelassen" % action)
	_hud.close_panel()
	await wait_process_frames(3)
	assert_true(_root.visible)
	assert_eq(_walk_vector(), Vector2.ZERO, "danach geht die Figur nicht von selbst weiter")


func test_open_map_leaves_only_the_stick() -> void:
	_hud.open_panel(_hud.find_child("MapPanel", true, false) as MenuPanel)
	await wait_process_frames(2)
	assert_true(_stick.is_visible_in_tree(), "mit offener Karte geht man weiter")
	assert_false(_button("Interact").is_visible_in_tree(), "unter der Karte liegt kein Knopf")
	_hud.close_panel()
	await wait_process_frames(2)
	assert_true(_button("Interact").is_visible_in_tree())


# ---------------------------------------------------------------------------------------------- Knöpfe je Situation

func _shown() -> Array[String]:
	var names: Array[String] = []
	for button: Node in _root.get_children():
		if button is TouchButton and (button as TouchButton).is_visible_in_tree():
			names.append(String(button.name))
	names.sort()
	return names


## Alle sichtbaren Knöpfe liegen ganz auf dem Bildschirm und nicht aufeinander.
func _assert_free_places(situation: String) -> void:
	var shown: Array[String] = _shown()
	for index: int in shown.size():
		var rect: Rect2 = _button(shown[index]).get_global_rect()
		assert_true(Rect2(Vector2.ZERO, _root.size).encloses(rect), "%s: %s ist ganz zu sehen" % [situation, shown[index]])
		assert_false(rect.intersects(_stick.get_global_rect()), "%s: %s liegt nicht auf dem Stick" % [situation, shown[index]])
		for other: int in range(index + 1, shown.size()):
			assert_false(rect.intersects(_button(shown[other]).get_global_rect()), "%s: %s und %s" % [situation, shown[index], shown[other]])


func test_on_foot_only_useful_buttons() -> void:
	assert_eq(_shown(), ["Interact", "Jump", "Menu"] as Array[String])
	Server.get_state(Server.LOCAL_PLAYER_ID).inventory.add("taschenlampe", 1)
	await wait_seconds(0.4)
	assert_eq(_shown(), ["Interact", "Jump", "Menu", "ToggleFlashlight"] as Array[String], "mit Lampe kommt ihr Knopf dazu")
	_assert_free_places("zu Fuss")
	await _tap(_center("ToggleFlashlight"))
	assert_true(_player.has_light(), "und schaltet sie ein")
	Server.get_state(Server.LOCAL_PLAYER_ID).inventory.remove("taschenlampe", 1)
	Client.inventory_changed.emit()
	await wait_seconds(0.4)
	assert_false(_shown().has("ToggleFlashlight"))


func test_diving_with_fingers() -> void:
	var land: Transform3D = _player.global_transform
	var world: GameWorld = _main.get_node("World")
	var place := Vector3(210, 0, 95)  # Mitte des Birkensees
	place.y = world.streamer.sampler.lake_level_at(place.x, place.z) - _player.config.float_depth
	_player.restore_transform(place, 0.0)
	await wait_physics_frames(10)
	assert_eq(_shown(), ["Dive", "Interact", "Jump", "Menu"] as Array[String])
	_assert_free_places("im Wasser")
	await _touch_at(0, _center("Dive"), true)
	await wait_physics_frames(60)
	assert_true(_player.is_diving(), "halten taucht ab")
	assert_eq(_button("Jump").text, tr("Auftauchen"))
	await _touch_at(0, _center("Dive"), false)
	assert_false(Input.is_action_pressed(&"dive"))
	_player.get_swimmer().breath = _player.config.breath_seconds
	_player.restore_transform(land.origin, 0.0)
	await wait_physics_frames(10)


func test_riding_with_fingers() -> void:
	var record := HorseRecord.new()
	_player._riding = RidingControl.new(_player, RiderFigure.new(), record)
	_touch.set_process(false)  # nur die Auswahl prüfen; echtes Reiten: test_riding.gd
	_player.set_physics_process(false)
	_touch._update_buttons()
	assert_eq(_shown(), ["Dive", "Interact", "Jump", "Menu", "Sprint"] as Array[String])
	assert_eq([_button("Sprint").text, _button("Dive").text, _button("Interact").text], [tr("Schneller"), tr("Langsamer"), tr("Absteigen")])
	_assert_free_places("auf dem Pferd")
	_player._riding.figure.free()
	_player._riding = null
	_player.set_physics_process(true)
	_touch.set_process(true)


func test_fishing_and_working_leave_one_big_button() -> void:
	_player.fishing.phase = Fishing.Phase.BITE
	_touch._update_buttons()
	assert_eq(_shown(), ["Interact", "Menu"] as Array[String])
	assert_eq(_button("Interact").text, tr("Anhauen"))
	_player.fishing.phase = Fishing.Phase.OFF
	_player.work_game.phase = WorkGame.Phase.SAW
	_touch._update_buttons()
	assert_eq(_shown(), ["Interact", "Menu"] as Array[String])
	_player.work_game.phase = WorkGame.Phase.OFF
	_touch._update_buttons()


func test_building_with_fingers() -> void:
	var placer := _player.get_node("BuildPlacer") as BuildPlacer
	placer.start(GameData.get_building("sitzbank"))
	await wait_physics_frames(3)
	assert_eq(_shown(), ["BuildCancel", "BuildConfirm", "BuildRotate"] as Array[String])
	_assert_free_places("beim Bauen")
	var turned: float = placer._rotation_deg
	await _tap(_center("BuildRotate"))
	assert_eq(placer._rotation_deg, turned + BuildPlacer.ROTATION_STEP_DEG)
	watch_signals(Client)
	placer._valid = true
	placer.set_physics_process(false)
	await _tap(_center("BuildConfirm"))
	assert_signal_emitted(Client, "request_finished", "Aufstellen fragt den Server")
	placer.set_physics_process(true)
	if placer.is_active():
		await _tap(_center("BuildCancel"))
	assert_false(_player.is_building(), "fertig")
	assert_true(_shown().has("Interact"))


func test_home_pieces_have_storey_buttons() -> void:
	var placer := _player.get_node("HomePlacer") as HomePlacer
	var structure: HomeElementData = null
	var furniture: HomeElementData = null
	for element: HomeElementData in GameData.homes.all_elements():
		if element.is_structure():
			structure = element
		else:
			furniture = element
	placer.start_piece(structure)
	_touch._update_buttons()
	assert_eq(_shown(), ["BuildCancel", "BuildConfirm", "BuildLevelDown", "BuildLevelUp", "BuildRotate"] as Array[String])
	_assert_free_places("im Heim")
	placer.start_piece(furniture)
	_touch._update_buttons()
	assert_false(_shown().has("BuildLevelUp"), "Möbel stehen, wo man hinschaut")
	placer.start_demolish()
	_touch._update_buttons()
	assert_eq(_shown(), ["BuildCancel", "BuildConfirm"] as Array[String])
	assert_eq(_button("BuildConfirm").text, tr("Abbauen"))
	await _tap(_center("BuildCancel"))
	assert_false(placer.is_active())


func test_photographing_with_fingers() -> void:
	PhotoAlbum.folder = "user://photos_touch_test/"
	var mode: PhotoMode = _main.get_node("PhotoMode")
	await _choose(&"toggle_photo")
	assert_true(mode.is_active)
	assert_false(_root.visible, "die gewöhnlichen Knöpfe sind weg")
	var buttons: Dictionary[StringName, TouchButton] = mode._touch._buttons
	for action: StringName in buttons:
		assert_true(buttons[action].is_visible_in_tree() and Rect2(Vector2.ZERO, _root.size).encloses(buttons[action].get_global_rect()), action)
	var yaw: float = mode._yaw
	await _touch_at(0, _free_place(), true)
	await _drag(0, _free_place() + Vector2(50, 0), Vector2(50, 0))
	assert_lt(mode._yaw, yaw, "wischen dreht")
	var fov: float = mode._camera.fov
	await _touch_at(1, _free_place() + Vector2(150, 0), true)
	await _drag(1, _free_place() + Vector2(290, 0), Vector2(140, 0))
	assert_lt(mode._camera.fov, fov, "zwei Finger auseinander: näher")
	for finger: int in 2:
		await _touch_at(finger, _free_place(), false)
	var height: float = mode._camera.global_position.y
	await _touch_at(0, buttons[&"jump"].get_global_rect().get_center(), true)
	await wait_process_frames(20)
	await _touch_at(0, buttons[&"jump"].get_global_rect().get_center(), false)
	assert_gt(mode._camera.global_position.y, height, "höher")
	await _tap(buttons[&"interact"].get_global_rect().get_center())
	assert_false(_player.get_visual().visible, "Figur versteckt")
	await _tap(buttons[&"release_mouse"].get_global_rect().get_center())
	assert_false(mode.is_active, "fertig")
	assert_true(_root.visible)
	PhotoAlbum.folder = PhotoAlbum.FOLDER


## Mit dem Finger gibt es kein Darüberfahren: zuerst auswählen, dann herstellen.
func test_first_choose_then_craft() -> void:
	var inventory: Inventory = Server.get_state(Server.LOCAL_PLAYER_ID).inventory
	var panel: CraftingPanel = _main.find_children("*", "CraftingPanel", true, false)[0]
	var recipe: RecipeData = GameData.get_recipes_for_station("werkbank").filter(func(one: RecipeData) -> bool: return one.required_skill.is_empty())[0]
	panel.show_station("werkbank", "Werkbank")
	_hud.open_panel(panel)
	await wait_process_frames(2)
	watch_signals(Client)
	panel._choose(recipe)
	assert_null(panel.find_child("StartButton", true, false), "ohne Material gibt es keinen Knopf")
	assert_eq(panel.shown_entry(), recipe, "aber die Angaben")
	for ingredient: ItemAmount in recipe.ingredients:
		inventory.add(ingredient.item.id, ingredient.amount)
	panel.update_tiles()
	(panel.find_child(recipe.id, true, false) as Button).pressed.emit()
	assert_signal_not_emitted(Client, "request_finished", "der erste Tipp stellt noch nichts her")
	(panel.find_child("StartButton", true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	# Der Server lehnt ab, weil die Figur nicht an der Werkbank steht. Hier zählt, dass der Knopf fragt.
	assert_signal_emitted(Client, "request_finished")
	assert_eq(get_signal_parameters(Client, "request_finished")[0], &"craft")
	for ingredient: ItemAmount in recipe.ingredients:
		inventory.remove(ingredient.item.id, ingredient.amount)


## Viele Knöpfe verschwinden, sobald man sie drückt («Fertig», «Absteigen»). Beim nächsten Mal müssen sie wieder gehen.
func test_button_works_again_after_vanishing_under_the_finger() -> void:
	var placer := _player.get_node("BuildPlacer") as BuildPlacer
	for round_number: int in 3:
		placer.start(GameData.get_building("sitzbank"))
		await wait_process_frames(3)
		await _tap(_center("BuildCancel"))
		assert_false(placer.is_active(), "Runde %d" % round_number)
		placer.cancel()


func test_long_words_fit_into_the_buttons() -> void:
	var button: TouchButton = _button("Dive")
	button.set_label("Donaudampfschiff ahoi")
	assert_eq(button.size.x, TouchControls.CONFIG.extra_size, "der Knopf bleibt gleich gross")
	assert_lt(button.get_theme_font_size("font_size"), TouchButton.FONT_SIZE, "die Schrift wird kleiner")


# ---------------------------------------------------------------------------------------------- Menü, Fenster, Chat

func _tap(place: Vector2) -> void:
	await _touch_at(0, place, true)
	await _touch_at(0, place, false)
	await wait_process_frames(2)


func _popup() -> TouchMenu:
	return _touch.get_node("Above/Popup") as TouchMenu


## Tippt auf «Menü» und dann auf einen Eintrag.
func _choose(action: StringName) -> void:
	await _tap(_center("Menu"))
	assert_true(_popup().visible, "das Menü klappt auf")
	var entry := _popup().find_child(String(action).to_pascal_case(), true, false) as Button
	assert_true(Rect2(Vector2.ZERO, _root.size).encloses(entry.get_global_rect()), "%s ist ganz zu sehen" % action)
	await _tap(entry.get_global_rect().get_center())
	assert_false(_popup().visible, "danach ist es wieder zu")


func test_menu_opens_every_window() -> void:
	var quest_log: QuestLog = Server.get_state(Server.LOCAL_PLAYER_ID).quest_log
	var quests_before: Dictionary = quest_log.to_dict()
	quest_log.load_from_dict({"completed": [Hud.TUTORIAL.map_quest]})  # ohne sie gibt es noch keine Karte
	var windows: Dictionary[StringName, String] = {
		&"toggle_inventory": "InventoryPanel", &"toggle_journal": "JournalPanel", &"toggle_map": "MapPanel", &"toggle_build_menu": "BuildMenuPanel",
		&"toggle_guild": "GuildPanel", &"toggle_group": "GroupPanel", &"toggle_profile": "ProfilePanel", &"release_mouse": "PauseMenuPanel"}
	for action: StringName in windows:
		await _choose(action)
		assert_not_null(_hud.get_open_panel(), windows[action])
		if _hud.get_open_panel() != null:
			assert_eq(String(_hud.get_open_panel().name), windows[action])
		_hud.close_panel()
		await wait_process_frames(2)
	quest_log.load_from_dict(quests_before)


func test_tapping_beside_the_menu_closes_it() -> void:
	await _tap(_center("Menu"))
	await _tap(Vector2(20, SCREEN.y - 20))
	assert_false(_popup().visible)
	assert_null(_hud.get_open_panel())


## Die Zurück-Taste von Android schliesst, was offen ist, und beendet nicht das Spiel.
func test_back_key_works_like_escape() -> void:
	assert_false(ProjectSettings.get_setting("application/config/quit_on_go_back"))
	await _tap(_center("Menu"))
	InputMode.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_process_frames(3)
	assert_false(_popup().visible, "zuerst klappt das Menü zu")
	assert_null(_hud.get_open_panel())
	InputMode.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_process_frames(3)
	assert_true((_hud.find_child("PauseMenuPanel", true, false) as MenuPanel).visible, "dann kommt das Pausenmenü")
	InputMode.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_process_frames(3)
	assert_null(_hud.get_open_panel(), "und geht wieder zu")
	assert_true(InputMode.is_touch)


func test_chat_stays_above_the_keyboard() -> void:
	var chat: ChatBox = _hud.get_chat_box()
	for number: int in 5:
		chat.show_info("Zeile %d" % number)
	await wait_process_frames(3)
	var shown: Array[Node] = chat._lines.get_children().filter(func(line: Label) -> bool: return line.visible)
	assert_eq(shown.size(), InputMode.TOUCH_CONFIG.chat_lines, "zu: nur die letzten Zeilen")
	assert_eq((shown[-1] as Label).text.right(7), "Zeile 4")
	assert_gte(chat.get_global_rect().position.y, _hud._quest_tracker.get_global_rect().position.y + _hud._quest_tracker.get_combined_minimum_size().y, "unter den Aufgaben")
	await _choose(&"chat_open")
	assert_true(chat.is_open)
	assert_false(_root.visible, "beim Schreiben sind die Knöpfe weg")
	assert_lt(chat._input_row.get_global_rect().end.y, SCREEN.y * InputMode.TOUCH_CONFIG.above_keyboard, "das Eingabefeld bleibt über der Tastatur")
	await _tap(chat._close_button.get_global_rect().get_center())
	assert_false(chat.is_open)
	assert_true(_root.visible)
	InputMode.set_touch(false)
	await wait_process_frames(2)
	assert_gt(chat.get_global_rect().end.y, SCREEN.y * 0.8, "am PC wieder unten links")
	assert_eq(chat._input_row.get_index(), chat.get_child_count() - 1, "und die Eingabe zuunterst")


## Das Pausenmenü besteht fast nur aus Knöpfen. Wischen über einen Knopf muss trotzdem rollen und darf ihn nicht drücken.
func test_swiping_over_buttons_scrolls_the_window() -> void:
	Input.emulate_touch_from_mouse = true  # nur so glaubt Godot am PC, es gebe einen Touchscreen
	Accessibility.settings_path = TEST_SETTINGS
	Accessibility.set_text_size(1.3)
	var pause := _hud.find_child("PauseMenuPanel", true, false) as MenuPanel
	_hud.open_panel(pause)
	await wait_process_frames(3)
	var button := pause._content.get_child(2) as Button
	watch_signals(button)
	# Künstliche Finger zählen in Bildpunkten des Fensters, nicht der vergrösserten Oberfläche.
	var start: Vector2 = button.get_global_rect().get_center() * 1.3
	await _touch_at(0, start, true)
	for step: int in 5:
		await _drag(0, start - Vector2(0, 20 * (step + 1)), Vector2(0, -20))
	await _touch_at(0, start - Vector2(0, 100), false)
	assert_gt(pause._frame_scroll.scroll_vertical, 30, "das Fenster rollt")
	assert_signal_not_emitted(button, "pressed")
	assert_eq(_hud.get_open_panel(), pause)
	await wait_seconds(1.0)  # ausrollen lassen
	button = pause._content.get_child(5) as Button
	watch_signals(button)
	await _tap(button.get_global_rect().get_center() * 1.3)
	assert_signal_emitted(button, "pressed", "Antippen drückt ihn weiterhin")
	Accessibility.set_text_size(1.0)
	Accessibility.settings_path = Accessibility.SETTINGS_PATH
	Input.emulate_touch_from_mouse = false


func test_buttons_in_windows_are_higher() -> void:
	var style: StyleBox = InputMode.THEME.get_stylebox(&"normal", &"Button")
	assert_eq(style.content_margin_top, InputMode.TOUCH_CONFIG.window_button_margin)
	InputMode.set_touch(false)
	assert_eq(style.content_margin_top, 6.0, "am PC wie immer")


func test_leaving_the_app_lets_everything_go() -> void:
	await _touch_at(0, _stick_center(), true)
	await _drag(0, _stick_center() + Vector2(0, -150), Vector2(0, -150))
	_touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_eq(_walk_vector(), Vector2.ZERO)
	_touch.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_true(_root.visible)


func test_small_screens_start_with_bigger_text() -> void:
	assert_eq(Accessibility.first_text_size(0.0), 1.0, "PC")
	assert_eq(Accessibility.first_text_size(65.0), 1.3, "Handy")
	assert_eq(Accessibility.first_text_size(150.0), 1.0, "Tablet")


# ---------------------------------------------------------------------------------------------- Karte und Minispiele

func test_two_fingers_zoom_the_map() -> void:
	var map := _hud.find_child("MapPanel", true, false) as MapPanel
	_hud.open_panel(map)
	map.show_view(MapPanel.View.VALLEY)
	await wait_process_frames(3)
	var middle: Vector2 = map._canvas.get_global_rect().get_center()
	var meters: float = map._meters
	var place: Vector2 = map.to_world(map._canvas.size * 0.5)
	await _touch_at(0, middle - Vector2(50, 0), true)
	await _touch_at(1, middle + Vector2(50, 0), true)
	await _drag(0, middle - Vector2(100, 0), Vector2(-50, 0))
	await _drag(1, middle + Vector2(100, 0), Vector2(50, 0))
	assert_almost_eq(map._meters, meters * 0.5, 1.0, "doppelt so weit auseinander = doppelt so nah")
	assert_lt(map.to_world(map._canvas.size * 0.5).distance_to(place), 1.0, "die Stelle zwischen den Fingern bleibt liegen")
	for finger: int in 2:
		await _touch_at(finger, middle, false)
	await _tap((map.find_child("ZoomOut", true, false) as Button).get_global_rect().get_center())
	assert_almost_eq(map._meters, meters * 0.5 * MapPanel.CONFIG.zoom_step, 1.0, "der Knopf − zoomt hinaus")
	await _touch_at(0, middle, true)
	await _drag(0, middle + Vector2(60, 0), Vector2(60, 0))
	assert_lt(map.to_world(map._canvas.size * 0.5).x, place.x, "ein Finger verschiebt")


func test_archery_aims_beside_the_target() -> void:
	Events.archery_requested.emit(_main.find_children("*", "ArcheryRange", true, false)[0])
	await wait_process_frames(3)
	var panel: ArcheryPanel = _main.find_children("*", "ArcheryPanel", true, false)[0]
	var place := Vector2(300, 200)
	await _touch_at(0, place, true)
	assert_eq(panel._aim_point, Vector2.ZERO, "aufsetzen verschiebt nichts")
	await _drag(0, place + Vector2(50, 25), Vector2(50, 25))
	var step: float = TouchControls.CONFIG.aim_meters_per_px
	assert_almost_eq(panel._aim_point, Vector2(50, -25) * step, Vector2.ONE * 0.001, "wischen verschiebt das Visier")
	assert_true(panel.hits.is_empty(), "und schiesst nicht")
	panel._pause = 0.0
	var bow: Vector2 = panel._bow_button.get_global_rect().get_center()
	await _touch_at(1, bow, true)
	assert_gte(panel._aim.held, 0.0, "der Knopf spannt")
	await _touch_at(1, bow, false)
	assert_eq(panel.hits.size(), 1, "loslassen schiesst")


func test_two_thumbs_play_the_guitar() -> void:
	var plucked: Array[int] = []
	var board := GuitarBoard.new()
	board.size = Vector2(620, 310)
	board.position = Vector2(300, 100)
	board.string_plucked.connect(plucked.append)
	add_child_autofree(board)
	_root.hide()
	await wait_process_frames(2)
	await _touch_at(0, board.position + Vector2(300, board._string_y(5)), true)
	await _touch_at(1, board.position + Vector2(400, board._string_y(0)), true)
	assert_eq(plucked, [5, 0] as Array[int], "jeder Daumen zupft seine Saite, genau einmal")
	watch_signals(board)
	await _drag(0, board.position + Vector2(300, board._string_y(1)), Vector2(0, 200))
	assert_eq(plucked, [5, 0, 4, 3, 2, 1] as Array[int], "wischen streicht über die Saiten")
	assert_signal_emitted(board, "strings_brushed")
	for finger: int in 2:
		await _touch_at(finger, _free_place(), false)
	_root.show()


## Während eines Lieds passen auf dem Handy nur noch Griffe, Text und Saiten ins Fenster.
func test_song_window_makes_room_while_playing() -> void:
	var panel := _hud.find_child("SongPanel", true, false) as SongPanel
	panel.with_chords = true
	panel.play = SongPlay.new(GameData.get_all_songs()[0], Accessibility.leisure())
	panel._make_room()
	assert_eq(panel._chords.get_parent(), panel._left_hand, "Griffe links")
	assert_false(panel._list.visible or panel._modes.visible)
	assert_true(panel._guide.visible and not panel._status.visible, "der nächste Handgriff statt des Hinweises")
	panel._stop_song()
	assert_eq(panel._chords.get_parent(), panel._right_hand)
	assert_eq(panel._chords.get_index(), panel._status.get_index() - 1, "wieder zwischen Saiten und Hinweis")
	assert_true(panel._list.visible and panel._modes.visible)
	panel.with_chords = false


func test_window_moves_above_the_keyboard() -> void:
	var layer := CanvasLayer.new()
	var field := LineEdit.new()
	field.position = Vector2(200, 600)
	layer.add_child(field)
	add_child_autofree(layer)
	field.grab_focus()
	InputMode.keyboard_shift.fake_height = 350.0
	await wait_process_frames(3)
	assert_almost_eq(field.get_global_rect().end.y + layer.offset.y, SCREEN.y - 350.0 - InputMode.TOUCH_CONFIG.keyboard_gap, 1.0, "das Feld steht knapp darüber")
	field.position.y = 50.0
	await wait_process_frames(3)
	assert_eq(layer.offset.y, 0.0, "ein Feld weit oben bleibt, wo es ist")
	field.position.y = 600.0
	await wait_process_frames(3)
	field.release_focus()
	await wait_process_frames(3)
	assert_eq(layer.offset.y, 0.0, "Tastatur zu: alles wieder am Platz")
	InputMode.keyboard_shift.fake_height = KeyboardShift.NO_FAKE


## Was man hält oder zieht, darf nicht zum Rollen des Fensters werden.
func test_holding_and_dragging_never_scrolls() -> void:
	var scroll := ScrollContainer.new()
	var box := VBoxContainer.new()
	scroll.add_child(box)
	add_child_autofree(scroll)
	for held: Control in [MorseKey.new(), AssignBoard.Card.new()] as Array[Control]:
		box.add_child(held)
		assert_eq(held.mouse_filter, Control.MOUSE_FILTER_STOP)
	var button := Button.new()
	box.add_child(button)
	assert_eq(button.mouse_filter, Control.MOUSE_FILTER_PASS, "gewöhnliche Knöpfe schon")


## Beim Entdecken kommen das grosse Banner und eine kurze Meldung gleichzeitig.
func test_banner_and_messages_do_not_overlap() -> void:
	var banner := _hud.find_child("QuestBanner", true, false) as QuestBanner
	var pc_width: float = 800.0
	var discovery := DiscoveryData.new()
	discovery.display_name = "Spiegelsee"
	discovery.description = "Am Fuss des Grauhorns liegt ein stiller See. Bei Windstille stehen die Berge kopf im Wasser."
	banner.show_discovery(discovery)
	Events.system_message.emit("+25 Erfahrung")
	await wait_process_frames(3)
	var feed := _hud.get_node("Root/NotificationFeed") as Control
	var message := feed.get_child(feed.get_child_count() - 1) as Control
	assert_false(banner.get_global_rect().intersects(message.get_global_rect()))
	InputMode.set_touch(false)
	await wait_process_frames(2)
	assert_almost_eq(banner.size.x, pc_width, 1.0, "am PC wie immer")
	banner._tween.kill()
	banner.modulate.a = 0.0


# ---------------------------------------------------------------------------------------------- Texte und Einstellungen

## Neue Aktion? Dann hier eintragen, warum sie mit Touch keinen eigenen Knopf braucht – oder einen bauen.
const WITHOUT_BUTTON: Dictionary[StringName, String] = {
	&"move_forward": "Stick", &"move_back": "Stick", &"move_left": "Stick", &"move_right": "Stick",
	&"answer_yes": "Karte mit Ja und Nein", &"answer_no": "Karte mit Ja und Nein",
	&"toggle_free_look": "wischen", &"toggle_minimap": "Fenster Grafik",
	&"minimap_zoom_in": "zwei Finger auf der Karte", &"minimap_zoom_out": "zwei Finger auf der Karte",
	&"toggle_key_help": "keine Tasten", &"toggle_fullscreen": "Fenster Grafik",
}


func test_every_action_can_be_done_by_finger() -> void:
	for action: StringName in Controls.ACTIONS:
		var has_button: bool = TouchControls.PLACES.has(action) or TouchMenu.ENTRIES.has(action)
		assert_ne(has_button, WITHOUT_BUTTON.has(action), "%s: Knopf oder Ausnahme, nicht beides" % action)
		if has_button and action != &"sprint":  # rennen geht mit dem Stick, der Knopf «Schneller» gehört zum Pferd
			assert_ne(InputNames.touch_name(action), "", "Texte müssen den Knopf nennen können: %s" % action)


func test_texts_name_buttons_instead_of_keys() -> void:
	assert_eq(InputNames.fill("Öffne sie mit {key:toggle_map}."), "Öffne sie mit «Menü → Karte».")
	assert_eq(InputNames.first_key(&"interact"), "«Benutzen»")
	assert_eq(InputNames.key_of(&"interact"), "E")
	InputMode.set_touch(false)
	assert_eq(InputNames.fill("Öffne sie mit {key:toggle_map}."), "Öffne sie mit M.")


## Texte aus data/ gelten für beide Steuerungen. Tasten gehören als {key:…} hinein, die Maus gar nicht.
func test_data_texts_do_not_mention_mouse_or_keys() -> void:
	var words := RegEx.create_from_string("(?i)\\bklick|mausrad|maustaste|mauszeiger|\\bF1\\b|leertaste|taste \\{key")
	var texts: Array[String] = []
	for quest: QuestData in GameData._quests.values():
		texts.append_array([quest.description, quest.summary, quest.offer_text, quest.completion_text])
		for objective: QuestObjective in quest.objectives:
			texts.append(objective.description)
	for page: GuidePage in GuidePanel.DATA.pages:
		texts.append(page.text)
	texts.append_array(LoadingScreen.CONFIG.tips)
	for hint: KeyHintData in KeyHints.CONFIG.hints:
		texts.append(hint.touch_text)
	assert_gt(texts.size(), 100)
	for text: String in texts:
		assert_null(words.search(text), text)


func test_hints_for_beginners_name_the_fingers() -> void:
	var hints := _hud.get_node("Root/KeyHints") as KeyHints
	hints._known = []
	hints._current = null
	hints._show_next()
	assert_eq(hints.current_id(), "walk")
	assert_true(hints._label.text.begins_with("Daumen auf den Ring"))
	_hud.open_panel(_hud.find_child("ControlsPanel", true, false) as MenuPanel)
	hints._process(0.1)
	assert_false(hints.visible, "nicht über einem Fenster")
	_hud.close_panel()
	hints._process(0.1)
	assert_true(hints.visible)
	hints._known = ["walk", "sprint"] as Array[String]
	hints._current = null
	hints._show_next()
	assert_false(hints.current_id() in ["jump", "help"], "Hinweise ohne Text für Touch fallen weg")
	hints._known = []
	hints._current = null
	hints.set_process(false)
	hints.hide()


func test_settings_change_size_side_and_look() -> void:
	var settings: TouchSettings = InputMode.settings
	var big: Rect2 = _button("Interact").get_global_rect()
	var stick: Rect2 = _stick.get_global_rect()
	settings.set_swapped(true)
	await wait_process_frames(2)
	assert_almost_eq(_button("Interact").get_global_rect().position.x, SCREEN.x - big.end.x, 1.0, "Knöpfe gespiegelt")
	assert_almost_eq(_stick.get_global_rect().end.x, SCREEN.x - stick.position.x, 1.0, "Stick rechts")
	_assert_free_places("mit eigenen Einstellungen")
	settings.set_swapped(false)
	settings.set_button_scale(1.3)
	settings.set_opacity(0.0)
	await wait_process_frames(2)
	assert_almost_eq(_button("Interact").size.x, big.size.x * 1.3, 1.0)
	assert_almost_eq(_root.modulate.a, TouchSettings.OPACITY_RANGE.x, 0.01, "nie ganz unsichtbar")
	_assert_free_places("mit eigenen Einstellungen")
	settings.set_look_factor(2.0)
	var yaw: float = _rig.rotation.y
	await _touch_at(0, _free_place(), true)
	await _drag(0, _free_place() + Vector2(20, 0), Vector2(20, 0))
	assert_almost_eq(angle_difference(yaw, _rig.rotation.y), -deg_to_rad(40.0 * TouchControls.CONFIG.look_degrees_per_px), 0.01, "doppelt so schnell")
	var loaded := TouchSettings.new()
	loaded.path = TEST_SETTINGS
	loaded.load_settings()
	assert_almost_eq(loaded.button_scale, 1.3, 0.01, "gespeichert")
	settings.reset()
	await wait_process_frames(2)
	assert_eq(_button("Interact").get_global_rect(), big)


func test_touch_can_be_switched_on_and_off_for_good() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	InputMode.settings.set_mode(TouchSettings.Mode.ON)
	InputMode._input(key)
	assert_true(InputMode.is_touch, "eine Taste blendet nichts aus")
	InputMode.settings.set_mode(TouchSettings.Mode.OFF)
	assert_false(InputMode.is_touch)
	var finger := InputEventScreenTouch.new()
	finger.pressed = true
	InputMode._input(finger)
	assert_false(InputMode.is_touch, "ein Finger blendet nichts ein")
	InputMode.settings.set_mode(TouchSettings.Mode.AUTO)
	InputMode._input(finger)
	assert_true(InputMode.is_touch)


func test_controls_window_shows_touch_instead_of_keys() -> void:
	var panel := _hud.find_child("ControlsPanel", true, false) as ControlsPanel
	_hud.open_panel(panel)
	await wait_process_frames(2)
	assert_not_null(panel.find_child("TouchSwap", true, false))
	assert_null(panel.find_child("FixedKeys", true, false), "keine Tastenliste")
	InputMode.set_touch(false)
	await wait_process_frames(3)
	assert_not_null(panel.find_child("FixedKeys", true, false), "mit Tastatur schon")


## Was am PC beim Darüberfahren erscheint, zeigt mit Touch ein Tipp.
func test_tapping_shows_the_tooltip() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child_autofree(layer)
	var plain := Panel.new()
	plain.tooltip_text = "Wächst am Waldrand"
	plain.position = Vector2(300, 200)
	plain.size = Vector2(100, 100)
	layer.add_child(plain)
	var button := Button.new()
	button.tooltip_text = "Nicht zeigen"
	button.position = Vector2(500, 200)
	button.size = Vector2(100, 100)
	layer.add_child(button)
	await wait_process_frames(2)
	await _tap(plain.get_global_rect().get_center())
	assert_eq(InputMode.tips.shown_text(), "Wächst am Waldrand")
	await _tap(button.get_global_rect().get_center())
	assert_eq(InputMode.tips.shown_text(), "", "ein Knopf tut, was darauf steht")


# ---------------------------------------------------------------------------------------------- Anzeigen

func test_minimap_moves_to_the_top_right() -> void:
	var minimap := _hud.find_child("Minimap", true, false) as Minimap
	var map_rect: Rect2 = minimap.get_global_rect()
	assert_lt(map_rect.end.y, SCREEN.y * 0.4, "oben")
	assert_gt(map_rect.position.x, SCREEN.x * 0.7, "rechts")
	assert_lte(map_rect.end.x, float(SCREEN.x), "ganz auf dem Bildschirm")
	for node_name: String in ["Interact", "Jump", "Menu"]:
		var rect: Rect2 = _button(node_name).get_global_rect()
		assert_false(rect.intersects(map_rect), "%s liegt nicht auf der Minikarte" % node_name)
		assert_true(Rect2(Vector2.ZERO, SCREEN).encloses(rect), "%s ist ganz zu sehen" % node_name)
	assert_false(_button("Interact").get_global_rect().intersects(_button("Jump").get_global_rect()))
	var status := _hud._status_display as Control
	assert_gte(status.get_global_rect().position.y, map_rect.end.y, "Uhrzeit und Energie stehen darunter")
	InputMode.set_touch(false)
	await wait_process_frames(2)
	assert_gt(minimap.get_global_rect().position.y, SCREEN.y * 0.5, "am PC wieder unten rechts")
	assert_eq(minimap.scale, Vector2.ONE)


func test_prompt_names_no_key() -> void:
	var target := Interactable.new()
	target.prompt_text = "Tafel lesen"
	add_child_autofree(target)
	var interactor := _player.get_node("Interactor") as Interactor
	interactor.current_target = target
	_hud._update_prompt()
	assert_eq((_hud.find_child("PromptLabel", true, false) as Label).text, "Tafel lesen")
	interactor.current_target = null


## Merkt sich Mausklicks, die bis in die Welt kommen.
class ClickSpy extends Node:
	var clicks: Array[InputEvent] = []

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouse:
			clicks.append(event)
