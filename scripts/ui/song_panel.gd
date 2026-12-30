# Musik am Lagerfeuer: links die Lieder, rechts die Saiten. Zwei Arten zu spielen:
#   Einfach      vier Saiten, Tasten 1–4 im richtigen Moment.
#   Mit Griffen  wie auf einer echten Gitarre, mit dem Rondo: links den Griff wählen (Tasten 1–8), rechts zupfen
#                (sechs Tasten oder Maus) oder alle Saiten anschlagen (Leertaste oder mit der Maus darüberstreichen).
#                Welche Taste was tut und was als Nächstes kommt, steht immer da (GuitarGuide, dazu die Tasten im Bild).
# Der Server prüft, ob Gitarre, Feuer und Rondo da sind, und gibt die Erfahrung (LeisureService.request_song).
class_name SongPanel
extends MenuPanel

const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
const PAD_BUTTONS: Array[JoyButton] = [JOY_BUTTON_X, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y]
const STRING_SOUNDS: Array[StringName] = [&"guitar_g", &"guitar_d", &"guitar_a", &"guitar_e"]
## Mit Griffen: Tasten für die Griffe, Tasten und Geräusche für die sechs Saiten (tiefe E-Saite zuerst).
const CHORD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
const PLUCK_KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y]
const GUITAR_SOUNDS: Array[StringName] = [&"guitar_low_e", &"guitar_low_a", &"guitar_d", &"guitar_mid_g", &"guitar_mid_h", &"guitar_e"]
## Schnarrende Saite, wenn man sich vergreift.
const BUZZ_SOUND: StringName = &"guitar_buzz"
## Bank am Feuer: so weit sucht die Figur einen Sitzplatz.
const SEAT_DISTANCE: float = 5.0
## Ist der Bildschirm niedriger (grosse Schrift), macht das Fenster mit Griffen während eines Lieds Platz wie auf dem Handy.
const ROOMY_HEIGHT: float = 700.0

var play: SongPlay = null
## Fortgeschrittener Modus?
var with_chords: bool = false

var _player: Player
var _board: SongBoard
var _guitar: GuitarBoard
var _guide: GuitarGuide
var _chords: HFlowContainer
var _lyrics: Label
var _list: VBoxContainer
var _modes: HBoxContainer
# Mit Touch oder grosser Schrift liegen die Griffe während eines Lieds links und die Saiten rechts, für jeden Daumen eine Seite.
var _left_hand: VBoxContainer
var _right_hand: VBoxContainer
var _status: Label
var _simple_button: Button
var _chords_button: Button
var _hint: Label
# Zuletzt mit dem Gamepad gespielt? Dann zeigt die Anleitung dessen Knöpfe.
var _uses_pad: bool = false
# Bis zu diesem Ton hat die Melodie schon mitgespielt.
var _melody_next: int = 0


func _ready() -> void:
	panel_width = 940.0
	super()
	set_title("Musik am Feuer")
	_modes = HBoxContainer.new()
	var modes: HBoxContainer = _modes
	modes.add_theme_constant_override("separation", 10)
	add_content(modes)
	_simple_button = _mode_button("Einfach", false)
	modes.add_child(_simple_button)
	_chords_button = _mode_button("Mit Griffen", true)
	modes.add_child(_chords_button)
	_hint = make_label("", 15)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modes.add_child(_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_content(row)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(230, 0)
	row.add_child(_list)
	_left_hand = VBoxContainer.new()
	_left_hand.custom_minimum_size = _list.custom_minimum_size
	row.add_child(_left_hand)
	_right_hand = VBoxContainer.new()
	var right: VBoxContainer = _right_hand
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_board = SongBoard.new()
	_board.string_pressed.connect(strike)
	right.add_child(_board)
	_lyrics = make_label("", 18)
	_lyrics.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # Liedtexte bleiben in ihrer Sprache
	_lyrics.custom_minimum_size = Vector2(0, 52)
	right.add_child(_lyrics)
	_guide = GuitarGuide.new()
	right.add_child(_guide)
	_guitar = GuitarBoard.new()
	_guitar.strum_strings = GameData.leisure.strum_strings
	_guitar.string_plucked.connect(pluck)
	_guitar.strings_brushed.connect(func() -> void: _count_strum())
	right.add_child(_guitar)
	_chords = HFlowContainer.new()
	right.add_child(_chords)
	_status = make_label("", 17)
	_status.custom_minimum_size = Vector2(0, 28)
	right.add_child(_status)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_put_guitar_away())
	InputMode.changed.connect(_show_controls)
	Client.progression_changed.connect(func() -> void:
		if visible:
			_fill_list())


## Vor dem Öffnen: Wer spielt?
func take_guitar(player: Player) -> void:
	_player = player


func refresh() -> void:
	set_mode(with_chords)
	if _player != null:
		for spot: RestSpot in get_tree().get_nodes_in_group(RestSpot.GROUP):
			if spot.global_position.distance_to(_player.global_position) < SEAT_DISTANCE:
				_player.sit_on(spot.seat_for(_player.global_position))
				break


## Zwischen «Einfach» und «Mit Griffen» wechseln. Ohne Rondo bleibt es beim einfachen Modus.
func set_mode(use_chords: bool) -> void:
	with_chords = use_chords and _has_songbook()
	_stop_song()
	_board.visible = not with_chords
	for part: Control in [_guitar, _chords, _lyrics]:
		part.visible = with_chords
	_make_room()
	_lyrics.text = ""
	_show_chords(_free_chords())
	_fill_list()
	if InputMode.is_touch:
		_status.text = tr("Griff antippen, dann eine Saite zupfen oder über alle streichen.") if with_chords \
			else tr("Wähle ein Lied. Tippe auf die Saite, wenn der Ton im Kreis ist.")
	elif with_chords:
		_status.text = tr("Mit der Maus: Griff und Saite anklicken, oder über die Saiten streichen.")
	else:
		_status.text = tr("Wähle ein Lied. Schlag die Saite mit den Tasten 1 bis 4 an, wenn der Ton im Kreis ist.")


func start(song: SongData) -> void:
	if song.needs_printed_book and not ClientProfile.owns_rondo():
		return
	_melody_next = 0
	if with_chords:
		var guitar_play := GuitarPlay.new(song, Accessibility.leisure())
		play = guitar_play
		_guitar.play = guitar_play
		_show_chords(song.used_chords())
	else:
		play = SongPlay.new(song, Accessibility.leisure())
		_board.play = play
	_make_room()
	_status.text = tr(song.display_name) if song.description.is_empty() else tr("%s – %s") % [tr(song.display_name), tr(song.description)]


## Einfacher Modus: eine Saite anschlagen. Ohne laufendes Lied klingt sie einfach (frei spielen).
func strike(string_index: int) -> void:
	var semitones: float = 0.0
	if play != null:
		var note: int = play.strike(string_index)
		if note >= 0:
			semitones = play.song.notes[note].z
	_board.ring(string_index)
	Sounds.play(STRING_SOUNDS[string_index], 0.0, pow(2.0, semitones / 12.0))


## Mit Griffen: Die linke Hand greift. Der Griff bleibt, bis ein anderer kommt.
func hold_chord(index: int) -> void:
	if index < 0 or index >= _chords.get_child_count():
		return
	for button: ChordButton in _chords.get_children():
		button.button_pressed = button.get_index() == index
	_guitar.held = (_chords.get_child(index) as ChordButton).chord


## Mit Griffen: eine Saite zupfen (0 = tiefe E-Saite).
func pluck(string_index: int) -> void:
	var guitar_play := play as GuitarPlay
	var is_wrong: bool = false
	if guitar_play != null:
		is_wrong = guitar_play.pluck(string_index, _held_id()) < 0 and guitar_play.sounds_wrong(string_index, _held_id())
		_tell_wrong_chord(guitar_play)
	_sound_string(string_index, is_wrong)
	if is_wrong:
		Sounds.play(BUZZ_SOUND)


## Mit Griffen: alle Saiten anschlagen, von tief nach hoch.
func strum() -> void:
	var is_wrong: bool = _count_strum()
	for index: int in GuitarPlay.STRING_COUNT:
		var delay: float = index * GameData.leisure.strum_spread
		if delay <= 0.0:
			_sound_string(index, is_wrong)
		else:
			get_tree().create_timer(delay).timeout.connect(_sound_string.bind(index, is_wrong))


# Zählt den Anschlag und sagt, ob er falsch klingt. Beim Streichen mit der Maus klingen die Saiten schon vorher, dann schnarrt es nur dazu.
func _count_strum() -> bool:
	var guitar_play := play as GuitarPlay
	if guitar_play == null:
		return false
	var is_wrong: bool = guitar_play.strum(_held_id()) < 0 and guitar_play.sounds_wrong(SongData.STRUM, _held_id())
	_tell_wrong_chord(guitar_play)
	if is_wrong:
		Sounds.play(BUZZ_SOUND)
	return is_wrong


func _tell_wrong_chord(guitar_play: GuitarPlay) -> void:
	if guitar_play.was_wrong_chord:
		_status.text = tr("Hier braucht es einen anderen Griff.")


func _held_id() -> String:
	return _guitar.held.id if _guitar.held != null else ""


# Falsch gespielt klingt die Saite verstimmt, wie wenn der Finger neben dem Bund liegt.
func _sound_string(index: int, is_wrong: bool = false) -> void:
	var fret: int = _guitar.held.frets[index] if _guitar.held != null else 0
	if fret < 0:
		return  # Diese Saite klingt bei dem Griff nicht mit.
	_guitar.ring(index)
	var off_key: float = GameData.leisure.wrong_detune * randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0) if is_wrong else 0.0
	Sounds.play(GUITAR_SOUNDS[index], 0.0, pow(2.0, (fret + off_key) / 12.0))


func _input(event: InputEvent) -> void:
	_note_device(event)
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	if _press_chord_mode(event) if with_chords else _press_simple_mode(event):
		get_viewport().set_input_as_handled()


# Tastatur oder Gamepad? Danach richtet sich, welche Tasten die Anleitung zeigt.
func _note_device(event: InputEvent) -> void:
	var is_pad: bool = event is InputEventJoypadButton
	if is_pad != _uses_pad and (is_pad or event is InputEventKey):
		_uses_pad = is_pad
		_show_controls()


func _press_simple_mode(event: InputEvent) -> bool:
	var index: int = -1
	if event is InputEventKey:
		index = KEYS.find((event as InputEventKey).physical_keycode)
	elif event is InputEventJoypadButton and play != null:
		index = PAD_BUTTONS.find((event as InputEventJoypadButton).button_index)
	if index >= 0:
		strike(index)
	return index >= 0


func _press_chord_mode(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key: Key = (event as InputEventKey).physical_keycode
		if key in CHORD_KEYS:
			hold_chord(CHORD_KEYS.find(key))
		elif key in PLUCK_KEYS:
			pluck(PLUCK_KEYS.find(key))
		elif key == KEY_SPACE:
			strum()
		else:
			return false
		return true
	if event is InputEventJoypadButton and play != null:
		# Gamepad: Schultertasten wechseln den Griff, A schlägt an, X zupft die Saite, die gerade dran ist.
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				_step_chord(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_step_chord(1)
			JOY_BUTTON_A:
				strum()
			JOY_BUTTON_X:
				var next: int = (play as GuitarPlay).next_open()
				if next >= 0 and not (play as GuitarPlay).is_strum(next):
					pluck(int(play.song.strokes[next].y))
			_:
				return false
		return true
	return false


func _step_chord(step: int) -> void:
	var current: int = -1
	for button: ChordButton in _chords.get_children():
		if button.button_pressed:
			current = button.get_index()
	hold_chord(posmod(current + step, maxi(_chords.get_child_count(), 1)) if current >= 0 else 0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _player != null:
		_player.keep_performing(FigureMoves.PLAY_GUITAR if _player.is_sitting() else FigureMoves.PLAY_GUITAR_GROUND, GameData.leisure.guitar)
	if play == null:
		return
	play.advance(delta * Accessibility.song_speed())
	if with_chords:
		_accompany()
	if play.is_over():
		_finish()


# Mit Griffen: Die Melodie klingt nur, wenn man den Anschlag dazu trifft; daneben bleibt sie bis zum nächsten stumm.
# Text und nächster Griff wandern immer mit.
func _accompany() -> void:
	var song: SongData = play.song
	var guitar_play := play as GuitarPlay
	while _melody_next < song.notes.size() and song.seconds_of(_melody_next) <= play.time:
		var note: Vector3 = song.notes[_melody_next]
		var stroke: int = guitar_play.stroke_at(note.x)
		var is_hit: bool = stroke < 0 or play.results[stroke] != SongPlay.Hit.NONE
		if not is_hit and not play.is_missed(stroke):
			break  # Der Anschlag kann noch kommen, so lange wartet der Ton.
		_melody_next += 1
		if is_hit:
			Sounds.play(STRING_SOUNDS[int(note.y)], GameData.leisure.melody_db, pow(2.0, note.z / 12.0))
	var line: int = maxi(song.lyric_at(play.time * song.tempo / 60.0), 0)
	_lyrics.text = "\n".join(song.lyrics.slice(line, line + 2))
	var next: int = guitar_play.next_open()
	var due: String = guitar_play.chord_of(next) if next >= 0 else ""
	for button: ChordButton in _chords.get_children():
		button.is_due = button.chord.id == due
	_show_next_step(guitar_play, next)


# Der nächste Handgriff in Worten und Tasten: welcher Griff, dann welche Saite oder alle.
func _show_next_step(guitar_play: GuitarPlay, next: int) -> void:
	if next < 0:
		_guide.show_text("")
		return
	var chord_id: String = guitar_play.chord_of(next)
	var is_strum: bool = guitar_play.is_strum(next)
	var string_index: int = int(play.song.strokes[next].y)
	var chord_key: String = ""
	var stroke_key: String = ""
	var stroke: String = tr("alle Saiten") if is_strum else tr("zupfen")
	match _device():
		GuitarGuide.Device.KEYS:
			chord_key = _guitar.chord_keys.get(chord_id, "")
			stroke_key = _strum_key_name() if is_strum else _key_name(PLUCK_KEYS[string_index])
		GuitarGuide.Device.PAD:
			chord_key = _pad_key_to(chord_id)
			stroke_key = GuitarGuide.PAD_STRUM if is_strum else GuitarGuide.PAD_PLUCK
		GuitarGuide.Device.TOUCH:
			stroke = tr("über alle Saiten streichen") if is_strum else tr("Saite %s antippen") % GuitarBoard.STRING_NAMES[string_index]
	_guide.show_step(GameData.get_chord(chord_id).chord_name, chord_key, _held_id() == chord_id, stroke_key, stroke, guitar_play.is_now(next))


# Mit welcher Schultertaste kommt man schneller zu diesem Griff? (siehe _step_chord)
func _pad_key_to(chord_id: String) -> String:
	var current: int = -1
	var wanted: int = 0
	for button: ChordButton in _chords.get_children():
		if button.button_pressed:
			current = button.get_index()
		if button.chord.id == chord_id:
			wanted = button.get_index()
	var steps: int = posmod(wanted - current, maxi(_chords.get_child_count(), 1))
	return GuitarGuide.PAD_NEXT if current < 0 or steps * 2 <= _chords.get_child_count() else GuitarGuide.PAD_PREVIOUS


func _device() -> GuitarGuide.Device:
	if InputMode.is_touch:
		return GuitarGuide.Device.TOUCH
	return GuitarGuide.Device.PAD if _uses_pad else GuitarGuide.Device.KEYS


# Schreibt die Tasten an: in die Anleitung und auf die Saiten. Nötig, wenn die Griffe oder das Eingabegerät wechseln.
func _show_controls() -> void:
	var pluck_names: PackedStringArray = []
	var chord_names: PackedStringArray = []
	_guitar.chord_keys.clear()
	var device: GuitarGuide.Device = _device()
	for button: ChordButton in _chords.get_children():
		button.shows_key = device == GuitarGuide.Device.KEYS
	if device == GuitarGuide.Device.KEYS:
		for key: Key in PLUCK_KEYS:
			pluck_names.append(_key_name(key))
		for button: ChordButton in _chords.get_children():
			if not button.key_name.is_empty():
				chord_names.append(button.key_name)
				_guitar.chord_keys[button.chord.id] = button.key_name
		_guitar.show_keys(pluck_names, _strum_key_name(), true)
	elif device == GuitarGuide.Device.PAD:
		pluck_names.resize(PLUCK_KEYS.size())
		pluck_names.fill(GuitarGuide.PAD_PLUCK)
		_guitar.show_keys(pluck_names, GuitarGuide.PAD_STRUM, false)
	else:
		_guitar.show_keys(pluck_names, "", false)
	_guide.show_legend(device, chord_names, pluck_names, _strum_key_name())
	if play == null:
		_guide.show_text(tr("Wähle ein Lied, oder spiel einfach frei."))
	_make_room()


func _finish() -> void:
	var share: float = play.share()
	var text: String = tr("Nochmals, etwas ruhiger?")
	if share >= GameData.leisure.song_learned_from:
		text = tr("Dieses Lied kannst du!")
	elif share >= GameData.leisure.song_done_from:
		text = tr("Das klingt gut! Ab %d %% kannst du das Lied.") % roundi(GameData.leisure.song_learned_from * 100.0)
	_status.text = tr("%d %% getroffen. %s") % [roundi(share * 100.0), text]
	if share >= GameData.leisure.song_done_from:
		Client.song(play.song.id, play.hit_count(), with_chords)
	_stop_song()
	_fill_list()


func _stop_song() -> void:
	play = null
	_board.play = null
	_guitar.play = null
	_show_controls()


# Auf dem Handy und mit grosser Schrift ist zu wenig Platz für alles: Während eines Lieds verschwinden Liste und Auswahl.
# Mit Touch werden die Saiten dafür hoch.
func _make_room() -> void:
	var config: TouchConfig = InputMode.TOUCH_CONFIG
	var is_small: bool = InputMode.is_touch or with_chords and get_viewport_rect().size.y < ROOMY_HEIGHT
	var is_playing: bool = is_small and play != null
	_modes.visible = not is_playing
	_list.visible = not is_playing
	_left_hand.visible = is_playing and with_chords
	_lyrics.visible = with_chords and (is_playing or not is_small)
	# Auf dem Handy steht der nächste Handgriff anstelle des Hinweises unten, sonst reicht die Höhe nicht.
	_guide.visible = with_chords and (is_playing or not InputMode.is_touch)
	_status.visible = not (is_playing and with_chords and InputMode.is_touch)
	_board.custom_minimum_size.y = config.song_board_height if InputMode.is_touch else SongBoard.HEIGHT
	_guitar.custom_minimum_size.y = config.guitar_board_height if is_playing and InputMode.is_touch else GuitarBoard.HEIGHT
	var home: VBoxContainer = _left_hand if is_playing and with_chords else _right_hand
	if _chords.get_parent() != home:
		_chords.reparent(home, false)
	if home == _right_hand:
		home.move_child(_chords, _status.get_index() - (1 if _chords.get_index() < _status.get_index() else 0))


func _fill_list() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var state: PlayerState = Client.get_state()
	_fill_modes(state)
	var owns_book: bool = ClientProfile.owns_rondo()
	var locked: int = 0
	for song: SongData in GameData.get_all_songs():
		if not song.is_playable(with_chords) or song.in_songbook and not _has_songbook():
			continue
		var best: int = state.progression.get_stat(LeisureService.stat_key(song.id, with_chords)) if state != null else 0
		var is_learned: bool = best >= roundi(GameData.leisure.song_learned_from * 100.0)
		var button := Button.new()
		button.name = "Song_" + song.id
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = ("✓ " if is_learned else "") + tr(song.display_name) + ("  (%d %%)" % best if best > 0 else "")
		button.focus_mode = Control.FOCUS_NONE  # sonst löst die Leertaste das Lied neu aus
		button.pressed.connect(start.bind(song))
		if song.needs_printed_book and not owns_book:
			button.disabled = true
			button.tooltip_text = "Nur mit dem gedruckten Rondo"
			locked += 1
		_list.add_child(button)
	if locked > 0:
		var note: Label = make_label("Graue Lieder gibt es nur für Leute, die das Rondo als gedrucktes Buch besitzen. Gehört es dir? Sag es in den Einstellungen bei «Liederbuch Rondo».", 14)
		note.name = "BookNote"
		_list.add_child(note)


# Die zwei Knöpfe oben und daneben, was noch fehlt.
func _fill_modes(state: PlayerState) -> void:
	_simple_button.button_pressed = not with_chords
	_chords_button.button_pressed = with_chords
	_chords_button.disabled = not _has_songbook()
	if state == null or _has_songbook():
		_hint.text = ""
	elif state.progression.is_unlocked(GameData.leisure.songbook):
		_hint.text = tr("Dafür brauchst du das Rondo. Ayla weiss, wo eines liegt, und im Dorfladen gibt es eines zu kaufen.")
	else:
		_hint.text = tr(GameData.leisure.songbook.needs_text)


func _mode_button(text: String, use_chords: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(set_mode.bind(use_chords))
	return button


func _has_songbook() -> bool:
	var state: PlayerState = Client.get_state()
	return state != null and LeisureService.has_songbook(state)


func _free_chords() -> Array[String]:
	var result: Array[String] = []
	for chord: ChordData in GameData.get_all_chords().slice(0, GameData.leisure.free_chords):
		result.append(chord.id)
	return result


func _show_chords(chord_ids: Array[String]) -> void:
	for child: Node in _chords.get_children():
		_chords.remove_child(child)
		child.queue_free()
	_guitar.held = null
	for index: int in chord_ids.size():
		var key_name: String = str(index + 1) if index < CHORD_KEYS.size() else ""
		var button := ChordButton.new(GameData.get_chord(chord_ids[index]), key_name)
		button.pressed.connect(hold_chord.bind(index))
		_chords.add_child(button)
	_show_controls()


func _strum_key_name() -> String:
	return _key_name(KEY_SPACE)


# Was auf dieser Taste steht. Die sechs Zupftasten heissen auf einer Schweizer Tastatur Q W E R T Z.
func _key_name(key: Key) -> String:
	var event := InputEventKey.new()
	event.physical_keycode = key
	return InputNames.describe_event(event)


func _put_guitar_away() -> void:
	_stop_song()
	if _player != null:
		_player.stop_performing()
	_player = null
