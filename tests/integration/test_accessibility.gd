# Bedienungshilfen und Rückmeldung (E-108).
extends GutTest

const ME: int = 1
const TEST_ROOT: String = "user://feedback_test"
const TEST_SETTINGS: String = "user://settings_access_test.cfg"


func before_each() -> void:
	Accessibility.settings_path = TEST_SETTINGS
	SaveSession.root_override = TEST_ROOT
	Server.reset()
	Server.register_player(ME, null)


func after_each() -> void:
	Accessibility.set_text_size(1.0)
	Accessibility.set_relaxed(false)
	Accessibility.set_toggle_holds(false)
	Accessibility.settings_path = Accessibility.SETTINGS_PATH
	DirAccess.remove_absolute(TEST_SETTINGS)
	DirAccess.remove_absolute(Server.feedback.path())
	DirAccess.remove_absolute(TEST_ROOT)
	SaveSession.root_override = ""
	Accessibility.load_settings()
	Server.reset()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Accessibility._input(event)


func test_settings_are_kept() -> void:
	Accessibility.set_text_size(1.3)
	Accessibility.set_relaxed(true)
	Accessibility.set_toggle_holds(true)
	Accessibility.text_size = 1.0
	Accessibility.relaxed = false
	Accessibility.load_settings()
	assert_almost_eq(Accessibility.text_size, 1.3, 0.001)
	assert_almost_eq(get_tree().root.content_scale_factor, 1.3, 0.001)
	assert_true(Accessibility.relaxed and Accessibility.toggle_holds)


func test_relaxed_is_easier_but_pays_the_same() -> void:
	assert_eq(Accessibility.leisure(), GameData.leisure)
	Accessibility.set_relaxed(true)
	var easy: LeisureConfig = Accessibility.leisure()
	assert_gt(easy.hit_window, GameData.leisure.hit_window)
	assert_lt(easy.sway, GameData.leisure.sway)
	assert_lt(easy.tension_rise, GameData.leisure.tension_rise)
	assert_eq([easy.archery_xp, easy.good_round, easy.arrows, easy.song_done_from],
		[GameData.leisure.archery_xp, GameData.leisure.good_round, GameData.leisure.arrows, GameData.leisure.song_done_from])
	assert_gt(Accessibility.fire_game().good_glow.y, GameData.fire_game.good_glow.y)
	assert_eq(Accessibility.fire_game().steps.size(), GameData.fire_game.steps.size())
	assert_lt(Accessibility.song_speed(), 1.0)


func test_holds_can_be_toggled() -> void:
	_press(&"sprint")
	assert_false(Accessibility.is_held(&"sprint"), "ohne Einstellung zählt nur die gedrückte Taste")
	Accessibility.set_toggle_holds(true)
	_press(&"sprint")
	assert_true(Accessibility.is_held(&"sprint"))
	_press(&"sprint")
	assert_false(Accessibility.is_held(&"sprint"))
	_press(&"dive")
	Events.menu_toggled.emit(true)
	assert_false(Accessibility.is_held(&"dive"), "ein Fenster schaltet alles aus")
	Events.menu_toggled.emit(false)


func test_feedback_is_stored_without_a_name() -> void:
	assert_true(Server.feedback.request_send(ME, "idee", "Mehr Kühe auf der Alp, bitte!", {"fps": 60, "name": "Fuchs", "place": "Lindwil"}).ok)
	var line: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Server.feedback.path()).strip_edges())
	assert_eq(line["text"], "Mehr Kühe auf der Alp, bitte!")
	assert_eq(line["place"], "Lindwil")
	assert_false(line.has("name"))
	assert_false(Server.feedback.request_send(ME, "lob", "Gleich nochmals etwas", {}).ok, "Pause dazwischen")
	Server.feedback.forget(ME)
	assert_true(Server.feedback.request_send(ME, "lob", "Zweite Zeile", {}).ok)
	assert_eq(FileAccess.get_file_as_string(Server.feedback.path()).strip_edges().split("\n").size(), 2, "hängt an")


func test_feedback_refuses_bad_input() -> void:
	assert_false(Server.feedback.request_send(ME, "quatsch", "Hallo zusammen", {}).ok)
	assert_false(Server.feedback.request_send(ME, "idee", "hm", {}).ok)
	assert_false(Server.feedback.request_send(ME, "idee", "Ruf mich an: 079 123 45 67", {}).ok)
	assert_false(Client._run_action(ME, &"feedback", ["idee", 5, {}]).ok)
	assert_false(FileAccess.file_exists(Server.feedback.path()))
