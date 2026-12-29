# Fenster «Steuerung»: Tasten umbelegen, Empfindlichkeit, Speichern (Autoload Controls).
extends GutTest

const FOLDER: String = "user://test_controls/"

var _panel: ControlsPanel


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	Controls.settings_path = FOLDER + "settings.cfg"
	Controls.reset()
	_panel = ControlsPanel.new()
	add_child_autofree(_panel)
	_panel.refresh()
	_panel.show()


func after_each() -> void:
	Controls.reset()
	DirAccess.remove_absolute(FOLDER + "settings.cfg")


func after_all() -> void:
	DirAccess.remove_absolute(FOLDER)
	Controls.settings_path = Controls.SETTINGS_PATH
	Controls.load_settings()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _button(node_name: String) -> Button:
	return _panel.find_child(node_name, true, false) as Button


func test_new_key_works_and_gamepad_stays() -> void:
	assert_true(Controls.is_default())
	_button("interact").pressed.emit()
	_panel._input(_key(KEY_F))
	assert_true(InputMap.event_is_action(_key(KEY_F), &"interact"))
	assert_false(InputMap.event_is_action(_key(KEY_E), &"interact"))
	assert_true(InputMap.action_get_events(&"interact").any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton))
	assert_eq(_button("interact").text, "F")
	assert_eq(InputNames.fill("Drück {key:interact}!"), "Drück F!")


func test_taken_key_is_swapped() -> void:
	_button("interact").pressed.emit()
	_panel._input(_key(KEY_M))  # gehört der Karte
	assert_true(InputMap.event_is_action(_key(KEY_M), &"interact"))
	assert_true(InputMap.event_is_action(_key(KEY_E), &"toggle_map"), "Die Karte bekommt die alte Taste")
	assert_false(InputMap.event_is_action(_key(KEY_M), &"toggle_map"))


func test_second_key_becomes_the_main_key() -> void:
	Controls.rebind(&"move_forward", _key(KEY_UP))
	assert_eq(InputNames.first_key(&"move_forward"), InputNames.KEY_NAMES_DE["Up"])
	assert_true(InputMap.event_is_action(_key(KEY_W), &"move_forward"), "W gilt weiter")


func test_escape_cancels_and_fixed_keys_are_refused() -> void:
	_button("jump").pressed.emit()
	_panel._input(_key(KEY_ESCAPE))
	_panel._input(_key(KEY_F))
	assert_true(Controls.is_default(), "nach dem Abbrechen zählt keine Taste mehr")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_false(Controls.is_allowed(click))


func test_window_shows_every_key() -> void:
	for action: StringName in Controls.ACTIONS:
		assert_ne(_button(action).text, "?", action)
	var fixed: Array[Node] = _panel.find_child("FixedKeys", true, false).get_children()
	assert_eq(fixed.size(), ControlsPanel.FIXED.size() * 2)
	for label: Node in fixed:
		assert_ne((label as Label).text, "?")
	# Neue Aktionen dürfen nicht vergessen gehen: Jede steht entweder oben (umbelegbar) oder unten (fest).
	var shown: Array = Controls.ACTIONS.keys()
	for row: Array in ControlsPanel.FIXED:
		shown.append_array(row[1])
	for action: StringName in InputMap.get_actions():
		var has_key: bool = InputNames.describe(action) != "?"  # look_left usw. gibt es nur am Gamepad
		if has_key and ProjectSettings.has_setting("input/" + action) and not action.begins_with("ui_"):
			assert_has(shown, action, "fehlt im Fenster «Steuerung»")


func test_settings_survive_a_restart() -> void:
	Controls.rebind(&"jump", _key(KEY_Q))
	Controls.set_mouse_factor(1.5)
	Controls.set_invert_y(true)
	# Neustart nachstellen: Belegung und Werte zurück, dann aus der Datei lesen.
	var saved: String = FileAccess.get_file_as_string(Controls.settings_path)
	Controls.reset()
	var file := FileAccess.open(Controls.settings_path, FileAccess.WRITE)
	file.store_string(saved)
	file.close()
	Controls.load_settings()
	assert_true(InputMap.event_is_action(_key(KEY_Q), &"jump"))
	assert_eq(Controls.mouse_factor, 1.5)
	assert_true(Controls.invert_y)


func test_broken_settings_fall_back() -> void:
	var file := ConfigFile.new()
	file.set_value(Controls.SECTION, "jump", PackedStringArray(["unsinn"]))
	file.set_value(Controls.SECTION, "dive", PackedStringArray())
	file.set_value(Controls.SECTION, "mouse_factor", 500.0)
	file.save(Controls.settings_path)
	Controls.load_settings()
	assert_true(InputMap.event_is_action(_key(KEY_SPACE), &"jump"))
	assert_true(InputMap.event_is_action(_key(KEY_C), &"dive"))
	assert_eq(Controls.mouse_factor, Controls.MAX_FACTOR)


func test_camera_follows_the_settings() -> void:
	var rig := CameraRig.new()
	rig.config = load("res://data/balancing/camera.tres")
	rig._rotate_by(Vector2(0.0, 0.1))
	var normal: float = rig._pitch
	rig._pitch = 0.0
	Controls.set_invert_y(true)
	rig._rotate_by(Vector2(0.0, 0.1))
	assert_almost_eq(rig._pitch, -normal, 0.001)
	rig.free()
