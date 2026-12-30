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


func test_menu_button_opens_the_pause_menu() -> void:
	await _touch_at(0, _center("ReleaseMouse"), true)
	await _touch_at(0, _center("ReleaseMouse"), false)
	assert_true((_hud.find_child("PauseMenuPanel", true, false) as MenuPanel).visible)


# ---------------------------------------------------------------------------------------------- Anzeigen

func test_minimap_moves_to_the_top_right() -> void:
	var minimap := _hud.find_child("Minimap", true, false) as Minimap
	var map_rect: Rect2 = minimap.get_global_rect()
	assert_lt(map_rect.end.y, SCREEN.y * 0.4, "oben")
	assert_gt(map_rect.position.x, SCREEN.x * 0.7, "rechts")
	assert_lte(map_rect.end.x, float(SCREEN.x), "ganz auf dem Bildschirm")
	for node_name: String in ["Interact", "Jump", "ReleaseMouse"]:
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
