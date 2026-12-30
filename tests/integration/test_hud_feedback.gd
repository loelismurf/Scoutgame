# Tests für Pausenmenü, Quest-Banner und Anzeige-Effekte in der echten Hauptszene.
extends GutTest

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node
var _hud: Hud
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false  # hier geht es nicht ums Speichern


func after_all() -> void:
	SaveSession.enabled = true


func before_each() -> void:
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_hud = _main.get_node("HUD")
	_player = _main.get_node("Player")
	await wait_physics_frames(3)


func after_each() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)
	await wait_process_frames(1)


func test_escape_opens_and_closes_pause_menu() -> void:
	await _press(&"release_mouse")
	assert_true(_hud.get_open_panel() is PauseMenuPanel, "Esc öffnet das Pausenmenü")
	await _press(&"release_mouse")
	assert_null(_hud.get_open_panel(), "Esc schliesst es wieder")


func test_build_menu_shows_needs_on_hover_and_info_button() -> void:
	await _press(&"toggle_build_menu")
	var menu := _hud.get_open_panel() as BuildMenuPanel
	assert_not_null(menu, "Baumenü ist offen")
	assert_null(menu.find_child("feuerstelle", true, false), "im Freien keine Bauten für eigenen Grund")
	_hud.close_panel()
	Server.get_state(Server.LOCAL_PLAYER_ID).account_id = "ich"
	TestPlot.place(get_tree(), "player:ich", _player.global_position)
	_hud.open_panel(menu)
	var tile := menu.find_child("feuerstelle", true, false) as Button
	assert_not_null(tile, "ein Bild pro Bauplan")
	assert_null(menu.shown_building())
	tile.mouse_entered.emit()
	assert_eq(menu.shown_building().id, "feuerstelle", "Maus darüber: Bedarf sichtbar")
	tile.mouse_exited.emit()
	assert_null(menu.shown_building(), "Maus weg: wieder der Hinweis")
	(tile.get_node("Info") as Button).pressed.emit()
	tile.mouse_exited.emit()
	assert_eq(menu.shown_building().id, "feuerstelle", "«i» hält die Angaben fest (Touch)")
	watch_signals(menu)
	tile.pressed.emit()
	assert_signal_not_emitted(menu, "building_chosen", "ohne Material wird nicht gebaut")
	Client.get_state().inventory.add("holz", 6)
	Client.get_state().inventory.add("bretter", 2)
	menu.refresh()
	(menu.find_child("sitzbank", true, false) as Button).pressed.emit()
	assert_true(_player.is_building(), "mit Material startet die Vorschau")


func test_escape_while_building_cancels_build() -> void:
	var placer := _player.get_node("BuildPlacer") as BuildPlacer
	placer.start(GameData.get_building("sitzbank"))
	await _press(&"release_mouse")
	assert_false(placer.is_active(), "Bauen abgebrochen")
	assert_null(_hud.get_open_panel(), "kein Pausenmenü")


func _press_button(panel: MenuPanel, button_name: String) -> void:
	(panel.find_child(button_name, true, false) as Button).pressed.emit()


func test_settings_are_one_point_in_the_pause_menu() -> void:
	await _press(&"release_mouse")
	var pause := _hud.get_open_panel() as PauseMenuPanel
	_press_button(pause, "SettingsButton")
	var settings := _hud.get_open_panel() as SettingsPanel
	assert_not_null(settings, "«Einstellungen» ist offen")
	var windows: Dictionary[String, Variant] = {
		"GraphicsButton": GraphicsPanel, "SoundButton": SoundPanel, "AccessibilityButton": AccessibilityPanel,
	}
	for button_name: String in windows:
		_press_button(settings, button_name)
		var window: MenuPanel = _hud.get_open_panel()
		assert_true(is_instance_of(window, windows[button_name]), button_name)
		_press_button(window, "UpButton")
		assert_eq(_hud.get_open_panel(), settings, "«Zurück» führt in die Einstellungen")
	_press_button(settings, "UpButton")
	assert_eq(_hud.get_open_panel(), pause, "«Zurück» führt ins Pausenmenü")


func test_controls_are_one_point_in_the_pause_menu() -> void:
	await _press(&"release_mouse")
	var pause := _hud.get_open_panel() as PauseMenuPanel
	assert_eq(pause.find_children("*", "GridContainer", true, false).size(), 0, "keine Tastenliste mehr im Pausenmenü")
	_press_button(pause, "ControlsButton")
	var controls: MenuPanel = _hud.get_open_panel()
	assert_true(controls is ControlsPanel)
	assert_eq((controls.find_child("toggle_inventory", true, false) as Button).text, "Tab / I")
	await _press(&"release_mouse")
	assert_null(_hud.get_open_panel(), "Esc führt direkt ins Spiel")


func test_only_sub_windows_have_a_way_back() -> void:
	for panel: Node in _main.get_node("HUD/Root/Menus").get_children():
		var is_sub: bool = panel is SettingsPanel or panel is ControlsPanel or panel is GraphicsPanel or panel is SoundPanel or panel is AccessibilityPanel or panel is SongbookPanel
		assert_eq((panel.find_child("UpButton", true, false) as Button).visible, is_sub, panel.name)


func test_quest_banner_on_completion() -> void:
	var banner: QuestBanner = _hud.get_node("%QuestBanner")
	assert_false(banner.is_showing())
	Server.quest_completed.emit(Server.LOCAL_PLAYER_ID, GameData.get_quest("side_feuerholz"))
	await wait_seconds(0.5)
	assert_true(banner.is_showing())


func test_building_pops_to_full_size() -> void:
	var spot: Vector3 = (_main.get_node("World") as GameWorld).ground_position(Vector3(16, 0, 12))
	Server.get_state(Server.LOCAL_PLAYER_ID).account_id = "ich"
	TestPlot.place(get_tree(), "player:ich", spot)
	_player.global_position = spot + Vector3(0, 0.1, 3)
	Server.get_state(Server.LOCAL_PLAYER_ID).inventory.add("holz", 6)
	Server.get_state(Server.LOCAL_PLAYER_ID).inventory.add("bretter", 2)
	await wait_physics_frames(2)
	assert_true(Server.request_build(Server.LOCAL_PLAYER_ID, "sitzbank", Transform3D(Basis(), spot)).ok)
	var bench: Node3D = _main.get_node("World/Buildings").get_child(-1)  # das jüngste Gebäude
	assert_lt(bench.scale.x, 0.9, "startet klein")
	await wait_seconds(0.7)
	assert_almost_eq(bench.scale.x, 1.0, 0.01, "endet in voller Grösse")


func test_gather_point_shrinks_and_grows() -> void:
	var point := _main.get_node("World/GatherPoints/Totholz1") as GatherPoint
	var full: Node3D = point.get_node("Visual").find_child("Full", true, false)
	var base: Node3D = point.get_node("Visual").find_child("Base", true, false)
	point.deplete()
	await wait_seconds(0.4)
	assert_false(full.visible, "nach dem Sammeln weg")
	assert_true(base.is_visible_in_tree(), "ein paar Zweige bleiben liegen")
	point.respawn_now()
	await wait_seconds(0.6)
	assert_true(full.visible)
	assert_almost_eq(full.scale.x, 1.0, 0.01, "wieder in voller Grösse")


func test_gather_point_shows_depleted_state() -> void:
	var point := _main.get_node("World/GatherPoints/Nesseln1") as GatherPoint
	var full: Node3D = point.get_node("Visual").find_child("Full", true, false)
	var depleted: Node3D = point.get_node("Visual").find_child("Depleted", true, false)
	assert_false(depleted.visible, "voll: geschnittene Stängel nicht sichtbar")
	point.deplete()
	await wait_seconds(0.4)
	assert_false(full.visible)
	assert_true(depleted.visible, "abgesammelt: geschnittene Stängel sichtbar")
	point.respawn_now()
	await wait_seconds(0.6)
	assert_true(full.visible)
	assert_false(depleted.visible, "nachgewachsen")


## Ein geschlossenes Fenster baut nichts neu auf. Sonst ruckelt es bei jeder Entdeckung und bei jeder Erfahrung (E-122).
func test_closed_windows_do_no_work_when_the_state_changes() -> void:
	var menus: Node = _hud.get_node("Root/Menus")
	assert_null(_hud.get_open_panel())
	await wait_process_frames(2)
	var built: Array[String] = []
	var note: Callable = func(node: Node) -> void: built.append(String(menus.get_path_to(node)))
	get_tree().node_added.connect(note)
	for changed: Signal in [Client.progression_changed, Client.needs_changed, Client.inventory_changed, Client.quests_changed,
			Client.horses_changed, Client.department_changed]:
		changed.emit()
		await wait_process_frames(2)
		var inside: Array[String] = built.filter(func(path: String) -> bool: return not path.begins_with(".."))
		assert_eq(inside.size(), 0, "%s baut Geschlossenes neu auf: %s" % [changed.get_name(), inside.slice(0, 5)])
		built.clear()
	get_tree().node_added.disconnect(note)


## Beim Öffnen steht trotzdem der neuste Stand da.
func test_knot_window_shows_new_progress_when_it_opens() -> void:
	var panel: KnotPanel = _hud.get_node("Root/Menus/KnotPanel")
	Events.knots_requested.emit()
	await wait_process_frames(2)
	var before: String = panel._summary.text
	_hud.close_panel()
	Server.get_state(Server.LOCAL_PLAYER_ID).progression.add_stat("knot:achterknoten")
	Events.knots_requested.emit()
	await wait_process_frames(2)
	assert_ne(panel._summary.text, before, "der gelernte Knoten zählt")
