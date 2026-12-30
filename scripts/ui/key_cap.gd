# Eine gezeichnete Taste, z. B. «Q» oder «Leertaste». Als Knoten in einer Zeile (GuitarGuide) oder mit draw_on() direkt in ein
# anderes Bild gemalt (GuitarBoard, ChordButton). So sehen Tasten überall gleich aus.
class_name KeyCap
extends Control

const FACE: Color = Color(0.98, 0.95, 0.86)
const EDGE: Color = Color(0.5, 0.42, 0.32)
const INK: Color = Color(0.2, 0.14, 0.08)
## Jetzt drücken!
const LIT: Color = Color(0.62, 0.86, 0.42)
const FONT_SIZE: int = 16

var text: String = "":
	set(value):
		if value != text:
			text = value
			update_minimum_size()
			queue_redraw()
## Leuchtet, solange man jetzt drücken soll.
var is_lit: bool = false:
	set(value):
		if value != is_lit:
			is_lit = value
			queue_redraw()

static var _face: StyleBoxFlat = _make_style(FACE)
static var _lit_face: StyleBoxFlat = _make_style(LIT)


func _init(key_name: String = "") -> void:
	text = key_name
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _get_minimum_size() -> Vector2:
	return size_of(get_theme_default_font(), text, FONT_SIZE)


func _draw() -> void:
	draw_on(self, get_theme_default_font(), text, size * 0.5, FONT_SIZE, is_lit)


## So gross wird die Taste mit dieser Schrift, mindestens quadratisch.
static func size_of(font: Font, key_name: String, font_size: int) -> Vector2:
	var height: float = font_size + 8.0
	return Vector2(maxf(font.get_string_size(key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 12.0, height), height)


## Malt die Taste auf ein anderes Bild (nur aus dessen _draw() aufrufen).
static func draw_on(canvas: CanvasItem, font: Font, key_name: String, center: Vector2, font_size: int = FONT_SIZE, lit: bool = false) -> void:
	var cap: Vector2 = size_of(font, key_name, font_size)
	canvas.draw_style_box(_lit_face if lit else _face, Rect2(center - cap * 0.5, cap))
	draw_centered(canvas, font, key_name, center, font_size, INK)


## Schreibt Text genau um diesen Punkt.
static func draw_centered(canvas: CanvasItem, font: Font, shown: String, center: Vector2, font_size: int, color: Color) -> void:
	var width: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	canvas.draw_string(font, center + Vector2(-width * 0.5, font_size * 0.36), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func _make_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.border_width_bottom = 3  # wie eine Taste, die etwas vorsteht
	style.set_corner_radius_all(4)
	return style
