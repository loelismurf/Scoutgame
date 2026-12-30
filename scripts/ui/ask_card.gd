# Karte oben in der Mitte, wenn jemand etwas fragt («Darf ich zu dir kommen?»). Antworten mit Taste oder Maus; ohne Antwort
# verschwindet sie von selbst. Man kann dabei weiterspielen. Was die Antwort bewirkt, weiss nur der Server (AskService).
class_name AskCard
extends PanelContainer

const YES_ACTION: StringName = &"answer_yes"
const NO_ACTION: StringName = &"answer_no"

var _text: Label
var _yes: Button
var _no: Button
var _time: ProgressBar


func _ready() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 19)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_yes = _make_button(row, true)
	_no = _make_button(row, false)
	_time = ProgressBar.new()
	_time.show_percentage = false
	_time.custom_minimum_size = Vector2(320, 6)
	column.add_child(_time)
	Client.ask_changed.connect(_refresh)
	Controls.changed.connect(_refresh)
	InputMode.changed.connect(_refresh)
	_refresh()


func _make_button(row: HBoxContainer, is_yes: bool) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE  # Leertaste und Eingabe gehören der Figur
	button.pressed.connect(Client.answer_ask.bind(is_yes))
	row.add_child(button)
	return button


func _refresh() -> void:
	var ask: Dictionary = Client.get_ask()
	visible = not ask.is_empty()
	if not visible:
		return
	_text.text = ask["text"]
	_yes.text = tr("Ja") if InputMode.is_touch else tr("Ja [%s]") % InputNames.first_key(YES_ACTION)
	_no.text = tr("Nein") if InputMode.is_touch else tr("Nein [%s]") % InputNames.first_key(NO_ACTION)
	for button: Button in [_yes, _no]:
		button.custom_minimum_size = InputMode.TOUCH_CONFIG.menu_entry_size if InputMode.is_touch else Vector2.ZERO
	_time.max_value = AskService.CONFIG.answer_seconds
	_time.value = ask["seconds"]


func _process(delta: float) -> void:
	if visible:
		_time.value -= delta


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(YES_ACTION) or event.is_action_pressed(NO_ACTION)):
		Client.answer_ask(event.is_action_pressed(YES_ACTION))
		get_viewport().set_input_as_handled()
