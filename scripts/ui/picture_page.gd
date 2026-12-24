# Zeichnet eine Bilderbuchseite aus einer Liste einfacher Dinge (data/heim/books.json, «things»), z. B.
# ["fuchs", 0.5, 0.8, 1.2] = Fuchs, Ort als Anteil der Seite (Füsse), Grösse. So braucht ein neues Buch keine Bilddatei.
class_name PicturePage
extends Control

const SKIES: Dictionary[String, Array] = {
	"tag": [Color("9fd3ea"), Color("e6f3ea")], "abend": [Color("e89a6a"), Color("f7d9a3")], "nacht": [Color("1f2a4d"), Color("4a5a8a")]}
const COLORS: Dictionary[String, Color] = {
	"moos": Color("7d9e57"), "moos_dunkel": Color("41593f"), "wiese": Color("9fbe62"), "erde": Color("8a6646"), "rot": Color("c5493d"), "gelb": Color("e8b93e"),
	"blau": Color("3f78b0"), "gruen": Color("4f8a4a"), "violett": Color("8a5fa8"), "orange": Color("e28336")}
const INK: Color = Color("3a2c22")
const SKIN: Color = Color("e9bd96")

var page: Dictionary = {}:
	set(value):
		page = value
		queue_redraw()


func _draw() -> void:
	if page.is_empty():
		return
	var sky: Array = SKIES[page.sky]
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [sky[0], sky[0], sky[1], sky[1]])
	for thing: Array in page.things:
		_draw_thing(thing)
	draw_rect(Rect2(Vector2.ZERO, size), Color("fff7e6"), false, 6.0)


func _draw_thing(thing: Array) -> void:
	var name: String = thing[0]
	match name:  # Dinge über die ganze Breite
		"huegel": return _hill(thing[1], COLORS[thing[2]])
		"see": return draw_rect(Rect2(0, thing[1] * size.y, size.x, size.y), Color("5fa3bd"))
		"ast": return draw_line(Vector2(0, thing[1] * size.y + 6), Vector2(size.x * 0.9, thing[1] * size.y + 2), Color("6b4a33"), 12.0)
		"seil": return draw_line(Vector2(size.x * 0.18, thing[1] * size.y), Vector2(size.x * 0.84, thing[1] * size.y), Color("cdb083"), 4.0)
		"weg": return draw_polyline([Vector2(size.x * thing[1], size.y), Vector2(size.x * 0.55, size.y * 0.9), Vector2(size.x * 0.5, size.y * 0.82)], Color("cfb68a"), 12.0)
		"sterne":
			for index: int in 28:
				draw_circle(Vector2(fposmod(index * 0.618, 1.0) * size.x, fposmod(index * 0.377, 0.6) * size.y), 1.4 + index % 3 * 0.5, Color("fff3c4"))
			return
	var color: Color = COLORS[thing[4]] if thing.size() > 4 else Color.WHITE
	draw_set_transform(Vector2(thing[1], thing[2]) * size, 0.0, Vector2.ONE * float(thing[3]) * size.y / 300.0)
	call("_draw_" + name, color)
	draw_set_transform(Vector2.ZERO)


func _hill(top: float, color: Color) -> void:
	var points: PackedVector2Array = [Vector2(0, size.y)]
	for step: int in 25:
		points.append(Vector2(size.x * step / 24.0, size.y * (top + 0.035 * sin(step * 0.42 + top * 9.0))))
	points.append(size)
	draw_colored_polygon(points, color)


func _ellipse(middle: Vector2, radius: Vector2, color: Color) -> void:
	var points: PackedVector2Array = []
	for step: int in 24:
		points.append(middle + Vector2.from_angle(step * TAU / 24.0) * radius)
	draw_colored_polygon(points, color)


func _shape(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)


func _draw_sonne(_color: Color) -> void:
	for step: int in 12:
		var out: Vector2 = Vector2.from_angle(step * TAU / 12.0)
		draw_line(out * 30, out * 42, Color("f4c542"), 4.0)
	draw_circle(Vector2.ZERO, 25, Color("f7cf55"))


func _draw_mond(_color: Color) -> void:
	draw_circle(Vector2.ZERO, 22, Color("f8edc4"))
	draw_circle(Vector2(-7, -5), 4, Color("e6d6a0"))
	draw_circle(Vector2(6, 7), 3, Color("e6d6a0"))


func _draw_wolke(_color: Color) -> void:
	for part: Vector3 in [Vector3(-22, 4, 15), Vector3(0, -4, 20), Vector3(22, 4, 14)]:
		draw_circle(Vector2(part.x, part.y), part.z, Color(1, 1, 1, 0.85))


func _draw_berg(_color: Color) -> void:
	_shape([Vector2(-90, 0), Vector2(0, -120), Vector2(90, 0)], Color("7c8797"))
	_shape([Vector2(-27, -84), Vector2(0, -120), Vector2(27, -84), Vector2(12, -90), Vector2(0, -78), Vector2(-12, -92)], Color("f6f8fa"))


func _draw_tanne(_color: Color) -> void:
	draw_rect(Rect2(-4, -14, 8, 16), Color("6b4a33"))
	for step: int in 3:
		_shape([Vector2(-26 + step * 6, -12 - step * 18), Vector2(0, -46 - step * 18), Vector2(26 - step * 6, -12 - step * 18)], Color("3f6b45").lightened(step * 0.07))


func _draw_laub(_color: Color) -> void:
	draw_rect(Rect2(-6, -40, 12, 42), Color("6b4a33"))
	for part: Vector3 in [Vector3(-20, -50, 22), Vector3(20, -50, 22), Vector3(0, -70, 27)]:
		draw_circle(Vector2(part.x, part.y), part.z, Color("c98a3a"))


func _draw_haus(_color: Color) -> void:
	draw_rect(Rect2(-32, -40, 64, 42), Color("f0dfbf"))
	_shape([Vector2(-40, -38), Vector2(0, -72), Vector2(40, -38)], Color("a9503c"))
	draw_rect(Rect2(-7, -24, 14, 26), Color("6b4a33"))
	draw_rect(Rect2(14, -28, 12, 12), Color("8cc0d6"))


func _draw_zelt(_color: Color) -> void:
	_shape([Vector2(-38, 0), Vector2(0, -50), Vector2(38, 0)], Color("d9b36a"))
	_shape([Vector2(-10, 0), Vector2(0, -50), Vector2(10, 0)], Color("5b4330"))
	draw_line(Vector2(0, -50), Vector2(0, -58), INK, 2.0)


func _draw_feuer(_color: Color) -> void:
	draw_line(Vector2(-16, 0), Vector2(16, -6), Color("6b4a33"), 6.0)
	draw_line(Vector2(16, 0), Vector2(-16, -6), Color("6b4a33"), 6.0)
	_shape([Vector2(-13, -5), Vector2(-9, -24), Vector2(-3, -16), Vector2(2, -38), Vector2(9, -18), Vector2(13, -5)], Color("e8762e"))
	_shape([Vector2(-6, -5), Vector2(1, -21), Vector2(7, -5)], Color("f7d055"))


func _draw_boot(_color: Color) -> void:
	for step: int in 5:
		draw_line(Vector2(-44, -step * 5), Vector2(44, -step * 5), Color("8a6646").lightened(0.1 * (step % 2)), 5.0)
	draw_line(Vector2(0, -20), Vector2(0, -72), Color("6b4a33"), 4.0)
	_shape([Vector2(3, -70), Vector2(36, -34), Vector2(3, -34)], Color("fff7e6"))


func _draw_fuchs(_color: Color) -> void:
	var fur := Color("d9742f")
	_ellipse(Vector2(28, -14), Vector2(18, 7), fur)
	_ellipse(Vector2(42, -16), Vector2(6, 5), Color("fff3e2"))
	_ellipse(Vector2(2, -15), Vector2(19, 14), fur)
	_shape([Vector2(-26, -40), Vector2(-24, -56), Vector2(-14, -44)], fur)
	_shape([Vector2(-4, -40), Vector2(-3, -56), Vector2(-14, -44)], fur)
	_shape([Vector2(-28, -40), Vector2(-2, -40), Vector2(-15, -18)], fur)
	_shape([Vector2(-24, -32), Vector2(-6, -32), Vector2(-15, -18)], Color("fff3e2"))
	draw_circle(Vector2(-20, -35), 2, INK)
	draw_circle(Vector2(-10, -35), 2, INK)
	draw_circle(Vector2(-15, -20), 2.6, INK)


func _draw_eule(_color: Color) -> void:
	_ellipse(Vector2(0, -26), Vector2(20, 27), Color("8f6a48"))
	_ellipse(Vector2(0, -18), Vector2(12, 16), Color("d9bd92"))
	for side: float in [-1.0, 1.0]:
		_shape([Vector2(side * 18, -42), Vector2(side * 15, -58), Vector2(side * 5, -50)], Color("8f6a48"))
		draw_circle(Vector2(side * 8, -38), 8, Color("fff7e6"))
		draw_circle(Vector2(side * 8, -38), 3.5, INK)
	_shape([Vector2(-3, -33), Vector2(3, -33), Vector2(0, -26)], Color("e8a33e"))


func _draw_kind(color: Color) -> void:
	draw_line(Vector2(-5, -14), Vector2(-5, 0), Color("4a5a6a"), 6.0)
	draw_line(Vector2(5, -14), Vector2(5, 0), Color("4a5a6a"), 6.0)
	_shape([Vector2(-10, -12), Vector2(-8, -34), Vector2(8, -34), Vector2(10, -12)], color)
	draw_line(Vector2(-8, -31), Vector2(-16, -20), color, 5.0)
	draw_line(Vector2(8, -31), Vector2(16, -20), color, 5.0)
	draw_circle(Vector2(0, -43), 10, SKIN)
	_ellipse(Vector2(0, -49), Vector2(10.5, 6), Color("5b4330"))
	_shape([Vector2(-6, -34), Vector2(6, -34), Vector2(0, -26)], Color("e8b93e"))
	draw_circle(Vector2(-3.5, -42), 1.3, INK)
	draw_circle(Vector2(3.5, -42), 1.3, INK)
	draw_arc(Vector2(0, -40), 4, 0.3, PI - 0.3, 8, INK, 1.2)


func _draw_blume(color: Color) -> void:
	draw_line(Vector2.ZERO, Vector2(0, -34), Color("4f7a3a"), 3.0)
	_ellipse(Vector2(7, -14), Vector2(8, 3), Color("4f7a3a"))
	for step: int in 6:
		draw_circle(Vector2(0, -38) + Vector2.from_angle(step * TAU / 6.0) * 8, 6, color)
	draw_circle(Vector2(0, -38), 5, Color("f7d055"))


func _draw_falter(color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		_ellipse(Vector2(side * 8, -5), Vector2(8, 9), color)
		_ellipse(Vector2(side * 6, 6), Vector2(5, 6), color.darkened(0.15))
	draw_line(Vector2(0, -10), Vector2(0, 10), INK, 2.5)


func _draw_karte(_color: Color) -> void:
	_shape([Vector2(-80, -52), Vector2(78, -58), Vector2(82, 50), Vector2(-76, 56)], Color("ecd9a8"))
	draw_dashed_line(Vector2(-55, 35), Vector2(-10, 5), INK, 3.0, 8.0)
	draw_dashed_line(Vector2(-10, 5), Vector2(40, 15), INK, 3.0, 8.0)
	draw_line(Vector2(40, -18), Vector2(58, 0), COLORS["rot"], 6.0)
	draw_line(Vector2(58, -18), Vector2(40, 0), COLORS["rot"], 6.0)
	_shape([Vector2(-50, -8), Vector2(-36, -34), Vector2(-22, -8)], Color("7c8797"))
	_shape([Vector2(-66, -28), Vector2(-60, -44), Vector2(-54, -28)], COLORS["rot"])


func _draw_truhe(_color: Color) -> void:
	draw_rect(Rect2(-26, -26, 52, 28), Color("8c98a5"))
	draw_rect(Rect2(-28, -32, 56, 8), Color("6f7b88"))
	draw_rect(Rect2(-8, -20, 20, 14), Color("fff7e6"))


func _draw_laterne(_color: Color) -> void:
	draw_circle(Vector2(0, -14), 26, Color(1, 0.85, 0.45, 0.25))
	draw_rect(Rect2(-7, -22, 14, 18), Color("f7d055"))
	draw_rect(Rect2(-9, -25, 18, 4), INK)
	draw_rect(Rect2(-9, -5, 18, 5), INK)


func _draw_note(_color: Color) -> void:
	_ellipse(Vector2(-6, 0), Vector2(7, 5), INK)
	_ellipse(Vector2(16, -4), Vector2(7, 5), INK)
	draw_line(Vector2(0, 0), Vector2(0, -32), INK, 3.0)
	draw_line(Vector2(22, -4), Vector2(22, -36), INK, 3.0)
	draw_line(Vector2(0, -32), Vector2(22, -36), INK, 6.0)


func _draw_regenbogen(_color: Color) -> void:
	var bands: Array[String] = ["rot", "orange", "gelb", "gruen", "blau", "violett"]
	for index: int in bands.size():
		draw_arc(Vector2.ZERO, 170 - index * 9, PI, TAU, 40, Color(COLORS[bands[index]], 0.75), 9.0)
