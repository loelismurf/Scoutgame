# Testwelt (E-161): alles offen, jede Vorbereitung führt an einen Ort, an dem es wirklich geht, und nichts wird gespeichert.
extends GutTest

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")
const ID: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _player: Player
var _hud: Hud


func before_all() -> void:
	Server.endless.enabled = false  # stellt sonst manchmal eine Schatzruine auf den Bauplatz
	Server.reset()
	TestWorld.start()
	_main = MAIN.instantiate()
	add_child(_main)
	await wait_physics_frames(6)
	_player = _main.get_node("Player") as Player
	_hud = _main.get_node("HUD") as Hud


func after_all() -> void:
	remove_child(_main)
	_main.free()
	TestWorld.stop()
	Server.reset()
	Server.endless.enabled = true


func after_each() -> void:
	_hud.close_panel()
	Server.boats.force_leave(ID)


func _state() -> PlayerState:
	return Server.get_state(ID)


# Wie ein Klick im Testfenster.
func _run_setup(id: String) -> void:
	_hud.open_tests()
	var panel := _hud.get_open_panel() as TestPanel
	assert_not_null(panel, "das Testfenster ist offen")
	var button := panel.find_child("Setup_" + id, true, false) as Button
	assert_not_null(button, id)
	button.pressed.emit()
	await wait_physics_frames(30)


func test_nothing_is_saved() -> void:
	assert_false(SaveSession.enabled)
	assert_eq((_main.get_node("SaveSession") as SaveSession).get_root(), "", "kein Speicherordner")


func test_everything_is_open() -> void:
	assert_true(TestWorld.TUTORIAL.has_map(_state().quest_log), "Karte")
	assert_false(TestWorld.TUTORIAL.holds(_state().quest_log), "Strassen aus dem Tal")
	assert_false(ArrivalIntro.should_play(_player), "keine Einleitung")
	assert_gte(_state().progression.batzen, TestWorld.CONFIG.batzen)
	for skill: SkillData in GameData.get_all_skills():
		assert_eq(_state().progression.skill_level(skill.id), TestWorld.CONFIG.skill_level, skill.id)


func test_setups_are_complete() -> void:
	var ids: Array[String] = []
	for setup: TestSetup in TestWorld.get_setups():
		assert_false(setup.id in ids, "%s gibt es nur einmal" % setup.id)
		ids.append(setup.id)
		assert_eq(setup.resource_path.get_file().get_basename(), setup.id, "Dateiname = id")
		assert_false(setup.display_name.is_empty(), setup.id)
		assert_false(setup.hint.is_empty(), setup.id)
		var anchor: Node = _main.get_node("World").get_node_or_null(setup.anchor)
		assert_not_null(anchor, "%s: anchor steht in der Welt" % setup.id)
		if anchor != null and not setup.use_path.is_empty():
			assert_true(anchor.get_node_or_null(setup.use_path) is Interactable, "%s: use_path" % setup.id)
	assert_true("gitarre" in ids)


func test_guitar_with_chords_right_away() -> void:
	await _run_setup("gitarre")
	var songs := _hud.get_open_panel() as SongPanel
	assert_not_null(songs, "das Liederfenster ist offen")
	assert_true(_player.is_sitting(), "auf der Bank am Feuer")
	songs.set_mode(true)
	assert_true(songs.with_chords, "mit Griffen, ohne die fünf Grundlieder")
	var song: SongData = GameData.get_song("sternenlager")
	assert_true(Server.leisure.request_song(ID, song.id, song.strokes.size(), true).ok, "der Server lässt es gelten")


func test_a_second_click_gives_nothing_twice() -> void:
	await _run_setup("gitarre")
	await _run_setup("gitarre")
	assert_eq(_state().inventory.count("gitarre"), 1)
	assert_eq(_state().inventory.count("rondo"), 1)


func test_every_place_works() -> void:
	await _run_setup("angeln")
	assert_true((_player.fishing.get_node("Cursor") as Interactable).enabled, "am tiefen Wasser")
	await _run_setup("bogen")
	assert_true(_hud.get_open_panel() is ArcheryPanel)
	await _run_setup("reiten")
	assert_true(_hud.get_open_panel() is StablePanel)
	await _run_setup("werkbank")
	assert_true(_hud.get_open_panel() is CraftingPanel)
	for recipe: RecipeData in GameData.get_recipes_for_station("werkbank"):
		assert_true(_state().inventory.has_all(recipe.ingredients), "Material für %s" % recipe.display_name)
	await _run_setup("kanu")
	assert_false(Server.boats.boat_of(ID).is_empty(), "sitzt im Kanu")
	await _run_setup("bauen")
	assert_true(Server.boats.boat_of(ID).is_empty(), "aus dem Kanu ausgestiegen")
	var world := _main.get_node("World") as GameWorld
	var home := GameData.get_building("grundstueck_eigenheim") as HomePlotData
	assert_true(_state().inventory.has_all(home.costs))
	var ahead: Vector3 = _player.global_position + _player.get_facing_direction() * home.footprint.z * 0.5
	assert_eq(HomeRules.check_site(get_tree(), home, HomeRules.snap_site(home, world.ground_position(ahead), 0)).problem, "", "Platz für ein Eigenheim")


func test_items_and_batzen() -> void:
	TestWorld.empty_backpack(ID)
	assert_true(_state().inventory.is_empty())
	TestWorld.give(ID, GameData.get_item("holz"))
	assert_eq(_state().inventory.count("holz"), TestWorld.CONFIG.item_step)
	TestWorld.give(ID, GameData.get_item("beil"))
	assert_eq(_state().inventory.count("beil"), 1, "Werkzeuge einzeln")
	var before: int = _state().progression.batzen
	TestWorld.give_batzen(ID)
	assert_eq(_state().progression.batzen, before + TestWorld.CONFIG.batzen_step)


func test_start_by_command_line() -> void:
	TestWorld.first_setup_id = "gitarre"
	_hud.open_tests()
	assert_true(_hud.get_open_panel() is SongPanel, "gleich am Feuer")
	TestWorld.first_setup_id = "gibt_es_nicht"
	_hud.open_tests()
	assert_true(_hud.get_open_panel() is TestPanel, "unbekannt: das Testfenster")
	TestWorld.first_setup_id = ""


# Ausserhalb der Testwelt gibt es nichts geschenkt, auch wenn jemand die Funktionen aufruft.
func test_does_nothing_in_a_real_game() -> void:
	TestWorld.empty_backpack(ID)
	var before: int = _state().progression.batzen
	TestWorld.stop()
	assert_true(SaveSession.enabled, "der echte Spielstand gilt wieder")
	TestWorld.give(ID, GameData.get_item("holz"))
	TestWorld.give_batzen(ID)
	TestWorld.run(_player, TestWorld.get_setup("gitarre"))
	TestWorld.prepare(ID)
	assert_true(_state().inventory.is_empty())
	assert_eq(_state().progression.batzen, before)
	TestWorld.start()
