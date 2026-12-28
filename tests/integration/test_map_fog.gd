# Karte im laufenden Spiel: Nebel, gemeinsame Entdeckungen im Verein, Verschieben und Zoomen, Gehen mit offener Karte, Speichern.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/map_fog"
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _hud: Hud
var _player: Player
var _panel: MapPanel


func before_all() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	await _start()


func after_all() -> void:
	_stop()
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_hud = _main.get_node("HUD")
	_player = _main.get_node("Player")
	_panel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	await wait_physics_frames(3)


func _stop() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()


func _here() -> Vector2:
	return Vector2(_player.global_position.x, _player.global_position.z)


func test_1_only_the_surroundings_are_known() -> void:
	Server.exploration.tick()
	assert_true(_panel.is_known(_here()), "hier steht die Figur")
	assert_false(_panel.is_known(_here() + Vector2(0, -250)), "weiter weg liegt Nebel")
	var goal: Vector2 = _here() + Vector2(0, -250)
	_player.restore_transform((_main.get_node("World") as GameWorld).ground_position(Vector3(goal.x, 0, goal.y), 0.2), 0.0)
	Server.exploration.tick()
	assert_true(_panel.is_known(goal), "wer hingeht, sieht es danach auf der Karte")


func test_2_the_club_shares_its_map() -> void:
	var state: PlayerState = Server.get_state(PLAYER_ID)
	var far := Vector2(900, 900)
	var club: Department = Department.from_dict({"id": "verein", "name": "Falken", "members": {state.account_id: {"name": "Ich", "role": Department.ROLE_MEMBER}}})
	club.explored.mark(far, 100.0)
	assert_false(_panel.is_known(far))
	Server.departments._departments[club.id] = club
	Server.exploration.tick()
	assert_true(_panel.is_known(far), "Entdeckungen des Vereins")
	assert_true(club.explored.knows(_here()), "der Verein sieht, was ich gefunden habe")
	assert_false(state.explored.knows(far), "meine eigene Karte bleibt meine")
	Server.departments._departments.erase(club.id)
	Server.exploration.tick()
	assert_false(_panel.is_known(far), "nach dem Austritt nur noch die eigenen")
	assert_true(_panel.is_known(_here()))


func test_3_drag_and_zoom() -> void:
	_hud.open_panel(_panel)
	_panel.show_view(MapPanel.View.VALLEY)
	var place: Vector2 = _panel.to_world(Vector2(100, 200))
	assert_almost_eq(_panel.to_panel(place).distance_to(Vector2(100, 200)), 0.0, 0.01, "hin und zurück")
	_panel.change_zoom(-2, Vector2(100, 200))
	assert_almost_eq(_panel.to_world(Vector2(100, 200)).distance_to(place), 0.0, 0.1, "unter dem Zeiger bleibt die Stelle gleich")
	for i: int in 40:
		_panel.change_zoom(1)
	assert_almost_eq(_panel.visible_area().size.x, MapPanel.CONFIG.widest_meters, 1.0)
	_panel.show_view(MapPanel.View.VALLEY)
	var before: Rect2 = _panel.visible_area()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(300, 300)
	_panel._canvas.gui_input.emit(press)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(200, 300)
	motion.relative = Vector2(-100, 0)
	_panel._canvas.gui_input.emit(motion)
	assert_almost_eq(_panel.visible_area().position.x - before.position.x, 100.0 / _panel._scale(), 1.0, "nach links gezogen = weiter im Osten")
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	_panel._canvas.gui_input.emit(release)
	_hud.close_panel()


func test_4_one_can_walk_with_the_map_open() -> void:
	_hud.open_panel(_panel)
	_panel.show_view(MapPanel.View.NEAR)
	await wait_physics_frames(5)
	var before: Vector2 = _here()
	Input.action_press(&"move_back")
	await wait_physics_frames(40)
	Input.action_release(&"move_back")
	assert_gt(before.distance_to(_here()), 1.0, "die Figur geht weiter")
	await wait_process_frames(2)
	assert_almost_eq(_panel.visible_area().get_center().distance_to(_here()), 0.0, 1.0, "und bleibt in der Mitte der Karte")
	assert_true(_panel.visible)
	_hud.open_panel(_main.get_node("%PauseMenuPanel") if _main.has_node("%PauseMenuPanel") else _hud._pause_menu_panel)
	assert_false(_player._controls_enabled, "andere Fenster halten die Figur an")
	_hud.close_panel()
	assert_true(_player._controls_enabled)


func test_5_the_map_is_saved() -> void:
	Server.exploration.reveal(PLAYER_ID, Vector2(-700, 650), 100.0)
	var land: String = (_main.get_node("World") as GameWorld).streamer.land.text()
	_stop()
	await _start()
	assert_true(_panel.is_known(Vector2(-700, 650)))
	assert_false(_panel.is_known(Vector2(700, 650)))
	assert_eq((_main.get_node("World") as GameWorld).streamer.land.text(), land, "dasselbe Land")


## Spielstände von vor E-127: Das Tal kennt man schon, sonst wäre plötzlich alles weg.
func test_6_old_saves_know_the_valley() -> void:
	var state: PlayerState = Server.get_state(PLAYER_ID)
	var planner: WildPlanner = (_main.get_node("World") as GameWorld).streamer.sampler.planner
	var village: SettlementPlan = planner.settlements_in(Rect2(600, 600, 2000, 2000))[0]
	state.progression.raise_stat("discovery:" + village.id(), 1)
	Server.exploration.restore(PLAYER_ID, null, true, planner)
	assert_true(_panel.is_known(Vector2(300, -300)))
	assert_true(_panel.is_known(village.center), "besuchtes Dorf")
	Server.exploration.restore(PLAYER_ID, null, false, planner)
	assert_false(_panel.is_known(Vector2(300, -300)), "neues Abenteuer")
