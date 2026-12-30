# Das Rondo (E-158): Lieder ab 90 % gelernt, danach das Buch finden oder kaufen und mit Griffen spielen.
extends GutTest

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")
const ID: int = Server.LOCAL_PLAYER_ID
const PROFILE: String = "user://test_songbook_profile.json"

var _main: Node
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	ClientProfile.path_override = PROFILE
	Server.reset()
	_main = MAIN.instantiate()
	add_child(_main)
	await wait_physics_frames(5)
	_player = _main.get_node("Player") as Player


func after_all() -> void:
	SaveSession.enabled = true
	ClientProfile.delete()
	ClientProfile.path_override = ""
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	_state().progression.stats.clear()
	_state().inventory.remove("rondo", _state().inventory.count("rondo"))
	# Im Zeitraffer gespielte Lieder belegen sonst alle Stimmen, und der nächste Test hört nichts.
	for voice: AudioStreamPlayer in Sounds._flat_players:
		voice.stop()


func _state() -> PlayerState:
	return Server.get_state(ID)


func _go_to(place: Vector3) -> void:
	_player.restore_transform(place, 0.0)
	await wait_physics_frames(3)


func _go_to_fire() -> void:
	await _go_to((_main.get_node("World/Interactables/Leihgitarre") as Node3D).global_position + Vector3(0, 0.1, 1.2))


# Spielt ein Grundlied einfach und trifft diesen Anteil.
func _play(song: SongData, share: float) -> RequestResult:
	return Server.leisure.request_song(ID, song.id, ceili(song.notes.size() * share))


func _learn_all() -> void:
	for song: SongData in GameData.get_all_songs():
		if not song.in_songbook:
			assert_true(_play(song, 1.0).ok, song.id)


func test_chords_are_complete() -> void:
	assert_gt(GameData.get_all_chords().size(), 30)
	for chord: ChordData in GameData.get_all_chords():
		assert_eq(chord.frets.size(), GuitarPlay.STRING_COUNT, chord.id)
		assert_false(chord.chord_name.is_empty(), chord.id)


func test_every_song_with_chords_can_be_played_to_the_end() -> void:
	for song: SongData in GameData.get_all_songs():
		assert_false(song.source.is_empty() or song.rights.is_empty(), "%s: Quelle und Rechte" % song.id)
		assert_eq(song.chord_ids.size(), song.chord_beats.size(), song.id)
		assert_eq(song.lyrics.size(), song.lyric_beats.size(), song.id)
		assert_between(song.used_chords().size(), 0 if song.strokes.is_empty() else 1, SongPanel.CHORD_KEYS.size(), "%s: ein Griff je Taste" % song.id)
		var play := GuitarPlay.new(song, GameData.leisure)
		for index: int in play.event_count():
			var chord: ChordData = GameData.get_chord(play.chord_of(index))
			assert_not_null(chord, "%s: Griff %s" % [song.id, play.chord_of(index)])
			play.time = play.seconds_of(index)
			var string: int = int(song.strokes[index].y)
			assert_eq(play.strum(chord.id) if play.is_strum(index) else play.pluck(string, chord.id), index, song.id)
			assert_false(not play.is_strum(index) and chord.is_muted(string), "%s: gezupfte Saite klingt" % song.id)
		assert_eq(play.hit_count(), song.strokes.size(), song.id)


func test_wrong_chord_or_string_does_not_count() -> void:
	var play := GuitarPlay.new(GameData.get_song("tannbach"), GameData.leisure)
	play.time = 0.0
	assert_eq(play.pluck(0, "c"), -1, "falscher Griff")
	assert_true(play.was_wrong_chord)
	assert_eq(play.pluck(1, "g"), -1, "falsche Saite")
	assert_false(play.was_wrong_chord)
	assert_eq(play.strum("g"), -1, "zupfen, nicht anschlagen")
	assert_eq(play.pluck(0, "g"), 0)


func test_a_song_is_learned_from_ninety_percent() -> void:
	await _go_to_fire()
	var song: SongData = GameData.get_song("sternenlager")
	assert_true(_play(song, 0.7).ok, "gelungen, zählt für Aufgaben")
	assert_eq(_state().progression.get_stat("songs_played"), 1)
	assert_eq(_state().progression.get_stat("songs_learned"), 0, "aber noch nicht gelernt")
	_play(song, 0.95)
	_play(song, 1.0)
	assert_eq(_state().progression.get_stat("songs_learned"), 1, "zählt nur einmal")


func test_songbook_is_sold_once_the_songs_are_learned() -> void:
	var rondo: ItemData = GameData.leisure.songbook
	_state().progression.batzen = 500
	var imhof := (_main.get_node("World/Interactables/Imhof") as Node3D).global_position + Vector3(0, 0.1, 1.4)
	await _go_to(imhof)
	assert_false(Server.request_buy(ID, "dorfladen", rondo.id, 1).ok, "erst die Grundlieder")
	var ayla_quest: QuestData = GameData.get_quest("side_rondo")
	_state().quest_log.load_from_dict({"completed": ayla_quest.required_quests})
	assert_false(HomeService.can_accept(get_tree(), _state(), ayla_quest))
	await _go_to_fire()
	_learn_all()
	assert_eq(_state().progression.get_stat("songs_learned"), rondo.needs_stat_amount, "die Grundlieder reichen genau")
	assert_true(HomeService.can_accept(get_tree(), _state(), ayla_quest), "Ayla erzählt vom vergessenen Rondo")
	await _go_to(imhof)
	assert_true(Server.request_buy(ID, "dorfladen", rondo.id, 1).ok)
	assert_true(LeisureService.has_songbook(_state()))


func test_forgotten_songbook_lies_in_the_shelter() -> void:
	var book := _main.get_node("World/UnterstandFalkenhuegel/Rondo") as TaskSpot
	assert_false(book.visible, "ohne Aufgabe liegt dort nichts")
	_state().quest_log.load_from_dict({"active": {"side_rondo": {"step": 0, "progress": 0}}})
	Client.quests_changed.emit()
	assert_true(book.visible)
	await _go_to(book.global_position + book.global_basis * Vector3(0, -0.3, -1.2))
	var spot := book.get_node("Interactable") as Interactable
	assert_eq((_player.find_children("*", "Interactor", true, false)[0] as Interactor).current_target, spot, "das Buch, nicht die Bank")
	spot.interact(_player)
	await wait_physics_frames(2)
	assert_true(LeisureService.has_songbook(_state()), "jetzt gehört es mir")
	assert_eq(_state().quest_log.get_step("side_rondo"), 1)


func test_playing_with_chords_needs_the_songbook() -> void:
	await _go_to_fire()
	var song: SongData = GameData.get_song("funken")
	_state().quest_log.load_from_dict({"active": {"side_rondo": {"step": 1, "progress": 0}}})
	assert_false(Server.leisure.request_song(ID, song.id, song.strokes.size(), true).ok, "ohne Rondo")
	_state().inventory.add("rondo", 1)
	assert_true(Server.leisure.request_song(ID, song.id, song.strokes.size(), true).ok)
	assert_eq(_state().progression.get_stat("chords:funken"), 100)
	assert_eq(_state().progression.get_stat("song:funken"), 0, "der einfache Modus zählt für sich")
	assert_eq(_state().quest_log.get_step("side_rondo"), 2)


# Für die Prüfung bekommt ein eigenes Lied kurz die Sperre, die später die Lieder aus dem Buch haben (E-161).
func test_some_songs_need_the_printed_book() -> void:
	await _go_to_fire()
	_state().inventory.add("rondo", 1)
	var song: SongData = GameData.get_song("funken")
	var panel := _main.find_child("SongPanel", true, false) as SongPanel
	song.needs_printed_book = true
	ClientProfile.set_owns_rondo(false)
	Events.songs_requested.emit()
	await wait_process_frames(2)
	assert_true((panel.find_child("Song_funken", true, false) as Button).disabled)
	assert_false((panel.find_child("Song_tannbach", true, false) as Button).disabled, "die anderen bleiben offen")
	assert_not_null(panel.find_child("BookNote", true, false))
	panel.start(song)
	assert_null(panel.play)
	Client.song(song.id, song.notes.size())
	assert_eq(_state().progression.get_stat("song:funken"), 0, "auch der Server sagt nein")
	assert_false(Server.leisure.request_song(ID, song.id, song.strokes.size(), true).ok, "das Rondo im Spiel ersetzt das Buch nicht")

	ClientProfile.set_owns_rondo(true)
	panel.refresh()
	assert_false((panel.find_child("Song_funken", true, false) as Button).disabled)
	assert_null(panel.find_child("BookNote", true, false))
	Client.song(song.id, song.notes.size())
	assert_eq(_state().progression.get_stat("song:funken"), 100)
	song.needs_printed_book = false
	(_main.find_child("HUD", true, false) as Hud).close_panel()


func test_some_songs_are_only_for_chords() -> void:
	await _go_to_fire()
	_state().inventory.add("rondo", 1)
	ClientProfile.set_owns_rondo(true)
	var song: SongData = GameData.get_song("eine_seefahrt")
	assert_false(song.notes.is_empty(), "die Melodie spielt leise mit")
	Events.songs_requested.emit()
	await wait_process_frames(2)
	var panel := _main.find_child("SongPanel", true, false) as SongPanel
	panel.set_mode(false)
	assert_null(panel.find_child("Song_eine_seefahrt", true, false), "bei «Einfach» gibt es das Lied nicht")
	assert_false(Server.leisure.request_song(ID, song.id, song.notes.size(), false, true).ok)
	panel.set_mode(true)
	assert_not_null(panel.find_child("Song_eine_seefahrt", true, false))
	assert_true(Server.leisure.request_song(ID, song.id, song.strokes.size(), true, true).ok)
	(_main.find_child("HUD", true, false) as Hud).close_panel()


func test_basic_songs_never_need_the_printed_book() -> void:
	for song: SongData in GameData.get_all_songs():
		assert_false(song.needs_printed_book and not song.in_songbook, "%s: Die Geschichte braucht die Grundlieder" % song.id)


func test_panel_plays_a_whole_song_with_chords() -> void:
	await _go_to_fire()
	Events.songs_requested.emit()
	await wait_process_frames(2)
	var panel := _main.find_child("SongPanel", true, false) as SongPanel
	assert_true(panel.visible)
	panel.set_mode(true)
	assert_false(panel.with_chords, "ohne Rondo bleibt es einfach")
	_state().inventory.add("rondo", 1)
	panel.set_mode(true)
	assert_true(panel.with_chords)
	panel.start(GameData.get_song("funken"))
	var play := panel.play as GuitarPlay
	var chords: Array[String] = play.song.used_chords()
	for index: int in play.event_count():
		play.time = play.seconds_of(index)
		var key := InputEventKey.new()
		key.pressed = true
		key.physical_keycode = SongPanel.CHORD_KEYS[chords.find(play.chord_of(index))]
		panel._input(key)
		key.physical_keycode = KEY_SPACE
		panel._input(key)
	assert_eq(play.share(), 1.0, "mit Tasten gespielt")
	play.time += 5.0
	await wait_process_frames(3)
	assert_null(panel.play, "fertig")
	assert_eq(_state().progression.get_stat("chords:funken"), 100)
	(_main.find_child("HUD", true, false) as Hud).close_panel()


# Die Bedienung steht während des Spielens da: welcher Griff, welche Saite, mit welcher Taste (E-165).
func test_guide_shows_what_to_press() -> void:
	await _go_to_fire()
	_state().inventory.add("rondo", 1)
	Events.songs_requested.emit()
	await wait_process_frames(2)
	var panel := _main.find_child("SongPanel", true, false) as SongPanel
	panel.set_mode(true)
	panel.set_process(false)  # die Zeit stellt der Test
	var guide: GuitarGuide = panel._guide
	assert_true(guide.is_visible_in_tree())
	assert_true(guide._invitation.visible, "ohne Lied: eine Einladung statt eines Handgriffs")
	assert_eq(_legend_keys(guide), ["1", "8", "Q", "W", "E", "R", "T", panel._key_name(KEY_Y), "Leertaste"])

	var song: SongData = GameData.get_song("sternenlager")
	panel.start(song)
	assert_true(_legend_keys(guide).has(str(song.used_chords().size())), "die Übersicht nennt nur die Griffe dieses Lieds")
	var play := panel.play as GuitarPlay
	for index: int in play.event_count():
		play.time = play.seconds_of(index) - 0.4
		panel.hold_chord(-1 if index == 0 else 0)
		panel._accompany()
		var chord_id: String = play.chord_of(index)
		var is_held: bool = panel._held_id() == chord_id
		assert_true(guide._chord_label.text.ends_with(GameData.get_chord(chord_id).chord_name), "Griff bei %d" % index)
		assert_eq(guide._chord_cap.visible, not is_held, "die Taste steht nur da, solange der Griff noch fehlt")
		assert_eq(guide._chord_cap.text, panel._guitar.chord_keys[chord_id])
		# Wer genau das drückt, was dasteht, trifft.
		_press(panel, SongPanel.CHORD_KEYS[int(guide._chord_cap.text) - 1])
		play.time = play.seconds_of(index)
		panel._accompany()
		assert_true(guide._stroke_cap.is_lit, "jetzt leuchtet die Taste")
		_press(panel, _key_called(panel, guide._stroke_cap.text))
		assert_ne(play.results[index], SongPlay.Hit.NONE, "Anschlag %d" % index)
	assert_eq(play.share(), 1.0)
	panel._stop_song()
	assert_true(guide._invitation.visible)
	panel.set_process(true)
	(_main.find_child("HUD", true, false) as Hud).close_panel()


func test_guide_shows_the_buttons_of_the_gamepad() -> void:
	await _go_to_fire()
	_state().inventory.add("rondo", 1)
	Events.songs_requested.emit()
	await wait_process_frames(2)
	var panel := _main.find_child("SongPanel", true, false) as SongPanel
	panel.set_mode(true)
	panel.set_process(false)
	panel.start(GameData.get_song("sternenlager"))
	_push_pad(panel, JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(_legend_keys(panel._guide), ["LB", "RB", "X", "A"])
	assert_false((panel._chords.get_child(0) as ChordButton).shows_key, "keine Ziffern auf den Griffen")
	var play := panel.play as GuitarPlay
	for index: int in play.event_count():
		play.time = play.seconds_of(index)
		panel._accompany()
		var steps: int = 0
		while panel._guide._chord_cap.visible and steps < 8:
			_push_pad(panel, JOY_BUTTON_RIGHT_SHOULDER if panel._guide._chord_cap.text == "RB" else JOY_BUTTON_LEFT_SHOULDER)
			panel._accompany()
			steps += 1
		assert_lte(steps, panel._chords.get_child_count() / 2, "der kürzere Weg zum Griff")
		_push_pad(panel, JOY_BUTTON_A if panel._guide._stroke_cap.text == "A" else JOY_BUTTON_X)
	assert_eq(play.share(), 1.0, "nur nach der Anzeige gespielt")
	panel._stop_song()
	_press(panel, KEY_1)
	assert_true("Leertaste" in _legend_keys(panel._guide), "eine Taste gedrückt: wieder die Tastatur")
	panel.set_process(true)
	(_main.find_child("HUD", true, false) as Hud).close_panel()


func _legend_keys(guide: GuitarGuide) -> Array:
	return guide._legend.find_children("*", "KeyCap", true, false).map(func(cap: KeyCap) -> String: return cap.text)


func _key_called(panel: SongPanel, key_name: String) -> Key:
	for key: Key in SongPanel.PLUCK_KEYS:
		if panel._key_name(key) == key_name:
			return key
	return KEY_SPACE


func _press(panel: SongPanel, key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = key
	panel._input(event)


func _push_pad(panel: SongPanel, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = button
	panel._input(event)


# Musik gibt es nur für richtige Anschläge (E-162). «guitar_g» kommt nur in der Melodie vor, «guitar_buzz» nur bei Fehlern.
func test_only_correct_playing_makes_music() -> void:
	await _go_to_fire()
	_state().inventory.add("rondo", 1)
	ClientProfile.set_owns_rondo(true)
	Events.songs_requested.emit()
	await wait_process_frames(2)
	var panel := _main.find_child("SongPanel", true, false) as SongPanel
	panel.set_mode(true)
	panel.set_process(false)  # die Zeit stellt der Test
	var heard: Array[StringName] = []
	var listen := func(id: StringName) -> void: heard.append(id)
	Sounds.played.connect(listen)
	var chords: Array[String] = GameData.get_song("eine_seefahrt").used_chords()

	panel.start(GameData.get_song("eine_seefahrt"))
	panel.play.time = 0.05
	panel._accompany()
	assert_false(&"guitar_g" in heard, "nichts gedrückt: der Ton wartet")
	panel.play.time = 0.3
	panel._accompany()
	assert_eq(heard, [] as Array[StringName], "verpasst: Stille")

	panel.start(GameData.get_song("eine_seefahrt"))
	panel.play.time = 0.05
	panel.hold_chord(chords.find("e"))
	panel.strum()
	panel._accompany()
	assert_true(&"guitar_buzz" in heard, "falscher Griff schnarrt")
	assert_false(&"guitar_g" in heard, "und bringt keine Melodie")
	await wait_seconds(0.3)

	heard.clear()
	panel.hold_chord(chords.find("a"))
	panel.strum()
	panel._accompany()
	assert_true(&"guitar_g" in heard, "richtig: Jetzt klingt die Melodie")
	assert_false(&"guitar_buzz" in heard)
	panel.play.time = panel.play.seconds_of(1)
	panel.pluck(5)
	assert_true(&"guitar_buzz" in heard, "falsche Saite schnarrt")
	panel._stop_song()
	heard.clear()
	panel.pluck(5)
	assert_false(&"guitar_buzz" in heard, "ohne Lied spielt man frei")
	Sounds.played.disconnect(listen)
	panel.set_process(true)
	(_main.find_child("HUD", true, false) as Hud).close_panel()


# Mit der Maus streichen heisst: erst einzelne Saiten, dann der Anschlag. Das darf im richtigen Griff nicht schnarren.
func test_brushing_in_the_right_chord_is_not_wrong() -> void:
	var play := GuitarPlay.new(GameData.get_song("eine_seefahrt"), GameData.leisure)
	play.time = 0.05
	assert_eq(play.pluck(0, "a"), -1)
	assert_false(play.sounds_wrong(0, "a"))
	assert_true(play.sounds_wrong(0, "e"), "anderer Griff")
	play.strum("a")
	assert_false(play.sounds_wrong(5, "a"), "die letzten Saiten nach dem gezählten Anschlag")
	play.time = play.seconds_of(1)
	assert_true(play.sounds_wrong(5, "a"), "hier wird gezupft")
	play.time = -1.0
	assert_false(play.sounds_wrong(5, "e"), "vor dem Lied spielt man frei")


func test_brushing_over_the_strings_strums() -> void:
	var board: GuitarBoard = add_child_autofree(GuitarBoard.new())
	board.size = Vector2(620, 230)
	watch_signals(board)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(300, 220)
	board._gui_input(press)
	assert_signal_emitted_with_parameters(board, "string_plucked", [0])
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = Vector2(300, 40)
	board._gui_input(move)
	assert_signal_emit_count(board, "string_plucked", 6, "alle sechs klingen, auch wenn die Maus springt")
	assert_signal_emit_count(board, "strings_brushed", 1)
