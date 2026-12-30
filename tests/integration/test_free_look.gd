# Umsehen, ohne zu gehen (Taste V), und Minikarte ausblenden (Taste H).
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const TEST_SETTINGS: String = "user://test_free_look.cfg"

var _main: Node
var _player: Player
var _hud: Hud
var _minimap: Minimap
var _path_before: String


func before_all() -> void:
	SaveSession.enabled = false
	_path_before = Graphics.settings_path
	Graphics.settings_path = TEST_SETTINGS
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_hud = _main.get_node("HUD")
	_minimap = _main.find_child("Minimap", true, false) as Minimap
	await wait_physics_frames(5)


func after_all() -> void:
	Graphics.set_show_minimap(true)
	Graphics.settings_path = _path_before
	DirAccess.remove_absolute(TEST_SETTINGS)
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_process_frames(2)


func test_figure_stands_still_while_looking_around() -> void:
	await _press(&"toggle_free_look")
	var before: Vector3 = _player.global_position
	Input.action_press(&"move_forward")
	await wait_physics_frames(20)
	Input.action_release(&"move_forward")
	assert_lt(Vector2(before.x, before.z).distance_to(Vector2(_player.global_position.x, _player.global_position.z)), 0.05)
	await _press(&"toggle_free_look")
	Input.action_press(&"move_forward")
	await wait_physics_frames(20)
	Input.action_release(&"move_forward")
	assert_gt(before.distance_to(_player.global_position), 0.3, "danach geht man wieder")


func test_click_on_minimap_opens_the_map_and_ends_looking_around() -> void:
	Server.get_state(Server.LOCAL_PLAYER_ID).quest_log.load_from_dict({"completed": ["main_1_1"]})  # die Karte ist gefunden
	await _press(&"toggle_free_look")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_minimap._gui_input(click)
	assert_true(_hud.get_open_panel() is MapPanel)
	_hud.close_panel()
	Input.action_press(&"move_back")
	var before: Vector3 = _player.global_position
	await wait_physics_frames(20)
	Input.action_release(&"move_back")
	assert_gt(before.distance_to(_player.global_position), 0.3, "nach dem Schliessen geht man wieder")


func test_minimap_can_be_hidden_and_messages_stay_above_it() -> void:
	var feed: Control = _hud.find_child("NotificationFeed", true, false)
	assert_lt(feed.get_global_rect().end.y, _minimap.get_global_rect().position.y, "Meldungen über der Minikarte")
	await _press(&"toggle_minimap")
	assert_false(_minimap.visible)
	assert_false(Graphics.show_minimap)
	await _press(&"toggle_minimap")
	assert_true(_minimap.visible)
