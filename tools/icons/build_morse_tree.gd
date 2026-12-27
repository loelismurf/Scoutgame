# Zeichnet den Morsebaum als Karte im Format A6 quer (148 × 105 mm) nach assets/print/morsebaum_a6.svg.
#
#   Godot --headless --path . -s tools/icons/build_morse_tree.gd
#
# Masse in Millimetern. Punkt = gestrichelte Linie, Strich = ausgezogene Linie. Wo ein Zeichen steht, sagt
# scripts/lessons/morse_tree.gd; von wo die Linie kommt und wie sie aussieht, ergibt sich aus dem Morsezeichen selbst.
# Die Schrift (Open Sans, in Godot eingebaut) wird in Umrisse verwandelt: So sieht die Karte überall gleich aus, und
# Godot kann sie anzeigen (es liest keinen Text in SVG-Dateien).
extends SceneTree

const OUT: String = "res://assets/print/morsebaum_a6.svg"
const INK: String = "#1c1712"
const LETTER: String = "#ffffff"
const SIGN: String = "#7fdcf5"
const SIGNAL: String = "#ffb27a"
const STEP: String = "#ffe600"
## Kasten neben einem Satzzeichen, das auch ein Signal ist: Text, Mitte.
const EXTRA_BOXES: Array[Array] = [["Ende", 56.4, 66], ["Nicht\nverstanden", 20.6, 76]]

var _font: Font = ThemeDB.fallback_font
var _svg: PackedStringArray = PackedStringArray()


func _init() -> void:
	_svg.append('<svg xmlns="http://www.w3.org/2000/svg" width="148mm" height="105mm" viewBox="0 0 148 105">')
	_svg.append("<title>Morsebaum A6</title>")
	_svg.append('<rect width="148" height="105" fill="#ffffff"/>')
	for code: String in MorseTree.PLACES:
		_line(code)
	for box: Array in EXTRA_BOXES:
		_box(box[0], Vector2(box[1], box[2]))
	for code: String in MorseTree.PLACES:
		_node(MorseTree.PLACES[code])
	_circle(MorseTree.ROOT, 1.3, INK)
	_text("Start", MorseTree.ROOT + Vector2(0, -2.4), 2.6)
	_text("Punkt", Vector2(55, 7.6), 3.2)
	_text("Strich", Vector2(93, 7.6), 3.2)
	_legend()
	_svg.append("</svg>")
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string("\n".join(_svg) + "\n")
	file.close()
	print("Morsebaum: %d Zeichen, %d Bytes" % [MorseTree.PLACES.size(), FileAccess.get_file_as_bytes(OUT).size()])
	quit()


func _line(code: String) -> void:
	assert(code.length() == 1 or MorseTree.PLACES.has(code.left(-1)), "Vorgänger fehlt: " + code)
	_stroke(MorseTree.position_of(code.left(-1)), MorseTree.line_end(code), code.ends_with("."))


func _stroke(from: Vector2, to: Vector2, dashed: bool) -> void:
	_svg.append('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="%s" stroke-width="%s"%s/>' % [from.x, from.y, to.x, to.y, INK,
		"0.8" if dashed else "1.1", ' stroke-dasharray="1.3 0.9"' if dashed else ""])


func _circle(center: Vector2, radius: float, fill: String) -> void:
	_svg.append('<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" stroke="%s" stroke-width="0.35"/>' % [center.x, center.y, radius, fill, INK])


func _node(place: Array) -> void:
	var center := Vector2(place[2], place[3])
	var kind: String = place[1]
	if kind == "k":
		_box(place[0], center)
		return
	_circle(center, MorseTree.RADIUS[kind], {"b": LETTER, "z": LETTER, "s": SIGN, "p": STEP}[kind])
	if kind != "p":
		_text(place[0], center, {"b": 3.3 if place[0] == "CH" else 4.2, "z": 3.2, "s": 3.4}[kind])


func _box(text: String, center: Vector2) -> void:
	var lines: PackedStringArray = text.split("\n")
	var width: float = 0.0
	for line: String in lines:
		width = maxf(width, _width(line, 2.05))
	var box := Vector2(width + 1.6, 1.5 + 2.5 * lines.size())
	_svg.append('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="0.6" fill="%s" stroke="%s" stroke-width="0.3"/>' % [
		center.x - box.x * 0.5, center.y - box.y * 0.5, box.x, box.y, SIGNAL, INK])
	for index: int in lines.size():
		_text(lines[index], center + Vector2(0, (index - (lines.size() - 1) * 0.5) * 2.5), 2.05)


func _legend() -> void:
	_text("Morsebaum", Vector2(80, 85.5), 4.4, false)
	_stroke(Vector2(112, 85.5), Vector2(118, 85.5), true)
	_text("Punkt", Vector2(119, 85.5), 2.5, false)
	_stroke(Vector2(128, 85.5), Vector2(134, 85.5), false)
	_text("Strich", Vector2(135, 85.5), 2.5, false)
	_text("Beginne beim Start und folge Linie um Linie.", Vector2(80, 90.6), 2.4, false)
	_text("Beispiel: Strich, Punkt, Strich, Punkt = C", Vector2(80, 94.2), 2.4, false)
	var x: float = 81.0
	for entry: Array in [[STEP, "noch kein Zeichen"], [SIGN, "Satzzeichen"], [SIGNAL, "Signal"]]:
		_circle(Vector2(x, 98.3), 1.0, entry[0])
		_text(entry[1], Vector2(x + 1.8, 98.3), 2.2, false)
		x += _width(entry[1], 2.2) + 6.0


func _width(text: String, height: float) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * height / 100.0


# Text als Umriss. «at» ist die Mitte (oder links in der Mitte), «size» der Schriftgrad in mm.
func _text(text: String, at: Vector2, size: float, centered: bool = true) -> void:
	var server: TextServer = TextServerManager.get_primary_interface()
	var font_id: RID = _font.get_rids()[0]
	var pen := Vector2(at.x - (_width(text, size) * 0.5 if centered else 0.0), at.y + size * 0.36)
	var path: String = ""
	for index: int in text.length():
		var glyph: int = server.font_get_glyph_index(font_id, 100, text.unicode_at(index), 0)
		path += _outline(server.font_get_glyph_contours(font_id, 100, glyph), pen, size / 100.0)
		pen.x += server.font_get_glyph_advance(font_id, 100, glyph).x * size / 100.0
	_svg.append('<path fill="%s" d="%s"/>' % [INK, path])


# TrueType-Umriss: Zwischen zwei Stützpunkten ausserhalb der Kurve liegt immer ein Punkt genau in ihrer Mitte.
func _outline(glyph: Dictionary, pen: Vector2, factor: float) -> String:
	var points: PackedVector3Array = glyph.get("points", PackedVector3Array())
	var result: String = ""
	var first: int = 0
	for last: int in glyph.get("contours", PackedInt32Array()):
		var ring: Array[Vector3] = []
		for index: int in range(first, last + 1):
			var point: Vector3 = points[index]
			assert(int(point.z) != TextServer.CONTOUR_CURVE_TAG_OFF_CUBIC)
			if not ring.is_empty() and not _is_on(ring.back()) and not _is_on(point):
				ring.append(Vector3((ring.back().x + point.x) * 0.5, (ring.back().y + point.y) * 0.5, TextServer.CONTOUR_CURVE_TAG_ON))
			ring.append(point)
		first = last + 1
		if not _is_on(ring[0]) and not _is_on(ring.back()):
			ring.append(Vector3((ring[0].x + ring.back().x) * 0.5, (ring[0].y + ring.back().y) * 0.5, TextServer.CONTOUR_CURVE_TAG_ON))
		while not _is_on(ring[0]):
			ring.append(ring.pop_front())
		ring.append(ring[0])
		result += "M" + _pair(ring[0], pen, factor)
		var index: int = 1
		while index < ring.size():
			if _is_on(ring[index]):
				result += "L" + _pair(ring[index], pen, factor)
				index += 1
			else:
				result += "Q" + _pair(ring[index], pen, factor) + " " + _pair(ring[index + 1], pen, factor)
				index += 2
		result += "Z"
	return result


func _is_on(point: Vector3) -> bool:
	return int(point.z) == TextServer.CONTOUR_CURVE_TAG_ON


func _pair(point: Vector3, pen: Vector2, factor: float) -> String:
	return "%.3f %.3f" % [pen.x + point.x * factor, pen.y + point.y * factor]
