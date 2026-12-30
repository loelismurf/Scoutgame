# Zeichnet ein laufendes Lied: vier Saiten, auf denen die Töne von rechts zur Schlagstelle wandern.
class_name SongBoard
extends Control

## Eine Saite wurde angeklickt.
signal string_pressed(index: int)

const STRING_COUNT: int = 4
const SECONDS_SHOWN: float = 3.2
const STRIKE_X: float = 0.16
const WOOD: Color = Color(0.36, 0.22, 0.12)
const WOOD_DARK: Color = Color(0.26, 0.15, 0.08)
const STRING_COLOR: Color = Color(0.86, 0.80, 0.66)
const NOTE_COLORS: Array[Color] = [Color(0.86, 0.46, 0.2), Color(0.9, 0.72, 0.28), Color(0.5, 0.7, 0.36), Color(0.42, 0.62, 0.78)]
const MISSED_COLOR: Color = Color(0.5, 0.42, 0.36, 0.6)
const HEIGHT: float = 170.0
const NOTE_RADIUS: float = 13.0
## So lange schwingt eine Saite sichtbar nach.
const RING_SECONDS: float = 0.5

var play: SongPlay = null

var _ringing: Array[float] = [0.0, 0.0, 0.0, 0.0]


func _init() -> void:
	custom_minimum_size = Vector2(620, HEIGHT)


func ring(index: int) -> void:
	_ringing[index] = RING_SECONDS


func _process(delta: float) -> void:
	for index: int in STRING_COUNT:
		_ringing[index] = maxf(_ringing[index] - delta, 0.0)
	if is_visible_in_tree():
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if InputMode.is_touch:  # Finger statt unechter Mausklicks: So zählt auch der zweite Daumen
		if event is InputEventScreenTouch and event.is_pressed():
			_strike_at((event as InputEventScreenTouch).position.y)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_strike_at((event as InputEventMouseButton).position.y)
		accept_event()


func _strike_at(y: float) -> void:
	string_pressed.emit(clampi(int(y / size.y * STRING_COUNT), 0, STRING_COUNT - 1))


func _string_y(index: int) -> float:
	return size.y * (index + 0.5) / STRING_COUNT


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), WOOD)
	draw_rect(Rect2(size.x * STRIKE_X - 26.0, 0, 52.0, size.y), WOOD_DARK)
	var font: Font = get_theme_default_font()
	for index: int in STRING_COUNT:
		var y: float = _string_y(index)
		var wobble: float = 3.0 * _ringing[index] / RING_SECONDS * sin(_ringing[index] * 90.0)
		draw_line(Vector2(0, y + wobble), Vector2(size.x, y + wobble), STRING_COLOR, 4.5 - index)
		draw_arc(Vector2(size.x * STRIKE_X, y), NOTE_RADIUS + 5.0, 0.0, TAU, 28, NOTE_COLORS[index], 3.0, true)
		draw_string(font, Vector2(14, y + 7), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, STRING_COLOR)
	if play == null:
		return
	for index: int in play.song.notes.size():
		var ahead: float = play.song.seconds_of(index) - play.time
		if ahead > SECONDS_SHOWN or ahead < -0.6 or play.results[index] != SongPlay.Hit.NONE:
			continue
		var lane: int = int(play.song.notes[index].y)
		var x: float = size.x * STRIKE_X + ahead / SECONDS_SHOWN * size.x * (1.0 - STRIKE_X)
		draw_circle(Vector2(x, _string_y(lane)), NOTE_RADIUS, MISSED_COLOR if play.is_missed(index) else NOTE_COLORS[lane])
		draw_arc(Vector2(x, _string_y(lane)), NOTE_RADIUS, 0.0, TAU, 24, WOOD_DARK, 2.0, true)
