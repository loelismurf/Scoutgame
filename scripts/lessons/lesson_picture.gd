# Zeichnung zu einem Kurs-Schritt: Semaphor-Figur, Wegzeichen, Wegmarkierungen, Wolken, Buchstabengitter.
# «picture» hat die Form «art:inhalt», z. B. «semaphor:PFADI», «weg:pfeil», «wandern:gelb», «wolke:amboss», «gitter:».
class_name LessonPicture
extends Control

const INK: Color = Color(0.25, 0.17, 0.1)
const PAPER: Color = Color(0.93, 0.87, 0.74)
const RED: Color = Color(0.82, 0.16, 0.14)
const YELLOW: Color = Color(0.97, 0.79, 0.12)
const BLUE: Color = Color(0.16, 0.38, 0.72)
## Stellungen der beiden Flaggen, von vorne gesehen: 0 = unten, dann im Uhrzeigersinn in Schritten von 45°.
const SEMAPHORE: Dictionary[String, Vector2i] = {
	"A": Vector2i(1, 0), "B": Vector2i(2, 0), "C": Vector2i(3, 0), "D": Vector2i(4, 0), "E": Vector2i(0, 5), "F": Vector2i(0, 6),
	"G": Vector2i(0, 7), "H": Vector2i(2, 1), "I": Vector2i(1, 3), "J": Vector2i(4, 6), "K": Vector2i(1, 4), "L": Vector2i(1, 5),
	"M": Vector2i(1, 6), "N": Vector2i(1, 7), "O": Vector2i(2, 3), "P": Vector2i(2, 4), "Q": Vector2i(2, 5), "R": Vector2i(2, 6),
	"S": Vector2i(2, 7), "T": Vector2i(3, 4), "U": Vector2i(3, 5), "V": Vector2i(4, 7), "W": Vector2i(5, 6), "X": Vector2i(5, 7),
	"Y": Vector2i(3, 6), "Z": Vector2i(6, 7)}

var picture: String = "":
	set(value):
		picture = value
		visible = not value.is_empty()
		queue_redraw()


func _ready() -> void:
	custom_minimum_size = Vector2(0, 190)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var content: String = picture.get_slice(":", 1)
	match picture.get_slice(":", 0):
		"semaphor":
			for index: int in content.length():
				_draw_semaphore(Vector2(size.x * (index + 0.5) / content.length(), size.y * 0.5), content[index])
		"weg":
			_draw_track_sign(size * 0.5, content)
		"wandern":
			_draw_trail_mark(content)
		"wolke":
			_draw_cloud(content)
		"gitter":
			_draw_grid()


func _draw_semaphore(center: Vector2, letter: String) -> void:
	draw_circle(center + Vector2(0, -34), 10, INK)
	draw_rect(Rect2(center + Vector2(-8, -22), Vector2(16, 40)), INK)
	draw_line(center + Vector2(-4, 16), center + Vector2(-9, 52), INK, 7)
	draw_line(center + Vector2(4, 16), center + Vector2(9, 52), INK, 7)
	var places: Vector2i = SEMAPHORE.get(letter, Vector2i(0, 0))
	for arm: int in 2:
		var direction: Vector2 = Vector2.DOWN.rotated(places[arm] * PI / 4.0)
		var shoulder: Vector2 = center + Vector2(-7 if arm == 0 else 7, -16)
		var hand: Vector2 = shoulder + direction * 34
		var tip: Vector2 = shoulder + direction * 66
		draw_line(shoulder, tip, INK, 4)
		# Die Flagge hängt auf der Seite, die nach aussen schaut: rot und gelb, schräg geteilt.
		var across: Vector2 = direction.orthogonal() * (22 if (direction.x > 0.1 or (absf(direction.x) <= 0.1 and arm == 1)) else -22)
		draw_colored_polygon(PackedVector2Array([hand, tip, tip + across]), RED)
		draw_colored_polygon(PackedVector2Array([hand, tip + across, hand + across]), YELLOW)


func _draw_track_sign(center: Vector2, sign_name: String) -> void:
	match sign_name:
		"pfeil":
			draw_line(center + Vector2(-70, 0), center + Vector2(66, 0), INK, 9, true)
			draw_line(center + Vector2(70, 0), center + Vector2(34, -34), INK, 9, true)
			draw_line(center + Vector2(70, 0), center + Vector2(34, 34), INK, 9, true)
		"kreuz":
			draw_line(center + Vector2(-50, -50), center + Vector2(50, 50), INK, 9, true)
			draw_line(center + Vector2(-50, 50), center + Vector2(50, -50), INK, 9, true)
		"ende":
			draw_arc(center, 56, 0, TAU, 64, INK, 9, true)
			draw_circle(center, 12, INK)
		"nachricht":
			draw_rect(Rect2(center - Vector2(46, 46), Vector2(92, 92)), INK, false, 9)
			draw_string(get_theme_default_font(), center + Vector2(-11, 14), "3", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, INK)
			draw_line(center + Vector2(62, 0), center + Vector2(124, 0), INK, 7, true)
			draw_line(center + Vector2(126, 0), center + Vector2(106, -18), INK, 7, true)
			draw_line(center + Vector2(126, 0), center + Vector2(106, 18), INK, 7, true)


func _draw_trail_mark(color_name: String) -> void:
	var center: Vector2 = size * 0.5
	var signpost := PackedVector2Array([center + Vector2(-120, -34), center + Vector2(90, -34), center + Vector2(130, 0),
		center + Vector2(90, 34), center + Vector2(-120, 34)])
	draw_rect(Rect2(center.x - 8, center.y - 60, 16, 155), Color(0.5, 0.5, 0.5))
	draw_colored_polygon(signpost, BLUE if color_name == "blau" else YELLOW)
	var stripes: Array[Color] = []
	if color_name == "rot":
		stripes = [Color.WHITE, RED, Color.WHITE]
	elif color_name == "blau":
		stripes = [Color.WHITE, Color(0.1, 0.55, 0.85), Color.WHITE]
	if not stripes.is_empty():
		for index: int in 3:
			var top: float = -34.0 + index * 68.0 / 3.0
			var low: float = top + 68.0 / 3.0
			var edge := func(y: float) -> float: return 130.0 - absf(y) * 40.0 / 34.0
			var points := PackedVector2Array([center + Vector2(40, top), center + Vector2(edge.call(top), top)])
			if index == 1:
				points.append(center + Vector2(130, 0))
			points.append_array([center + Vector2(edge.call(low), low), center + Vector2(40, low)])
			draw_colored_polygon(points, stripes[index])
	signpost.append(signpost[0])
	draw_polyline(signpost, INK, 3, true)


func _draw_cloud(kind: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.75, 0.92))
	draw_rect(Rect2(0, size.y - 22, size.x, 22), Color(0.4, 0.6, 0.3))
	var center: Vector2 = size * 0.5
	match kind:
		"haufen":
			for spot: Vector3 in [Vector3(-170, 0, 26), Vector3(-140, -14, 32), Vector3(-108, 0, 26), Vector3(90, -20, 24), Vector3(120, -34, 32), Vector3(152, -20, 25)]:
				draw_circle(center + Vector2(spot.x, spot.y), spot.z, Color.WHITE)
		"feder":
			for index: int in 9:
				var from: Vector2 = Vector2(size.x * (0.08 + index * 0.1), 50 + (index % 3) * 22)
				draw_arc(from + Vector2(30, 60), 70, -2.3, -1.2, 24, Color(1, 1, 1, 0.8), 3 + index % 3, true)
		"amboss":
			for spot: Vector3 in [Vector3(-50, 50, 34), Vector3(0, 46, 42), Vector3(52, 50, 34), Vector3(-26, 10, 38), Vector3(28, 6, 40), Vector3(0, -28, 38)]:
				draw_circle(center + Vector2(spot.x, spot.y - 12), spot.z, Color(0.45, 0.48, 0.56) if spot.y > 40 else Color(0.8, 0.82, 0.87))
			draw_colored_polygon(PackedVector2Array([center + Vector2(-150, -78), center + Vector2(170, -78), center + Vector2(60, -40), center + Vector2(-50, -40)]), Color(0.86, 0.88, 0.92))
			draw_polyline(PackedVector2Array([center + Vector2(8, 52), center + Vector2(-8, 66), center + Vector2(4, 66), center + Vector2(-8, 88)]), YELLOW, 4)


# Buchstabengitter: Zeile und Spalte ergeben eine Zahl. J steht beim I.
func _draw_grid() -> void:
	var font: Font = get_theme_default_font()
	var cell: float = 28.0
	var origin: Vector2 = Vector2(size.x * 0.5 - cell * 2.5, 38)
	for index: int in 5:
		draw_string(font, origin + Vector2(index * cell + 9, -10), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, RED)
		draw_string(font, origin + Vector2(-22, index * cell + 21), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, RED)
	for index: int in 25:
		var letter: String = "ABCDEFGHIKLMNOPQRSTUVWXYZ"[index]
		var corner: Vector2 = origin + Vector2(index % 5, index / 5) * cell
		draw_rect(Rect2(corner, Vector2(cell, cell)), INK, false, 1.5)
		draw_string(font, corner + Vector2(8, 21), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
