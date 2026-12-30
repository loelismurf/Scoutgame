# Zeichnet ein Lied mit Griffen: sechs Saiten wie in einer Tabulatur (oben die hohe e-Saite). Kreise = diese Saite zupfen,
# Balken = alle Saiten anschlagen. Auf Saiten, Kreisen und Balken steht die Taste dazu (show_keys).
# Mit der Maus: eine Saite anklicken, oder mit gedrückter Taste über die Saiten streichen.
class_name GuitarBoard
extends Control

## Eine Saite klingt (0 = tiefe E-Saite).
signal string_plucked(index: int)
## Mit der Maus über genug Saiten gestrichen. Die Saiten haben dabei schon einzeln geklungen.
signal strings_brushed

const STRING_COUNT: int = GuitarPlay.STRING_COUNT
const STRING_NAMES: Array[String] = ["E", "A", "D", "G", "H", "e"]
const SECONDS_SHOWN: float = 3.6
const STRIKE_X: float = 0.17
const TOP: float = 34.0
## Links davon stehen Saite und Bund.
const NAMES_WIDTH: float = 58.0
## Mit Tastatur steht ganz links noch die Taste jeder Saite.
const LANE_KEY_WIDTH: float = 28.0
const KEY_SIZE: int = 14
const MOUSE: int = -1
const RING_SECONDS: float = 0.6
const HEIGHT: float = 230.0
const NOTE_RADIUS: float = 13.0
const STRUM_COLOR: Color = Color(0.9, 0.72, 0.28)
const PLUCK_COLOR: Color = Color(0.5, 0.7, 0.36)

var play: GuitarPlay = null
## Diesen Griff hält die linke Hand (null = keiner, leere Saiten).
var held: ChordData = null
## Ab so vielen gestrichenen Saiten gilt es als Anschlag (LeisureConfig.strum_strings).
var strum_strings: int = 4
## Taste je Griff (ChordData.id → Name), steht neben dem Griff über den Saiten.
var chord_keys: Dictionary[String, String] = {}

var _pluck_keys: PackedStringArray = []
var _strum_key: String = ""
var _has_lane_keys: bool = false
var _ringing: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _brushed: Dictionary[int, bool] = {}
# Finger (oder MOUSE) → Saite, auf der er zuletzt war.
var _lanes: Dictionary[int, int] = {}


func _init() -> void:
	custom_minimum_size = Vector2(620, HEIGHT)


## Diese Tasten stehen auf den Kreisen (je Saite eine) und auf dem nächsten Balken. Leer = keine Tasten, z. B. mit Touch.
## on_lanes: auch links bei jeder Saite, wenn jede ihre eigene Taste hat.
func show_keys(pluck_keys: PackedStringArray, strum_key: String, on_lanes: bool) -> void:
	_pluck_keys = pluck_keys
	_strum_key = strum_key
	_has_lane_keys = on_lanes


func ring(index: int) -> void:
	_ringing[index] = RING_SECONDS


func _process(delta: float) -> void:
	for index: int in STRING_COUNT:
		_ringing[index] = maxf(_ringing[index] - delta, 0.0)
	if is_visible_in_tree():
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if InputMode.is_touch:  # Finger statt unechter Mausklicks: So zupft auch der zweite Daumen
		if event is InputEventScreenTouch:
			_press((event as InputEventScreenTouch).index, event.is_pressed(), (event as InputEventScreenTouch).position.y)
		elif event is InputEventScreenDrag:
			_brush((event as InputEventScreenDrag).index, (event as InputEventScreenDrag).position.y)
		accept_event()
		return
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_press(MOUSE, click.pressed, click.position.y)
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT and _lanes.has(MOUSE):
		_brush(MOUSE, motion.position.y)
		accept_event()


func _press(finger: int, is_down: bool, y: float) -> void:
	_brushed.clear()
	_lanes.erase(finger)
	if is_down:
		_brush_to(finger, string_at(y))


func _brush(finger: int, y: float) -> void:
	if _lanes.has(finger):
		_brush_to(finger, string_at(y))


func string_at(y: float) -> int:
	var row: int = clampi(int((y - TOP) / (size.y - TOP) * STRING_COUNT), 0, STRING_COUNT - 1)
	return STRING_COUNT - 1 - row


# Alle Saiten zwischen der letzten und dieser klingen lassen: Bei schnellem Streichen überspringt die Maus welche.
func _brush_to(finger: int, lane: int) -> void:
	var last: int = _lanes.get(finger, -1)
	if lane == last:
		return
	var step: int = 1 if lane > last else -1
	var from: int = lane if last < 0 else last + step
	for index: int in range(from, lane + step, step):
		string_plucked.emit(index)
		_brushed[index] = true
	_lanes[finger] = lane
	if _brushed.size() >= strum_strings:
		_brushed.clear()
		strings_brushed.emit()


func _string_y(index: int) -> float:
	return TOP + (size.y - TOP) * (STRING_COUNT - 1 - index + 0.5) / STRING_COUNT


# Hier beginnen die Saiten; links davon stehen Taste, Saite und Bund.
func _strings_x() -> float:
	return NAMES_WIDTH + (LANE_KEY_WIDTH if _has_lane_keys else 0.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SongBoard.WOOD)
	var strike_x: float = size.x * STRIKE_X
	draw_rect(Rect2(strike_x - 20.0, TOP, 40.0, size.y - TOP), SongBoard.WOOD_DARK)
	var font: Font = get_theme_default_font()
	var left: float = _strings_x() - NAMES_WIDTH
	for index: int in STRING_COUNT:
		var y: float = _string_y(index)
		var is_muted: bool = held != null and held.is_muted(index)
		var wobble: float = 2.5 * _ringing[index] / RING_SECONDS * sin(_ringing[index] * 90.0)
		var color: Color = SongBoard.STRING_COLOR if not is_muted else Color(SongBoard.STRING_COLOR, 0.35)
		draw_line(Vector2(_strings_x(), y + wobble), Vector2(size.x, y + wobble), color, 4.0 - index * 0.5)
		if _has_lane_keys:
			KeyCap.draw_on(self, font, _pluck_keys[index], Vector2(18, y), KEY_SIZE)
		draw_string(font, Vector2(left + 10.0, y + 6), STRING_NAMES[index], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)
		if held != null:
			draw_string(font, Vector2(left + 34.0, y + 6), "x" if is_muted else str(held.frets[index]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, STRUM_COLOR)
	if play != null:
		_draw_song(font, strike_x)


func _draw_song(font: Font, strike_x: float) -> void:
	var last_chord: String = ""
	var next: int = play.next_open()
	for index: int in play.event_count():
		var chord_id: String = play.chord_of(index)
		var is_new_chord: bool = chord_id != last_chord
		last_chord = chord_id
		var ahead: float = play.seconds_of(index) - play.time
		if ahead < -0.6:
			continue
		if ahead > SECONDS_SHOWN:
			break
		var x: float = strike_x + ahead / SECONDS_SHOWN * size.x * (1.0 - STRIKE_X)
		if x < _strings_x() + NOTE_RADIUS:
			continue  # Verpasstes verschwindet, bevor es Tasten und Saitennamen verdeckt.
		if is_new_chord:
			var key_name: String = chord_keys.get(chord_id, "")
			var name_x: float = x - 10.0
			if not key_name.is_empty():
				KeyCap.draw_on(self, font, key_name, Vector2(x, TOP * 0.5), KEY_SIZE)
				name_x = x + 16.0
			draw_string(font, Vector2(name_x, TOP - 10.0), GameData.get_chord(chord_id).chord_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, STRUM_COLOR)
		if play.results[index] != SongPlay.Hit.NONE:
			continue
		var is_missed: bool = play.is_missed(index)
		if play.is_strum(index):
			var bar := Rect2(x - 5.0, _string_y(STRING_COUNT - 1) - 8.0, 10.0, _string_y(0) - _string_y(STRING_COUNT - 1) + 16.0)
			draw_rect(bar, SongBoard.MISSED_COLOR if is_missed else STRUM_COLOR)
			if index == next and not _strum_key.is_empty():  # nur beim nächsten: «Leertaste» braucht viel Platz
				KeyCap.draw_on(self, font, _strum_key, bar.get_center(), KEY_SIZE, play.is_now(index))
		else:
			var lane: int = int(play.song.strokes[index].y)
			var center := Vector2(x, _string_y(lane))
			draw_circle(center, NOTE_RADIUS, SongBoard.MISSED_COLOR if is_missed else PLUCK_COLOR)
			draw_arc(center, NOTE_RADIUS, 0.0, TAU, 24, KeyCap.FACE if index == next else SongBoard.WOOD_DARK, 2.0, true)
			if not _pluck_keys.is_empty() and not is_missed:
				KeyCap.draw_centered(self, font, _pluck_keys[lane], center, 16, KeyCap.INK)
