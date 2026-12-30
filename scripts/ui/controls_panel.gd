# Fenster «Steuerung»: Maus- und Gamepadtempo, Hoch/Runter umkehren und die Tasten. Gespeichert wird im Autoload Controls.
# Es ist zugleich die Übersicht aller Tasten, darum stehen unten auch die festen.
#
# Auf Geräten mit berührbarem Bildschirm kommt oben ein Teil «Touch» dazu (TouchSettings). Solange man mit den Fingern spielt,
# fehlen dafür Maus, Gamepad und Tasten.
#
# Umbelegen: Knopf drücken, dann die neue Taste. Esc bricht ab. Ist die Taste vergeben, tauschen die beiden Aktionen.
class_name ControlsPanel
extends MenuPanel

const KEY_WIDTH: float = 210.0
const LABEL_WIDTH: float = 230.0
## Feste Tasten: Bezeichnung → Aktionen aus der Eingabebelegung. Alle anderen stehen in Controls.ACTIONS.
const FIXED: Array[Array] = [
	["Kamera zoomen", [&"camera_zoom_in", &"camera_zoom_out"]],
	["Gebäude platzieren", [&"build_confirm"]],
	["Bauen abbrechen", [&"build_cancel"]],
	["Menü / Fenster schliessen", [&"release_mouse"]],
]

const MODE_NAMES: Dictionary[TouchSettings.Mode, String] = {
	TouchSettings.Mode.AUTO: "Automatisch", TouchSettings.Mode.ON: "Immer ein", TouchSettings.Mode.OFF: "Aus",
}

# Aktion, die gerade auf ihre neue Taste wartet (leer = keine).
var _waiting: StringName = &""
var _buttons: Dictionary[StringName, Button] = {}
var _notice: Label


func _ready() -> void:
	panel_width = 640.0
	super()
	set_title("Steuerung")
	hidden.connect(_stop_waiting)
	InputMode.changed.connect(func() -> void:
		if visible:
			refresh.call_deferred())


func refresh() -> void:
	clear_content()
	_waiting = &""
	_buttons.clear()
	if InputMode.is_touch or DisplayServer.is_touchscreen_available():
		_add_touch_part()
	if not InputMode.is_touch:
		var speeds := Vector2(Controls.MIN_FACTOR, Controls.MAX_FACTOR)
		add_content(_make_slider("MouseSpeed", tr("Mausempfindlichkeit"), Controls.mouse_factor, speeds, Controls.set_mouse_factor))
		add_content(_make_slider("GamepadSpeed", tr("Drehtempo am Gamepad"), Controls.gamepad_factor, speeds, Controls.set_gamepad_factor))
	var invert := CheckBox.new()
	invert.name = "InvertY"
	invert.text = "Hoch und runter umkehren"
	invert.button_pressed = Controls.invert_y
	invert.toggled.connect(Controls.set_invert_y)
	add_content(invert)
	if not InputMode.is_touch:
		_add_key_part()
	add_content(HSeparator.new())
	var reset := Button.new()
	reset.name = "Reset"
	reset.text = "Alles auf Standard zurücksetzen"
	reset.pressed.connect(func() -> void:
		Controls.reset()
		InputMode.settings.reset()
		refresh())
	add_content(reset)


func _add_touch_part() -> void:
	var settings: TouchSettings = InputMode.settings
	add_content(make_label("Touch", 18))
	if not OS.has_feature("mobile"):  # dort gibt es nichts anderes
		add_content(_make_mode_row(settings))
	add_content(_make_slider("TouchSize", tr("Grösse der Knöpfe"), settings.button_scale, TouchSettings.SIZE_RANGE, settings.set_button_scale))
	add_content(_make_slider("TouchOpacity", tr("Deckkraft der Knöpfe"), settings.opacity, TouchSettings.OPACITY_RANGE, settings.set_opacity))
	add_content(_make_slider("TouchLook", tr("Tempo beim Umsehen"), settings.look_factor, TouchSettings.LOOK_RANGE, settings.set_look_factor))
	var swap := CheckBox.new()
	swap.name = "TouchSwap"
	swap.text = "Seiten tauschen: Knöpfe links, Stick rechts"
	swap.button_pressed = settings.is_swapped
	swap.toggled.connect(settings.set_swapped)
	add_content(swap)


func _make_mode_row(settings: TouchSettings) -> Control:
	var row := HBoxContainer.new()
	row.name = "TouchMode"
	var label: Label = make_label("Touch-Knöpfe", 16)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	row.add_child(label)
	var group := ButtonGroup.new()
	for mode: TouchSettings.Mode in MODE_NAMES:
		var button := Button.new()
		button.text = MODE_NAMES[mode]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = settings.mode == mode
		button.pressed.connect(settings.set_mode.bind(mode))
		row.add_child(button)
	return row


func _add_key_part() -> void:
	add_content(HSeparator.new())
	_notice = make_label("Klick auf eine Taste, dann drück die neue. Gamepad-Knöpfe sind fest.", 15)
	add_content(_notice)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	for action: StringName in Controls.ACTIONS:
		var label: Label = make_label(tr(Controls.ACTIONS[action]), 16)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var button := Button.new()
		button.name = action
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size = Vector2(KEY_WIDTH, 0)
		button.pressed.connect(_start_waiting.bind(action))
		grid.add_child(button)
		_buttons[action] = button
	add_content(grid)
	add_content(make_label("Fest belegt", 18))
	add_content(_make_fixed_grid())
	add_content(make_label("Mit der Maus schaust du dich um.", 14))
	_show_keys()


# Beim Umbelegen gehört die nächste Taste diesem Fenster, darum _input statt _unhandled_input.
func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_stop_waiting()
		return
	if not Controls.is_allowed(event):
		_notice.text = tr("Diese Taste ist fest belegt. Nimm eine andere, oder Esc zum Abbrechen.")
		return
	var action: StringName = _waiting
	var swapped: Array[StringName] = Controls.rebind(action, event)
	_stop_waiting()
	if not swapped.is_empty():
		var names: Array = swapped.map(func(other: StringName) -> String: return "%s: %s" % [tr(Controls.ACTIONS[other]), InputNames.key_of(other)])
		_notice.text = tr("Getauscht, weil die Taste vergeben war – %s") % ", ".join(names)


func _start_waiting(action: StringName) -> void:
	_stop_waiting()
	_waiting = action
	_buttons[action].text = tr("Taste drücken …")
	_buttons[action].release_focus()


func _stop_waiting() -> void:
	_waiting = &""
	_show_keys()


func _show_keys() -> void:
	for action: StringName in _buttons:
		_buttons[action].text = InputNames.describe(action)


func _make_fixed_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "FixedKeys"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	for row: Array in FIXED:
		var label: Label = make_label(row[0], 16)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var keys: Label = make_label(" / ".join((row[1] as Array).map(InputNames.describe)), 16)
		keys.autowrap_mode = TextServer.AUTOWRAP_OFF
		keys.custom_minimum_size = Vector2(KEY_WIDTH, 0)
		keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(keys)
	return grid


func _make_slider(slider_name: String, text: String, value: float, limits: Vector2, apply: Callable) -> Control:
	var row := HBoxContainer.new()
	var label: Label = make_label(text, 16)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.name = slider_name
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.set_value_no_signal(value)
	row.add_child(slider)
	var number: Label = make_label(tr("%d %%") % roundi(value * 100.0), 15)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.custom_minimum_size = Vector2(56, 0)
	row.add_child(number)
	slider.value_changed.connect(func(new_value: float) -> void:
		apply.call(new_value)
		number.text = tr("%d %%") % roundi(new_value * 100.0))
	return row
