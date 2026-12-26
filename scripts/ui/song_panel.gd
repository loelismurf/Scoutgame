# Musik am Lagerfeuer: links die Lieder, rechts die Saiten. Tasten 1–4 (oder klicken) im richtigen Moment anschlagen.
# Der Server prüft, ob eine Gitarre und ein Feuer da sind, und gibt die Erfahrung (LeisureService.request_song).
class_name SongPanel
extends MenuPanel

const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
const PAD_BUTTONS: Array[JoyButton] = [JOY_BUTTON_X, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y]
const STRING_SOUNDS: Array[StringName] = [&"guitar_g", &"guitar_d", &"guitar_a", &"guitar_e"]
## Bank am Feuer: so weit sucht die Figur einen Sitzplatz.
const SEAT_DISTANCE: float = 5.0

var play: SongPlay = null

var _player: Player
var _board: SongBoard
var _list: VBoxContainer
var _status: Label


func _ready() -> void:
	panel_width = 900.0
	super()
	set_title("Musik am Feuer")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_content(row)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(230, 0)
	row.add_child(_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_board = SongBoard.new()
	_board.string_pressed.connect(strike)
	right.add_child(_board)
	_status = make_label("", 17)
	_status.custom_minimum_size = Vector2(0, 28)
	right.add_child(_status)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_put_guitar_away())
	Client.progression_changed.connect(func() -> void:
		if visible:
			_fill_list())


## Vor dem Öffnen: Wer spielt?
func take_guitar(player: Player) -> void:
	_player = player


func refresh() -> void:
	play = null
	_board.play = null
	_fill_list()
	_status.text = tr("Wähle ein Lied. Schlag die Saite mit den Tasten 1 bis 4 an, wenn der Ton im Kreis ist.")
	if _player != null:
		for spot: RestSpot in get_tree().get_nodes_in_group(RestSpot.GROUP):
			if spot.global_position.distance_to(_player.global_position) < SEAT_DISTANCE:
				_player.sit_on(spot.seat_for(_player.global_position))
				break


func start(song: SongData) -> void:
	play = SongPlay.new(song, Accessibility.leisure())
	_board.play = play
	_status.text = tr("%s – %s") % [tr(song.display_name), tr(song.description)]


## Eine Saite anschlagen. Ohne laufendes Lied klingt sie einfach (frei spielen).
func strike(string_index: int) -> void:
	var semitones: float = 0.0
	if play != null:
		var note: int = play.strike(string_index)
		if note >= 0:
			semitones = play.song.notes[note].z
	_board.ring(string_index)
	Sounds.play(STRING_SOUNDS[string_index], 0.0, pow(2.0, semitones / 12.0))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var index: int = -1
	if event is InputEventKey:
		index = KEYS.find((event as InputEventKey).physical_keycode)
	elif event is InputEventJoypadButton and play != null:
		index = PAD_BUTTONS.find((event as InputEventJoypadButton).button_index)
	if index >= 0:
		strike(index)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _player != null:
		_player.keep_performing(FigureMoves.PLAY_GUITAR if _player.is_sitting() else FigureMoves.PLAY_GUITAR_GROUND, GameData.leisure.guitar)
	if play == null:
		return
	play.advance(delta * Accessibility.song_speed())
	if play.is_over():
		_finish()


func _finish() -> void:
	var share: int = roundi(play.share() * 100.0)
	var is_done: bool = play.share() >= GameData.leisure.song_done_from
	_status.text = tr("%d %% getroffen. %s") % [share, tr("Das klingt gut!") if is_done else tr("Nochmals, etwas ruhiger?")]
	if is_done:
		Client.song(play.song.id, play.hit_count())
	play = null
	_board.play = null
	_fill_list()


func _fill_list() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var state: PlayerState = Client.get_state()
	for song: SongData in GameData.get_all_songs():
		var best: int = state.progression.get_stat("song:" + song.id) if state != null else 0
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = tr(song.display_name) + ("  (%d %%)" % best if best > 0 else "")
		button.focus_mode = Control.FOCUS_NONE  # sonst löst die Leertaste das Lied neu aus
		button.pressed.connect(start.bind(song))
		_list.add_child(button)


func _put_guitar_away() -> void:
	play = null
	if _player != null:
		_player.stop_performing()
	_player = null
