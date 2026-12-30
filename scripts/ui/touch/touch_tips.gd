# Erklärungen zum Antippen: Am PC fährt man mit der Maus über ein Ding, und ein Kästchen sagt, was es ist. Mit dem Finger geht
# das nicht. Darum zeigt ein Tipp auf etwas mit einem solchen Text (tooltip_text) dasselbe Kästchen – ausser auf Knöpfen, die
# man drücken kann: Die tun, was darauf steht. Die nächste Berührung schliesst es.
#
# Ein einziger Knoten für alle Fenster; InputMode hängt ihn ein.
class_name TouchTips
extends CanvasLayer

## Über allen Fenstern.
const LAYER: int = 90
const TEXT_WIDTH: float = 340.0
## Abstand zum Finger, damit er den Text nicht verdeckt.
const FINGER_GAP: float = 36.0
const EDGE: float = 8.0

var _box: PanelContainer
var _label: Label
var _start: Vector2


func _ready() -> void:
	layer = LAYER
	_box = PanelContainer.new()
	_box.theme = InputMode.THEME
	_box.theme_type_variation = &"TooltipPanel"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.hide()
	add_child(_box)
	_label = Label.new()
	_label.theme_type_variation = &"TooltipLabel"
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = TEXT_WIDTH
	_box.add_child(_label)


## Der gerade gezeigte Text, sonst leer (für Tests).
func shown_text() -> String:
	return _label.text if _box.visible else ""


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null or touch.index != 0:
		return
	if touch.pressed:
		_box.hide()
		_start = touch.position
	elif touch.position.distance_to(_start) <= InputMode.TOUCH_CONFIG.scroll_deadzone:  # sonst wurde gerollt
		var text: String = _text_at(get_viewport().gui_get_hovered_control())
		if not text.is_empty():
			_show(text, touch.position)


# Wie bei Godots eigenen Kästchen: Hat ein Ding selbst keinen Text, gilt der seines Fensterteils.
func _text_at(control: Control) -> String:
	while control != null:
		if control is BaseButton and not (control as BaseButton).disabled:
			return ""
		if not control.tooltip_text.is_empty():
			return control.tooltip_text
		control = control.get_parent() as Control
	return ""


func _show(text: String, place: Vector2) -> void:
	_label.text = text
	_box.reset_size()
	_box.show()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var spot := Vector2(place.x - _box.size.x * 0.5, place.y - FINGER_GAP - _box.size.y)
	if spot.y < EDGE:
		spot.y = place.y + FINGER_GAP
	_box.position = spot.clamp(Vector2.ONE * EDGE, (screen - _box.size - Vector2.ONE * EDGE).max(Vector2.ONE * EDGE))
