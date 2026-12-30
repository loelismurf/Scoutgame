# Morsezeichen zum Übersetzen: Jeder Punkt und jeder Strich lässt sich anklicken. Die Morsekarte zeigt dann den Weg bis
# dorthin (MorseCard). In der Prüfung stehen die Zeichen nur da.
class_name MorseSigns
extends HFlowContainer

## path = Signale des Buchstabens bis zum angeklickten, is_done = es war das letzte des Buchstabens.
signal picked(path: String, is_done: bool)

const PICKED_COLOR: Color = Color(1.0, 0.72, 0.3)

## Buchstaben mit Abstand, z. B. «.- ... -».
var code: String = ""
var clickable: bool = true

var _buttons: Dictionary[int, Button] = {}


func _ready() -> void:
	add_theme_constant_override("h_separation", 4)
	for index: int in code.length():
		if code[index] == " ":
			var gap := Label.new()
			gap.text = " / "
			gap.add_theme_font_size_override("font_size", 24)
			add_child(gap)
			continue
		var button := Button.new()
		button.text = "•" if code[index] == "." else "—"
		button.custom_minimum_size = InputMode.TOUCH_CONFIG.morse_sign_size if InputMode.is_touch else Vector2(36, 40)
		button.add_theme_font_size_override("font_size", 22)
		if clickable:
			button.pressed.connect(pick.bind(index))
		else:
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(button)
		_buttons[index] = button


## Das Zeichen an dieser Stelle von «code» anklicken (auch für Tests).
func pick(index: int) -> void:
	var path: String = MorseTree.path_at(code, index)
	for other: int in _buttons:
		_buttons[other].modulate = PICKED_COLOR if other <= index and other > index - path.length() else Color.WHITE
	picked.emit(path, MorseTree.is_letter_end(code, index))
