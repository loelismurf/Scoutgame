# Zeichnet ein Abteilungslogo aus Bausteinen (LogoParts): Schildform, Muster, Symbol, 3 Farben.
# logo = {shape, pattern, symbol, colors: [Grundfarbe, Musterfarbe, Symbolfarbe]} (Indizes).
class_name LogoView
extends Control

## Grösse eines gemalten Symbols im Vergleich zum Logo.
const SYMBOL_SHARE: float = 0.46

var logo: Dictionary = {}:
	set(value):
		logo = value
		queue_redraw()


func _init(start_logo: Dictionary = {}, edge: float = 64.0) -> void:
	logo = start_logo
	custom_minimum_size = Vector2(edge, edge)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var parts: LogoParts = GameData.logo_parts
	if logo.is_empty():
		return
	var colors: Array = logo.get("colors", [0, 1, 2])
	var outline: PackedVector2Array = shape_points(parts.shapes[clampi(int(logo.get("shape", 0)), 0, parts.shapes.size() - 1)], size)
	draw_colored_polygon(outline, parts.color_at(colors[0]))
	var pattern: String = parts.patterns[clampi(int(logo.get("pattern", 0)), 0, parts.patterns.size() - 1)]
	for piece: PackedVector2Array in pattern_pieces(pattern, size):
		for clipped: PackedVector2Array in Geometry2D.intersect_polygons(outline, piece):
			draw_colored_polygon(clipped, parts.color_at(colors[1]))
	var closed := outline.duplicate()
	closed.append(outline[0])
	draw_polyline(closed, Color(0.15, 0.1, 0.05), maxf(size.x / 32.0, 1.5), true)
	var symbol: String = parts.symbols[clampi(int(logo.get("symbol", 0)), 0, parts.symbols.size() - 1)]
	if parts.symbol_pictures.has(symbol):
		var edge: float = minf(size.x, size.y) * SYMBOL_SHARE
		draw_texture_rect(parts.symbol_pictures[symbol], Rect2((size - Vector2.ONE * edge) * 0.5, Vector2.ONE * edge), false, parts.color_at(colors[2]))
		return
	var font: Font = get_theme_default_font()
	var font_size: int = int(size.y * 0.42)
	var text_size: Vector2 = font.get_string_size(symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var anchor := Vector2((size.x - text_size.x) / 2.0, size.y * 0.5 + font.get_ascent(font_size) * 0.38)
	draw_string_outline(font, anchor, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0.15, 0.1, 0.05, 0.6))
	draw_string(font, anchor, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, parts.color_at(colors[2]))


static func shape_points(shape: String, area: Vector2) -> PackedVector2Array:
	var w: float = area.x
	var h: float = area.y
	match shape.to_lower():
		"wappen":
			var points := PackedVector2Array([Vector2(w * 0.08, h * 0.06), Vector2(w * 0.92, h * 0.06), Vector2(w * 0.92, h * 0.5)])
			for step: int in range(1, 8):  # unten rund zulaufend
				var angle: float = PI * step / 8.0
				points.append(Vector2(w * 0.5 + cos(angle) * w * 0.42, h * 0.5 + sin(angle) * h * 0.44))
			points.append(Vector2(w * 0.08, h * 0.5))
			return points
		"wimpel":
			return PackedVector2Array([Vector2(w * 0.06, h * 0.1), Vector2(w * 0.96, h * 0.5), Vector2(w * 0.06, h * 0.9)])
		"raute":
			return PackedVector2Array([Vector2(w * 0.5, h * 0.03), Vector2(w * 0.97, h * 0.5), Vector2(w * 0.5, h * 0.97), Vector2(w * 0.03, h * 0.5)])
	var circle := PackedVector2Array()
	for step: int in 32:
		var angle: float = TAU * step / 32.0
		circle.append(area / 2.0 + Vector2(cos(angle), sin(angle)) * minf(w, h) * 0.46)
	return circle


static func pattern_pieces(pattern: String, area: Vector2) -> Array[PackedVector2Array]:
	var w: float = area.x
	var h: float = area.y
	var pieces: Array[PackedVector2Array] = []
	match pattern.to_lower():
		"geteilt":
			pieces.append(PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * 0.5, h)]))
		"gestreift":
			for stripe: int in [1, 3]:
				var top: float = h * stripe / 5.0
				pieces.append(PackedVector2Array([Vector2(0, top), Vector2(w, top), Vector2(w, top + h / 5.0), Vector2(0, top + h / 5.0)]))
		"kreuz":
			pieces.append(PackedVector2Array([Vector2(w * 0.4, 0), Vector2(w * 0.6, 0), Vector2(w * 0.6, h), Vector2(w * 0.4, h)]))
			pieces.append(PackedVector2Array([Vector2(0, h * 0.4), Vector2(w, h * 0.4), Vector2(w, h * 0.6), Vector2(0, h * 0.6)]))
		# Die folgenden Muster stammen aus den gemalten Wimpeln (documentation/grafik/bilder/2d/pennant_patterns_2d.png).
		"senkrechte streifen":
			for stripe: int in [1, 3, 5]:
				pieces.append(_box(w * stripe / 7.0, 0, w / 7.0, h))
		"schräge streifen":
			for stripe: int in [-2, 0, 2, 4]:
				var left: float = w * stripe / 5.0
				pieces.append(PackedVector2Array([Vector2(left + w * 0.4, 0), Vector2(left + w * 0.6, 0), Vector2(left + w * 0.2, h), Vector2(left, h)]))
		"karo":
			for cell: int in 36:
				if (cell % 6 + cell / 6) % 2 == 0:
					pieces.append(_box(w * (cell % 6) / 6.0, h * (cell / 6) / 6.0, w / 6.0, h / 6.0))
		"punkte":
			for middle: Vector2 in _scattered(w, h):
				pieces.append(_round(middle, w * 0.055, w * 0.055, 14))
		"rauten":
			for middle: Vector2 in _scattered(w, h):
				pieces.append(_round(middle, w * 0.065, h * 0.095, 4))
		"winkel":
			for row: int in 3:
				var top: float = h * (0.02 + 0.34 * row)
				pieces.append(PackedVector2Array([Vector2(0, top), Vector2(w * 0.5, top + h * 0.22), Vector2(w * 0.5, top + h * 0.38), Vector2(0, top + h * 0.16)]))
				pieces.append(PackedVector2Array([Vector2(w, top), Vector2(w, top + h * 0.16), Vector2(w * 0.5, top + h * 0.38), Vector2(w * 0.5, top + h * 0.22)]))
		"wellen":
			for row: int in 3:
				pieces.append(_wave(w, h * (0.2 + 0.3 * row), h * 0.045, h * 0.10))
	return pieces


static func _box(x: float, y: float, wide: float, tall: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + wide, y), Vector2(x + wide, y + tall), Vector2(x, y + tall)])


static func _round(middle: Vector2, radius_x: float, radius_y: float, corners: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step: int in corners:
		var angle: float = TAU * step / corners
		points.append(middle + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points


# Versetzte Reihen von Punkten.
static func _scattered(w: float, h: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for row: int in 5:
		for column: int in 5:
			points.append(Vector2(w * (column + (0.5 if row % 2 == 1 else 0.0) + 0.1) / 4.6, h * (row + 0.5) / 5.0))
	return points


static func _wave(w: float, middle: float, swing: float, thick: float) -> PackedVector2Array:
	const STEPS: int = 24
	var points := PackedVector2Array()
	for step: int in STEPS + 1:
		points.append(Vector2(w * step / STEPS, middle - thick * 0.5 + sin(TAU * 2.0 * step / STEPS) * swing))
	for step: int in range(STEPS, -1, -1):
		points.append(Vector2(w * step / STEPS, middle + thick * 0.5 + sin(TAU * 2.0 * step / STEPS) * swing))
	return points
