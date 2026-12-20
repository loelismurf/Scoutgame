# Das Brett des Knoten-Minispiels: zeichnet Pfahl/Ring/Stangen, die Punkte und das Seil.
# Ein Klick auf einen Punkt führt das Seilende dorthin – ist es der richtige nächste Punkt, wächst das Seil,
# sonst wackelt das Brett kurz. Der Server prüft am Ende die ganze Reihenfolge (KnotPanel → Client.tie_knot).
class_name KnotBoard
extends Control

## Ein Schritt geschafft (richtiger Punkt).
signal step_done(done: int)
## Falscher Punkt angeklickt.
signal mistake
## Alle Schritte geschafft – die Reihenfolge für den Server.
signal finished(sequence: PackedInt32Array)

const ROPE_COLOR: Color = Color(0.86, 0.74, 0.52)
const ROPE_SHADOW: Color = Color(0.45, 0.33, 0.18)
const WOOD_COLOR: Color = Color(0.48, 0.33, 0.2)
const POINT_RADIUS: float = 16.0

var knot: KnotData
var sequence: PackedInt32Array = PackedInt32Array()
## Tipp: der nächste richtige Punkt blinkt.
var show_hint: bool = false

var _shake: float = 0.0
var _hint_time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(520, 340)
	mouse_filter = Control.MOUSE_FILTER_STOP


func start(new_knot: KnotData) -> void:
	knot = new_knot
	sequence = PackedInt32Array()
	show_hint = false
	queue_redraw()


func is_finished() -> bool:
	return knot != null and sequence.size() == knot.order.size()


## Einen Punkt wählen (auch für Tests). Gibt zurück, ob er richtig war.
func choose_point(point_index: int) -> bool:
	if knot == null or is_finished():
		return false
	if not knot.is_next(sequence.size(), point_index):
		_shake = 0.35
		mistake.emit()
		queue_redraw()
		return false
	sequence.append(point_index)
	show_hint = false
	step_done.emit(sequence.size())
	if is_finished():
		finished.emit(sequence)
	queue_redraw()
	return true


func _process(delta: float) -> void:
	if _shake > 0.0 or show_hint:
		_shake = maxf(_shake - delta, 0.0)
		_hint_time += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if knot == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for index: int in knot.points.size():
			if _to_screen(knot.points[index]).distance_to(event.position) <= POINT_RADIUS * 1.6:
				choose_point(index)
				accept_event()
				return


func _to_screen(point: Vector2) -> Vector2:
	var offset := Vector2(sin(_shake * 60.0) * 8.0 * _shake, 0)
	return Vector2(point.x * size.x, point.y * size.y) + offset


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.87, 0.74))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.4, 0.25), false, 3.0)
	if knot == null:
		return
	_draw_prop()
	_draw_rope()
	_draw_points()


func _draw_prop() -> void:
	match knot.prop:
		KnotData.Prop.POLE:
			draw_rect(Rect2(size.x * 0.5 - 18, 10, 36, size.y - 20), WOOD_COLOR)
		KnotData.Prop.RING:
			draw_arc(Vector2(size.x * 0.5, size.y * 0.5), 40, 0, TAU, 48, Color(0.5, 0.5, 0.55), 10)
		KnotData.Prop.TWO_POLES:
			draw_rect(Rect2(size.x * 0.5 - 16, 10, 32, size.y - 20), WOOD_COLOR)
			draw_rect(Rect2(10, size.y * 0.5 - 16, size.x - 20, 32), WOOD_COLOR.lightened(0.1))
		KnotData.Prop.TWO_ROPES:
			# Das zweite Seil kommt von rechts.
			var other: PackedVector2Array = [Vector2(size.x, size.y * 0.45), Vector2(size.x * 0.55, size.y * 0.5)]
			draw_polyline(other, ROPE_SHADOW, 14.0, true)
			draw_polyline(other, ROPE_COLOR.darkened(0.15), 10.0, true)


func _draw_rope() -> void:
	var curve := Curve2D.new()
	var previous: Vector2 = _to_screen(knot.rope_start)
	curve.add_point(previous)
	for index: int in sequence:
		var target: Vector2 = _to_screen(knot.points[index])
		var bend: Vector2 = (target - previous).orthogonal().normalized() * 18.0
		curve.add_point(target, -(target - previous) * 0.3 + bend, (target - previous) * 0.3 + bend)
		previous = target
	var line: PackedVector2Array = curve.tessellate(4, 3.0)
	if line.size() < 2:
		line = PackedVector2Array([previous, previous + Vector2(1, 0)])
	draw_polyline(line, ROPE_SHADOW, 15.0, true)
	draw_polyline(line, ROPE_COLOR, 10.0, true)
	# Seilende
	draw_circle(previous, 8.0, ROPE_COLOR.darkened(0.2))


func _draw_points() -> void:
	var font: Font = get_theme_default_font()
	for index: int in knot.points.size():
		var center: Vector2 = _to_screen(knot.points[index])
		var used: bool = index in sequence
		var color := Color(0.35, 0.55, 0.3) if used else Color(0.3, 0.22, 0.14)
		if show_hint and knot.is_next(sequence.size(), index):
			color = Color(0.95, 0.6, 0.1).lerp(Color(1, 0.9, 0.4), 0.5 + 0.5 * sin(_hint_time * 8.0))
		draw_arc(center, POINT_RADIUS, 0, TAU, 32, color, 4.0, true)
		if index < knot.point_labels.size():
			var text: String = knot.point_labels[index]
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(font, center + Vector2(-width * 0.5, POINT_RADIUS + 18), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.25, 0.17, 0.1))
