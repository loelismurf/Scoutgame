# Runder Knopf für den Finger. Er drückt eine Aktion der Eingabebelegung, genau wie eine Taste: Figur, Pferd und Fenster
# merken keinen Unterschied. Verschwindet der Knopf, während man ihn hält, lässt er die Aktion von selbst los.
class_name TouchButton
extends Button

## Diese Aktion drückt der Knopf. Leer = keine; dann zählt nur das Signal «pressed».
var action: StringName

const FONT_SIZE: int = 19
const SMALLEST_FONT: int = 12
## So viel der Breite darf die Schrift füllen; der Knopf ist rund.
const TEXT_SHARE: float = 0.84

var _is_down: bool = false


static func create(for_action: StringName, label: String, diameter: float, config: TouchConfig) -> TouchButton:
	var button := TouchButton.new()
	if not for_action.is_empty():
		button.name = String(for_action).to_pascal_case()
	button.action = for_action
	button.clip_text = true  # sonst wächst der Knopf mit dem Text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD
	button.size = Vector2.ONE * diameter
	button.focus_mode = Control.FOCUS_NONE  # sonst drückt «Springen» am Gamepad den zuletzt berührten Knopf
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = config.pressed_color if state.ends_with("pressed") else config.button_color
		style.border_color = config.edge_color
		style.set_border_width_all(2)
		style.set_corner_radius_all(roundi(diameter / 2.0))
		style.corner_detail = 16
		button.add_theme_stylebox_override(state, style)
	for color: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(color, Color(1.0, 0.97, 0.9))
	button.set_label(label)
	return button


## Setzt die Beschriftung und verkleinert die Schrift, bis das längste Wort in den Knopf passt.
func set_label(label: String) -> void:
	if text == label and not label.is_empty():
		return
	text = label
	var font: Font = get_theme_font("font")
	var font_size: int = FONT_SIZE
	for word: String in label.split(" "):
		while font_size > SMALLEST_FONT and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > size.x * TEXT_SHARE:
			font_size -= 1
	add_theme_font_size_override("font_size", font_size)


## Schickt eine Aktion ins Spiel, als hätte jemand die Taste gedrückt oder losgelassen.
## Input.action_press allein genügt nicht: Es erreicht _unhandled_input nicht, und dort warten Fenster und Figur.
static func send(for_action: StringName, is_pressed_now: bool) -> void:
	var event := InputEventAction.new()
	event.action = for_action
	event.pressed = is_pressed_now
	Input.parse_input_event(event)


## Aktion kurz drücken und gleich wieder loslassen.
static func tap(for_action: StringName) -> void:
	send(for_action, true)
	send(for_action, false)


func _ready() -> void:
	button_down.connect(_set_down.bind(true))
	button_up.connect(_set_down.bind(false))


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_set_down(false)


func _set_down(is_down_now: bool) -> void:
	if _is_down == is_down_now:
		return
	_is_down = is_down_now
	if not action.is_empty():
		send(action, is_down_now)
