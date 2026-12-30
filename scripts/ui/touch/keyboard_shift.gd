# Bildschirmtastatur: Sie bedeckt auf dem Handy die untere Hälfte. Schreibt man in einem Feld, das darunter läge, rückt die ganze
# Oberfläche so weit hoch, dass das Feld knapp darüber steht. Geht die Tastatur zu, rückt sie zurück.
#
# Ein einziger Knoten für alle Fenster; InputMode hängt ihn ein. Am PC gibt es keine Bildschirmtastatur, dort tut er nichts.
class_name KeyboardShift
extends Node

const NO_FAKE: float = -1.0

## Nur für Tests: So hoch ist die Tastatur (Punkte der Oberfläche). NO_FAKE = das Gerät fragen.
var fake_height: float = NO_FAKE

# Was gerade verschoben ist: die Ebene (HUD) oder, im Startmenü ohne Ebene, die Leinwand des Fensters.
var _layer: CanvasLayer = null
var _shift: float = 0.0


func _process(_delta: float) -> void:
	var field: Control = _written_field()
	var height: float = _keyboard_height() if field != null else 0.0
	if height <= 0.0:
		_move(null, 0.0)
		return
	var layer: CanvasLayer = field.get_canvas_layer_node()
	# get_global_rect() zählt innerhalb der Ebene; die Verschiebung ist darin nicht enthalten.
	var bottom: float = field.get_global_rect().end.y + InputMode.TOUCH_CONFIG.keyboard_gap
	_move(layer, minf(0.0, get_viewport().get_visible_rect().size.y - height - bottom))


func _written_field() -> Control:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused if (focused is LineEdit or focused is TextEdit) and focused.is_visible_in_tree() else null


func _keyboard_height() -> float:
	if fake_height != NO_FAKE:
		return fake_height
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	return DisplayServer.virtual_keyboard_get_height() / get_viewport().get_screen_transform().get_scale().y


func _move(layer: CanvasLayer, shift: float) -> void:
	if layer == _layer and is_equal_approx(shift, _shift):
		return
	_set_offset(_layer, 0.0)
	_layer = layer
	_shift = shift
	_set_offset(_layer, _shift)


func _set_offset(layer: CanvasLayer, shift: float) -> void:
	if is_instance_valid(layer):
		layer.offset.y = shift
	elif layer == null and get_viewport() != null:
		get_viewport().canvas_transform.origin.y = shift
