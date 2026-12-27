# Spielt Morsezeichen vor: Knopf, blinkende Lampe und Ton. Wie weit es ist, meldet «progressed», damit die Morsekarte
# (MorseCard) den Weg zum Zeichen zeigen kann. Tempo und Ton: data/balancing/morse.tres.
class_name MorsePlayback
extends HBoxContainer

signal started
## path = bisherige Signale des laufenden Zeichens, is_lit = die Lampe leuchtet, is_done = das Zeichen ist fertig.
signal progressed(path: String, is_lit: bool, is_done: bool)

const CONFIG: MorseConfig = preload("res://data/balancing/morse.tres")
const LAMP_ON: Color = Color(1.0, 0.82, 0.15)
const LAMP_OFF: Color = Color(0.35, 0.3, 0.25)

## Was gespielt wird: Buchstaben mit Abstand, z. B. «... --- ...».
var code: String = ""
var is_lit: bool = false

var _button := Button.new()
var _lamp := Control.new()
var _tone := MorseTone.new()
var _timeline: Array[Dictionary] = []
var _index: int = -1
var _left: float = 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_button.pressed.connect(func() -> void: stop() if is_playing() else start())
	add_child(_button)
	_lamp.custom_minimum_size = Vector2(44, 44)
	_lamp.draw.connect(func() -> void:
		if is_lit:
			_lamp.draw_circle(_lamp.size * 0.5, 22, Color(LAMP_ON, 0.35))
		_lamp.draw_circle(_lamp.size * 0.5, 15, LAMP_ON if is_lit else LAMP_OFF))
	add_child(_lamp)
	add_child(_tone)
	visibility_changed.connect(func() -> void:
		if is_playing() and not is_visible_in_tree():
			stop())  # Fenster geschlossen: Ton aus
	set_process(false)
	_update_button()


## Der Ablauf als Liste von { path, lit, done, seconds }. Pausen gehören zum Zeichen davor.
static func timeline(morse: String, config: MorseConfig) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for letter: String in morse.split(" ", false):
		for length: int in range(1, letter.length() + 1):
			var is_last: bool = length == letter.length()
			var units: float = 3.0 if letter[length - 1] == "-" else 1.0
			result.append({"path": letter.left(length), "lit": true, "done": false, "seconds": units * config.unit_seconds})
			result.append({"path": letter.left(length), "lit": false, "done": is_last,
				"seconds": (config.letter_pause_units if is_last else 1.0) * config.unit_seconds})
	return result


func is_playing() -> bool:
	return _index >= 0


func start() -> void:
	_timeline = timeline(code, CONFIG)
	if _timeline.is_empty():
		return
	started.emit()
	_index = 0
	_enter()
	set_process(true)
	_update_button()


func stop() -> void:
	_index = -1
	set_process(false)
	_set_lit(false)
	_tone.stop()
	_update_button()


func _process(delta: float) -> void:
	_left -= delta
	while _left <= 0.0 and is_playing():
		_index += 1
		if _index >= _timeline.size():
			stop()  # der Weg zum letzten Zeichen bleibt auf der Karte stehen
			return
		_enter()


func _enter() -> void:
	var part: Dictionary = _timeline[_index]
	_left += part["seconds"]
	if _index == 0:
		_left = part["seconds"]
	_set_lit(part["lit"])
	progressed.emit(part["path"], part["lit"], part["done"])


func _set_lit(value: bool) -> void:
	is_lit = value
	_tone.set_on(value)
	_lamp.queue_redraw()


func _update_button() -> void:
	_button.text = tr("Anhalten") if is_playing() else tr("Abspielen")
