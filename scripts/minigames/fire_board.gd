# Das Bild des Feuer-Minispiels: Feuerstelle von der Seite. Zeichnet, welche Handgriffe schon erledigt sind,
# danach Glut, Anzeige und Flammen. Spielt selbst nichts – das macht FirePanel.
class_name FireBoard
extends Control

const SKY: Color = Color(0.93, 0.87, 0.74)
const GROUND: Color = Color(0.55, 0.43, 0.28)
const FRAME: Color = Color(0.55, 0.4, 0.25)
const LEAF: Color = Color(0.72, 0.45, 0.16)
const STONE: Color = Color(0.55, 0.55, 0.53)
const WATER: Color = Color(0.3, 0.55, 0.75)
const TINDER: Color = Color(0.85, 0.72, 0.42)
const WOOD: Color = Color(0.42, 0.28, 0.16)
const GOOD: Color = Color(0.35, 0.6, 0.3)

## IDs der erledigten Handgriffe (FireStep.id).
var done_ids: Array[String] = []
## null, solange noch vorbereitet wird.
var embers: FireEmbers
var good_glow: Vector2 = Vector2.ZERO

var _time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(620, 250)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var ground: float = size.y * 0.72
	var middle := Vector2(size.x * 0.5, ground)
	draw_rect(Rect2(Vector2.ZERO, size), SKY)
	draw_rect(Rect2(0, ground, size.x, size.y - ground), GROUND)
	if "laub" not in done_ids:
		_draw_leaves(ground)
	if "wasser" in done_ids:
		_draw_bucket(Vector2(size.x * 0.8, ground + 14.0))
	if "zunder" in done_ids:
		for index: int in 9:
			var x: float = -32.0 + index * 8.0
			draw_line(middle + Vector2(x, 2), middle + Vector2(x + 14.0 - index * 3.0, -13), TINDER, 4.0, true)
	if "aestchen" in done_ids:
		for x: float in [-46.0, -28.0, -10.0, 10.0, 28.0, 46.0]:
			draw_line(middle + Vector2(x, 2), middle + Vector2(-x * 0.12, -62), WOOD.lightened(0.2), 5.0, true)
	if "dickes_holz" in done_ids:
		for x: float in [-72.0, 72.0]:
			draw_line(middle + Vector2(x, 2), middle + Vector2(-x * 0.1, -92), WOOD, 15.0, true)
	if embers != null:
		_draw_fire(middle)
	if "steine" in done_ids:
		for index: int in 9:
			var place := middle + Vector2(-112.0 + index * 28.0, 12.0 + 7.0 * sin(PI * index / 8.0))
			draw_circle(place, 15.0, STONE.darkened(0.12 * (index % 3)), true, -1.0, true)
	if embers != null and not embers.is_burning():
		_draw_gauge()
	draw_rect(Rect2(Vector2.ZERO, size), FRAME, false, 3.0)


func _draw_leaves(ground: float) -> void:
	for index: int in 34:
		var x: float = fposmod(index * 71.0, size.x - 60.0) + 30.0
		var y: float = ground + 4.0 + fposmod(index * 23.0, 34.0)
		draw_set_transform(Vector2(x, y), index * 1.7, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 9.0, LEAF.darkened(0.1 * (index % 4)), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_bucket(foot: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-20, 0), foot + Vector2(20, 0), foot + Vector2(27, -44),
		foot + Vector2(-27, -44)]), STONE.lightened(0.15))
	draw_line(foot + Vector2(-25, -43), foot + Vector2(25, -43), WATER, 7.0, true)
	draw_arc(foot + Vector2(0, -44), 27.0, PI, TAU, 20, STONE.darkened(0.35), 3.0, true)


# Glut unten, mit dem Fortschritt wachsende Flammen.
func _draw_fire(middle: Vector2) -> void:
	draw_set_transform(middle + Vector2(0, -4), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 40.0, Color(0.35, 0.08, 0.03).lerp(Color(1.0, 0.65, 0.15), embers.glow), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	if embers.progress <= 0.0:
		return
	for layer: int in 3:
		var color: Color = [Color(0.9, 0.3, 0.08, 0.85), Color(1.0, 0.6, 0.1, 0.9), Color(1.0, 0.92, 0.5)][layer]
		var height: float = (30.0 + 110.0 * embers.progress) * (1.0 - layer * 0.28)
		var width: float = (18.0 + 30.0 * embers.progress) * (1.0 - layer * 0.25)
		var sway: float = sin(_time * 7.0 + layer * 1.3) * 7.0 * embers.progress
		draw_colored_polygon(PackedVector2Array([middle + Vector2(-width, -4), middle + Vector2(-width * 0.75, -height * 0.4),
			middle + Vector2(sway, -height), middle + Vector2(width * 0.75, -height * 0.4), middle + Vector2(width, -4)]), color)


# Links die Glut (Strich) mit dem guten Bereich (grün).
func _draw_gauge() -> void:
	var bar := Rect2(26, 20, 26, size.y - 40)
	draw_rect(bar, Color(0.25, 0.18, 0.12))
	draw_rect(Rect2(bar.position.x, bar.end.y - bar.size.y * good_glow.y, bar.size.x,
		bar.size.y * (good_glow.y - good_glow.x)), GOOD)
	var y: float = bar.end.y - bar.size.y * embers.glow
	draw_line(Vector2(bar.position.x - 7, y), Vector2(bar.end.x + 7, y), Color(1.0, 0.95, 0.8), 5.0)
	draw_line(Vector2(bar.position.x - 7, y), Vector2(bar.end.x + 7, y), Color(0.85, 0.25, 0.1), 3.0)
