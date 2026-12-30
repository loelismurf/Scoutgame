# Unsichtbare Fläche hinter allen Touch-Knöpfen: Wischen dreht die Kamera, zwei Finger zoomen.
#
# Sie fängt auch die unechten Mausklicks ab, die Godot aus jedem Finger macht. Sonst würde jedes Umsehen als Linksklick
# in der Welt ankommen und zum Beispiel das Gebäude aus der Bauvorschau aufstellen.
class_name LookArea
extends Control

## Ein Finger wischt: so viele Grad soll sich die Kamera drehen.
signal turned(degrees: Vector2)
## Zwei Finger: so viele Bildpunkte näher zusammen (positiv) oder weiter auseinander (negativ).
signal pinched(pixels: float)

var config: TouchConfig

# Finger auf der Fläche: Nummer → Ort.
var _fingers: Dictionary[int, Vector2] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visibility_changed.connect(func() -> void: _fingers.clear())


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_fingers[touch.index] = touch.position
		else:
			_fingers.erase(touch.index)
	elif event is InputEventScreenDrag and _fingers.has((event as InputEventScreenDrag).index):
		_drag(event as InputEventScreenDrag)


func _drag(drag: InputEventScreenDrag) -> void:
	var before: float = _spread()
	_fingers[drag.index] = drag.position
	if _fingers.size() == 1:
		turned.emit(drag.relative * config.look_degrees_per_px * InputMode.settings.look_factor)
	else:
		pinched.emit(before - _spread())


# Abstand der ersten beiden Finger.
func _spread() -> float:
	var places: Array[Vector2] = _fingers.values()
	return places[0].distance_to(places[1]) if places.size() > 1 else 0.0
