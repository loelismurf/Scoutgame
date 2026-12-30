# Autoload «InputMode»: Wird gerade mit den Fingern gespielt oder mit Tastatur, Maus und Gamepad?
#
# Wer den Bildschirm berührt, bekommt die Touch-Knöpfe (TouchControls); eine Taste, ein Mausklick oder das Gamepad blendet sie aus.
# Auf Handy und Tablet beginnt das Spiel mit Touch.
#
# Am PC ausprobieren: Spiel mit «-- --touch» starten. Dann gilt die Maus als Finger, und die Knöpfe bleiben da.
extends Node

## Von Touch zu Tasten gewechselt oder umgekehrt.
signal changed

const TOUCH_ARGUMENT: String = "--touch"
## So weit muss ein Gamepad-Stick ausschlagen, damit er zählt (ein alter Stick steht nie ganz still).
const STICK_THRESHOLD: float = 0.5

var is_touch: bool = false

var _is_forced: bool = false


func _ready() -> void:
	if TOUCH_ARGUMENT in OS.get_cmdline_user_args():
		_is_forced = true
		Input.emulate_touch_from_mouse = true
	set_touch(_is_forced or OS.has_feature("mobile"))


func set_touch(enabled: bool) -> void:
	if is_touch == enabled:
		return
	is_touch = enabled
	changed.emit()


# _input kommt vor den Knöpfen und vor der Welt: Schon die erste Berührung landet richtig.
func _input(event: InputEvent) -> void:
	if _is_forced:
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
		return event.is_pressed() and not _is_typing()
	return (event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed()


# Auch die Bildschirmtastatur schickt Tasten. Beim Schreiben bleibt darum alles, wie es ist.
func _is_typing() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit
