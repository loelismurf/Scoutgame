# Autoload «InputMode»: Wird gerade mit den Fingern gespielt oder mit Tastatur, Maus und Gamepad?
#
# Wer den Bildschirm berührt, bekommt die Touch-Knöpfe (TouchControls); eine Taste, ein Mausklick oder das Gamepad blendet sie aus.
# Auf Handy und Tablet beginnt das Spiel mit Touch.
#
# Auf Android wirkt die Zurück-Taste wie Esc (project.godot: quit_on_go_back = false, sonst beendet sie das Spiel).
#
# Im Fenster «Steuerung» lässt sich Touch auch fest ein- oder ausschalten (TouchSettings).
#
# Am PC ausprobieren: Spiel mit «-- --touch» starten. Dann gilt die Maus als Finger, und die Knöpfe bleiben da.
extends Node

## Von Touch zu Tasten gewechselt oder umgekehrt.
signal changed

const TOUCH_ARGUMENT: String = "--touch"
## So weit muss ein Gamepad-Stick ausschlagen, damit er zählt (ein alter Stick steht nie ganz still).
const STICK_THRESHOLD: float = 0.5
const TOUCH_CONFIG: TouchConfig = preload("res://data/balancing/touch.tres")
const THEME: Theme = preload("res://assets/ui/game_theme.tres")
const BUTTON_STATES: Array[StringName] = [&"normal", &"hover", &"pressed", &"disabled"]
## Tasten am Handy selbst. Sie heissen nicht, dass jemand mit einer Tastatur spielt.
const PHONE_KEYS: Array[Key] = [KEY_BACK, KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE]

var is_touch: bool = false

var _is_forced: bool = false
# Rand über und unter der Schrift in den Knöpfen am PC.
var _button_margin: float = THEME.get_stylebox(&"normal", &"Button").content_margin_top

## Eigene Einstellungen: ein oder aus, Grösse, Deckkraft, Tempo, Seiten.
var settings: TouchSettings = TouchSettings.new()
## Rückt die Oberfläche hoch, wenn die Bildschirmtastatur ein Textfeld verdeckt.
var keyboard_shift: KeyboardShift = KeyboardShift.new()
## Zeigt beim Antippen, was am PC beim Darüberfahren erscheint.
var tips: TouchTips = TouchTips.new()


func _ready() -> void:
	settings.load_settings()
	settings.changed.connect(_apply_mode)
	add_child(keyboard_shift)
	add_child(tips)
	if TOUCH_ARGUMENT in OS.get_cmdline_user_args():
		_is_forced = true
		Input.emulate_touch_from_mouse = true
	set_touch(_is_forced or OS.has_feature("mobile"))
	_apply_mode()


# Fest ein- oder ausgeschaltet? Bei AUTO bleibt es, wie es ist, bis zur nächsten Berührung oder Taste.
func _apply_mode() -> void:
	if not _is_forced and settings.mode != TouchSettings.Mode.AUTO:
		set_touch(settings.mode == TouchSettings.Mode.ON)


func set_touch(enabled: bool) -> void:
	if is_touch == enabled:
		return
	is_touch = enabled
	_fit_buttons()
	if is_touch:
		get_tree().node_added.connect(TouchScroll.prepare)
	else:
		get_tree().node_added.disconnect(TouchScroll.prepare)
	changed.emit()


# Knöpfe in allen Fenstern: mit Touch höher, damit der Finger sie trifft.
func _fit_buttons() -> void:
	var margin: float = TOUCH_CONFIG.window_button_margin if is_touch else _button_margin
	for state: StringName in BUTTON_STATES:
		var style: StyleBox = THEME.get_stylebox(state, &"Button")
		style.content_margin_top = margin
		style.content_margin_bottom = margin


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		TouchButton.tap(&"release_mouse")


# _input kommt vor den Knöpfen und vor der Welt: Schon die erste Berührung landet richtig.
func _input(event: InputEvent) -> void:
	if _is_forced or settings.mode != TouchSettings.Mode.AUTO:
		return
	if _is_finger(event):
		set_touch(true)
	elif _is_key_or_pad(event):
		set_touch(false)


# Godot macht aus einem Finger zuerst einen unechten Mausklick und danach die Berührung. Beides gilt als Finger.
func _is_finger(event: InputEvent) -> bool:
	return event is InputEventScreenTouch \
		or event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION


func _is_key_or_pad(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) > STICK_THRESHOLD
	if event is InputEventKey:
		return event.is_pressed() and not (event as InputEventKey).keycode in PHONE_KEYS and not _is_typing()
	return (event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed()


# Auch die Bildschirmtastatur schickt Tasten. Beim Schreiben bleibt darum alles, wie es ist.
func _is_typing() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit
