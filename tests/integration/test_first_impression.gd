# Der Einstieg: Ankunft am Bahnhof, Einleitung, Tastenhinweise, Startmenü und Fertigmeldung der Landschaft.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const MENU_SCENE: PackedScene = preload("res://scenes/ui/start_menu.tscn")
const ROOT: String = "user://test_first_impression"
const PROFILE: String = "user://test_first_impression_profile.json"

var _main: Node
var _player: Player
var _hud: Hud


func before_each() -> void:
	_remove(ROOT)
	Server.reset()
	SaveSession.enabled = true
	SaveSession.root_override = ROOT
	ClientProfile.path_override = PROFILE
	ClientProfile.delete()


func after_each() -> void:
	if is_instance_valid(_main):
		_main.free()
	SaveSession.root_override = ""
	SaveSession.enabled = true
	ClientProfile.delete()
	ClientProfile.path_override = ""
	Server.reset()
	_remove(ROOT)


func _open() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_hud = _main.get_node("HUD")
	await wait_physics_frames(5)


func _arrival() -> Node3D:
	return get_tree().get_first_node_in_group(GameWorld.ARRIVAL_GROUP) as Node3D


func test_new_adventure_starts_at_station_facing_the_village() -> void:
	await _open()
	assert_lt(_player.global_position.distance_to(_arrival().global_position), 1.0, "Start beim Bahnhof")
	var square: Node3D = _main.get_node("World/LindwilDorfplatzLocation")
	var to_square: Vector3 = _player.global_position.direction_to(square.global_position)
	assert_gt(_player.get_facing_direction().dot(to_square), 0.95, "Das Dorf liegt geradeaus")
	assert_true(ArrivalIntro.should_play(_player))


func test_saved_position_wins_and_has_no_intro() -> void:
	await _open()
	var place: Vector3 = (_main.get_node("World") as GameWorld).ground_position(Vector3(0, 0, 60), 0.2)
	_player.restore_transform(place, 0.0)
	_main.free()
	Server.reset()
	await _open()
	assert_lt(_player.global_position.distance_to(place), 1.0, "weiter, wo man aufgehört hat")
	assert_false(ArrivalIntro.should_play(_player), "keine Einleitung beim Weiterspielen")


func test_intro_blocks_controls_and_gives_them_back() -> void:
	await _open()
	_main.call(&"start_playing")
	var intro := _main.get_node("ArrivalIntro") as ArrivalIntro
	assert_not_null(intro)
	assert_false(_hud.visible, "HUD ist während der Einleitung weg")
	var before: Vector3 = _player.global_position
	Input.action_press("move_forward")
	await wait_physics_frames(20)
	Input.action_release("move_forward")
	assert_lt(_player.global_position.distance_to(before), 0.3, "Figur wartet")
	watch_signals(intro)
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	intro._input(key)
	assert_signal_emitted(intro, "finished", "eine Taste überspringt")
	assert_true(_hud.visible)
	var guide: GuidePanel = _hud.get_node("Root/Menus/GuidePanel")
	assert_true(guide.visible, "zuerst die kurze Anleitung")
	guide.close_requested.emit()
	assert_eq(get_viewport().get_camera_3d(), _player.get_node("CameraRig/SpringArm3D/Camera3D"))
	Input.action_press("move_forward")
	await wait_physics_frames(30)
	Input.action_release("move_forward")
	assert_gt(_player.global_position.distance_to(before), 0.5, "danach kann man gehen")


func test_intro_runs_through_all_shots() -> void:
	await _open()
	_main.call(&"start_playing")
	var intro := _main.get_node("ArrivalIntro") as ArrivalIntro
	watch_signals(intro)
	for index: int in ArrivalIntro.DATA.shots.size():
		assert_eq(intro.current_shot(), index)
		assert_false(ArrivalIntro.DATA.shots[index].text.is_empty())
		intro._process(intro.current_seconds())
	assert_signal_emitted(intro, "finished")


func test_key_hints_disappear_when_done_and_stay_away() -> void:
	await _open()
	var hints := _hud.get_node("Root/KeyHints") as KeyHints
	hints.start()
	hints._process(0.1)
	assert_eq(hints.current_id(), "walk")
	await wait_process_frames(2)
	assert_lt(hints.size.y, 60.0, "ein kleiner Kasten, keine Wand")
	assert_lt(hints.get_global_rect().end.y, _hud.get_node("Root").size.y, "ganz im Bild")
	Input.action_press("move_forward")
	hints._process(2.0)
	Input.action_release("move_forward")
	assert_eq(hints.current_id(), "")
	assert_true("walk" in ClientProfile.get_known_hints())
	hints.start()
	hints._process(10.0)
	assert_eq(hints.current_id(), "sprint", "der erste kommt nicht wieder")


func test_all_key_hints_have_real_actions_and_quests() -> void:
	for hint: KeyHintData in KeyHints.CONFIG.hints:
		assert_true(hint.text.contains("%s"), hint.id)
		for action: StringName in hint.actions:
			assert_true(InputMap.has_action(action), "%s: %s" % [hint.id, action])
			assert_ne(InputNames.first_key(action), "?", hint.id)
		if not hint.needs_quest.is_empty():
			assert_not_null(GameData.get_quest(hint.needs_quest), hint.id)


func test_f1_toggles_all_keys() -> void:
	await _open()
	var line: Label = _hud.get_node("Root/ControlsLabel")
	assert_false(line.visible, "am Anfang keine lange Tastenzeile")
	var event := InputEventAction.new()
	event.action = &"toggle_key_help"
	event.pressed = true
	_hud._unhandled_input(event)
	assert_true(line.visible)
	_hud._unhandled_input(event)
	assert_false(line.visible)


func test_landscape_reports_when_it_is_ready() -> void:
	await _open()
	var world: GameWorld = _main.get_node("World")
	await wait_until(func() -> bool: return world.ready_share(100.0) >= 1.0, 30.0)
	assert_eq(world.ready_share(100.0), 1.0)


func test_start_menu_pages() -> void:
	var menu := MENU_SCENE.instantiate() as StartMenu
	add_child_autofree(menu)
	await wait_process_frames(2)
	var texts: Array = menu._pages[StartMenu.PAGE_START].find_children("*", "Button", true, false).map(func(button: Button) -> String: return button.text)
	assert_eq(texts[0], "Gemeinsam spielen", "das Wichtigste zuoberst")
	assert_eq(texts[-1], "Sologame (ohne Login)", "allein spielen ganz unten")
	assert_has(texts, "Einstellungen")
	assert_has(texts, "Beenden")
	assert_does_not_have(texts, "Aussehen", "gehört zum Profil")
	(menu.find_child("TogetherButton", true, false) as Button).pressed.emit()
	assert_true((menu.find_child("AddressEdit", true, false) as LineEdit).is_visible_in_tree(), "noch kein Server gemerkt: gleich einen hinzufügen")
	assert_false((menu.find_child("PortSpin", true, false) as SpinBox).is_visible_in_tree(), "Port ist eingeklappt")
	for button: Node in menu.find_children("*", "Button", true, false):
		assert_false((button as Button).text.contains("für andere"), "Server nur über die Kommandozeile (E-111)")


func test_first_solo_game_creates_a_character() -> void:
	var menu := MENU_SCENE.instantiate() as StartMenu
	add_child_autofree(menu)
	await wait_process_frames(2)
	var starts: Array[int] = []
	var action := func() -> void: starts.append(1)
	menu._with_character(action)
	var creator: CharacterCreator = menu._creator
	assert_true(creator.is_visible_in_tree())
	assert_false(menu._menu.visible, "das Menü scheint nicht durch das Fenster")
	assert_eq(starts.size(), 0, "zuerst die Figur")
	creator.close_requested.emit()
	assert_false(ClientProfile.has_look(), "Schliessen speichert nichts")

	menu._with_character(action)
	creator = menu._creator
	creator._name_edit.text = " Fuchs "
	assert_eq(creator.find_children("Uniform_*", "Button", true, false).size(), 0, "die Uniform wählt man nicht")
	(creator.find_child("RandomButton", true, false) as Button).pressed.emit()
	var next := creator.find_child("NextButton", true, false) as Button
	for step: int in 6:
		assert_eq(creator.get_step(), step)
		assert_false(next.disabled)
		next.pressed.emit()
	assert_true(next.disabled, "ohne Antwort zum Rondo geht es nicht weiter")
	(creator.find_child("YesButton", true, false) as Button).pressed.emit()
	assert_false(next.disabled)
	assert_false(ClientProfile.has_rondo_answer(), "gespeichert wird erst mit «Fertig»")
	next.pressed.emit()
	assert_eq(starts.size(), 1, "danach geht es einmal weiter")
	assert_false(creator.visible)
	assert_eq(ClientProfile.get_look().uniform, "wolf")
	assert_eq(ClientProfile.get_player_name(), "Fuchs")
	assert_true(ClientProfile.owns_rondo())


func test_older_profiles_are_asked_for_the_songbook_once() -> void:
	ClientProfile.set_look(GameData.default_look)
	var menu := MENU_SCENE.instantiate() as StartMenu
	add_child_autofree(menu)
	await wait_process_frames(2)
	var starts: Array[int] = []
	var action := func() -> void: starts.append(1)
	menu._with_songbook_answer(action)
	var panel := menu.find_child("SongbookPanel", true, false) as SongbookPanel
	assert_true(panel.is_visible_in_tree())
	panel.close_requested.emit()
	assert_eq(starts.size(), 0, "ohne Antwort beginnt nichts")
	menu._on_songbook_pressed()
	(panel.find_child("YesButton", true, false) as Button).pressed.emit()
	assert_true(ClientProfile.owns_rondo())
	assert_eq(starts.size(), 0, "in den Einstellungen antworten startet kein Spiel")
	(panel.find_child("NoButton", true, false) as Button).pressed.emit()
	assert_false(ClientProfile.owns_rondo(), "die Antwort lässt sich ändern")
	panel.hide()
	menu._with_songbook_answer(action)
	assert_eq(starts.size(), 1, "beantwortet: keine Frage mehr")

	ClientProfile.delete()
	ClientProfile.set_look(GameData.default_look)
	menu._with_songbook_answer(action)
	(panel.find_child("NoButton", true, false) as Button).pressed.emit()
	assert_eq(starts.size(), 2, "nach der Antwort geht es weiter")
	assert_false(panel.visible)


func test_solo_game_simply_continues() -> void:
	await _open()
	_main.free()
	var menu := MENU_SCENE.instantiate() as StartMenu
	add_child_autofree(menu)
	await wait_process_frames(2)
	ClientProfile.set_look(GameData.default_look)
	ClientProfile.set_owns_rondo(false)
	var starts: Array[int] = []
	menu._with_character(func() -> void: starts.append(1))
	assert_eq(starts.size(), 1, "mit Spielstand ohne Fragen weiter")
	assert_null(menu._creator)


func _remove(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for directory: String in DirAccess.get_directories_at(path):
		_remove(path.path_join(directory))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
