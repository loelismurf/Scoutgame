# Morsetaste: Gedrückt halten sendet. Kurz = Punkt, lang = Strich, eine Pause trennt die Buchstaben.
# Bedienung mit Maus, Leertaste/Enter (Knopf im Fokus) oder Gamepad.
class_name MorseKey
extends Button

## Neuer Stand der gesendeten Zeichen, z. B. «... --».
signal sent(code: String)
## Während man drückt: zuerst «.», ab DASH_SECONDS «-».
signal holding(sign_text: String)

## Ab dieser Dauer (Sekunden) ist es ein Strich.
const DASH_SECONDS: float = 0.24
## Nach dieser Pause beginnt ein neuer Buchstabe.
const LETTER_PAUSE: float = 0.8

var code: String = ""

var _tone := MorseTone.new()
var _held: float = -1.0
var _silence: float = 0.0


func _ready() -> void:
	text = tr("Morsetaste (halten)")
	custom_minimum_size = Vector2(260, 64)
	add_child(_tone)
	button_down.connect(func() -> void:
		_held = 0.0
		_tone.set_on(true)
		holding.emit("."))
	button_up.connect(func() -> void: _tone.set_on(false))
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_tone.set_on(false))
	button_up.connect(func() -> void: add_sign("-" if _held >= DASH_SECONDS else "."))


func _process(delta: float) -> void:
	modulate = Color(1.5, 1.4, 0.8) if _held >= 0.0 else Color.WHITE  # die Lampe leuchtet
	if _held >= 0.0:
		var was_dot: bool = _held < DASH_SECONDS
		_held += delta
		if was_dot and _held >= DASH_SECONDS:
			holding.emit("-")
	else:
		_silence += delta


## Ein Zeichen anhängen (auch für Tests).
func add_sign(sign_text: String) -> void:
	if not code.is_empty() and _silence >= LETTER_PAUSE:
		code += " "
	code += sign_text
	_held = -1.0
	_silence = 0.0
	sent.emit(code)


func clear() -> void:
	code = ""
	_held = -1.0
	sent.emit(code)
