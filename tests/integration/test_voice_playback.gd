# Gesprochene Dialoge: Figuren sprechen von ihrem Platz aus, die Erzählstimme liest Meldungen, und der Regler schaltet alles stumm.
extends GutTest

const NPC_SCENE: PackedScene = preload("res://scenes/npc/npc.tscn")
const SETTINGS: String = "user://test_voice_settings.cfg"

var _owl: Npc


func before_all() -> void:
	Sounds.settings_path = SETTINGS


func after_all() -> void:
	Voices.stop()
	Sounds.settings_path = Sounds.SETTINGS_PATH
	Sounds.load_settings()
	DirAccess.remove_absolute(SETTINGS)


func before_each() -> void:
	Sounds.set_volume(&"Master", 0.8)
	Sounds.set_volume(Voices.BUS, 0.9)
	Voices.stop()
	_owl = NPC_SCENE.instantiate() as Npc
	_owl.data = GameData.get_npc("npc_eule")
	_owl.use_schedule = false
	_owl.position = Vector3(4, 0, -3)
	add_child_autofree(_owl)


func _talk() -> TalkResult:
	var talk := TalkResult.new()
	talk.npc_id = _owl.data.id
	talk.npc_name = _owl.data.display_name
	talk.text = _owl.data.greeting
	return talk


func _chapter() -> StoryChapterData:
	return GameData.get_story_chapters()[0]


func test_a_figure_speaks_from_where_it_stands() -> void:
	watch_signals(Voices)
	Voices.say(_owl.data.id, _owl.data.display_name, _owl.data.greeting)
	assert_signal_emitted(Voices, "started")
	assert_string_starts_with(get_signal_parameters(Voices, "started")[0], "npc_eule/")
	assert_true(Voices._near.playing)
	await wait_process_frames(2)
	assert_almost_eq(Voices._near.global_position, _owl.global_position + Vector3.UP * Voices.CONFIG.mouth_height, Vector3.ONE * 0.01)
	Voices.end_dialog()
	assert_false(Voices.is_speaking(), "Fenster zu: Die Figur hört auf")


func test_messages_wait_for_the_figure() -> void:
	Voices.say(_owl.data.id, _owl.data.display_name, _owl.data.greeting)
	Voices.tell("Kapitel 1", _chapter().completion_text)
	assert_true(Voices._near.playing, "Die Figur spricht fertig")
	assert_false(Voices._flat.playing)
	Voices.end_dialog()
	assert_true(Voices.is_speaking(), "Die Erzählstimme kommt noch")
	Voices._process(5.0)
	assert_true(Voices._flat.playing)


func test_other_messages_stay_silent() -> void:
	Voices.tell("Infotafel", "Diesen Text spricht niemand.")
	assert_false(Voices.is_speaking())


func test_the_slider_mutes_everything() -> void:
	assert_gt(Voices.narrate(_chapter().completion_text), 0.0)
	Sounds.set_volume(Voices.BUS, 0.0)
	assert_eq(Voices.narrate(_chapter().completion_text), 0.0)
	assert_false(Voices.is_speaking())


func test_dialog_can_be_heard_again() -> void:
	var panel := DialogPanel.new()
	add_child_autofree(panel)
	panel.show_talk(_talk())
	var repeat := panel.find_child("Repeat", true, false) as Button
	assert_not_null(repeat)
	Voices.say(_owl.data.id, _owl.data.display_name, _owl.data.greeting)
	Voices._near.stop()
	repeat.pressed.emit()
	assert_true(Voices._near.playing)
	Sounds.set_volume(Voices.BUS, 0.0)
	panel.show_talk(_talk())
	await wait_process_frames(1)
	assert_null(panel.find_child("Repeat", true, false), "ohne Stimmen kein Knopf")
