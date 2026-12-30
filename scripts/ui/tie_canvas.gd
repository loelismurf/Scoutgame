# Malfläche im Krawatteneditor: zeigt das Tuch gross und malt mit gedrückter Maustaste Felder an (links malen, rechts löschen).
class_name TieCanvas
extends TieView

signal painted

const GRID_COLOR: Color = Color(0, 0, 0, 0.16)

## Farbe des Pinsels.
var brush: Color = Color("f2c21a")
## Radiergummi: nimmt gemalte Felder weg, darunter kommt das Muster wieder hervor.
var is_erasing: bool = false
## Links gemaltes Feld auch rechts malen und umgekehrt.
var is_mirrored: bool = true
var _last_place := Vector2.INF


func _init(start_pattern: Dictionary = {}, width: float = 440.0) -> void:
	super(start_pattern, width)
	mouse_default_cursor_shape = Control.CURSOR_CROSS


func _draw() -> void:
	super()
	for column: int in range(1, TiePattern.GRID.x):
		var x: float = float(column) / TiePattern.GRID.x
		draw_line(Vector2(x, 0) * size, Vector2(x, 1.0 - absf(x * 2.0 - 1.0)) * size, GRID_COLOR)
	for row: int in range(1, TiePattern.GRID.y):
		var y: float = float(row) / TiePattern.GRID.y
		draw_line(Vector2(y * 0.5, y) * size, Vector2(1.0 - y * 0.5, y) * size, GRID_COLOR)


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var is_painting: bool = mouse.button_mask & MOUSE_BUTTON_MASK_LEFT
	if not is_painting and not mouse.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_last_place = Vector2.INF
		return
	var place := Vector2(mouse.position.x / size.x * 2.0 - 1.0, mouse.position.y / size.y)
	# Bei schneller Maus liegen zwischen zwei Meldungen mehrere Felder.
	var from: Vector2 = _last_place if _last_place.is_finite() else place
	for step: int in 9:
		paint(from.lerp(place, step / 8.0), is_erasing or not is_painting)
	_last_place = place
	accept_event()


## Malt das Feld an dieser Stelle des Tuchs (x −1 bis 1, y 0 bis 1) oder löscht es.
func paint(place: Vector2, erase: bool = false) -> void:
	var is_changed: bool = false
	for side: float in ([1.0, -1.0] if is_mirrored else [1.0]):
		var spot := Vector2(place.x * side, place.y)
		if not TiePattern.is_on_cloth(spot):
			continue
		var cell: String = str(TiePattern.cell_at(spot))
		var cells: Dictionary = pattern["cells"]
		if erase:
			is_changed = cells.erase(cell) or is_changed
		elif cells.get(cell, "") != brush.to_html(false):
			cells[cell] = brush.to_html(false)
			is_changed = true
	if is_changed:
		queue_redraw()
		painted.emit()
