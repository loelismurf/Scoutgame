# Die Morsekarte im Kursfenster. Beim Abspielen und beim Morsen leuchtet darauf der Weg vom Start bis zum Zeichen auf:
# orange, solange noch Signale kommen, grün mit doppeltem Ring, wenn das Zeichen fertig ist.
class_name MorseCard
extends TextureRect

const PATH_COLOR: Color = Color(1.0, 0.42, 0.0, 0.8)
const LIT_COLOR: Color = Color(1.0, 0.78, 0.0)
const DONE_COLOR: Color = Color(0.05, 0.6, 0.2, 0.85)

## Bisherige Signale des laufenden Zeichens, z. B. «-.-». Leer = kein Weg.
var path: String = ""
## Leuchtet das letzte Signal gerade?
var lit: bool = false
## Ist das Zeichen fertig?
var done: bool = false


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_path(new_path: String, is_lit: bool, is_done: bool) -> void:
	path = new_path if new_path.is_empty() or MorseTree.PLACES.has(new_path) else ""
	lit = is_lit
	done = is_done
	queue_redraw()


func _draw() -> void:
	if path.is_empty():
		return
	var factor: float = minf(size.x / MorseTree.PAGE.x, size.y / MorseTree.PAGE.y)
	draw_set_transform((size - MorseTree.PAGE * factor) * 0.5, 0.0, Vector2.ONE * factor)
	var color: Color = DONE_COLOR if done else PATH_COLOR
	for length: int in range(1, path.length() + 1):
		var code: String = path.left(length)
		var is_last: bool = length == path.length()
		_draw_step(code, LIT_COLOR if is_last and lit else color, 2.6 if is_last and lit else 1.7)
	var center: Vector2 = MorseTree.position_of(path)
	var radius: float = MorseTree.radius_of(path)
	if lit:
		draw_circle(center, radius + 2.6, Color(LIT_COLOR, 0.45))
	elif done:
		draw_arc(center, radius + 1.4, 0, TAU, 48, color, 0.5, true)


# Linie von Rand zu Rand, damit die Buchstaben lesbar bleiben, und ein Ring um das Zeichen.
func _draw_step(code: String, color: Color, width: float) -> void:
	var from: Vector2 = MorseTree.position_of(code.left(-1))
	var to: Vector2 = MorseTree.line_end(code)
	var direction: Vector2 = from.direction_to(to)
	draw_line(from + direction * MorseTree.radius_of(code.left(-1)), to - direction * MorseTree.radius_of(code), color, width, true)
	draw_arc(MorseTree.position_of(code), MorseTree.radius_of(code) + 0.4, 0, TAU, 48, color, 1.0, true)
