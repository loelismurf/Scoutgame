# Muster einer Pfadikrawatte: prüfen und als Bild zeichnen. Dasselbe Bild zeigt der Editor (TieEditor) und trägt die Figur.
#
# Das Tuch ist ein Dreieck: oben die lange Kante (liegt im Nacken), links und rechts die Enden mit dem Knoten, unten die Spitze
# auf dem Rücken. Ein Muster ist ein Dictionary, damit es ohne Umwege gespeichert und an den Server geschickt werden kann:
#   layout   Nummer in LAYOUTS
#   colors   zwei Grundfarben als «rrggbb»
#   stripes  bis zu MAX_STRIPES Streifen, von der Kante nach innen: {color, width}
#   symbol   Nummer in SYMBOLS (0 = keines), symbol_color
#   cells    gemalte Felder: Feldnummer (als Text) → Farbe. Sie liegen über Grundfarbe und Streifen.
class_name TiePattern
extends RefCounted

const LAYOUTS: Array[String] = ["Einfarbig", "Links und rechts", "Oben und unten", "Geviertelt", "Schräge Streifen", "Karo"]
const SYMBOLS: Array[String] = ["Keines", "Lilie", "Kleeblatt", "Stern", "Tanne", "Berge", "Kreuz"]
const MAX_STRIPES: int = 4
## Breite eines Streifens in Schritten. Ein Schritt ist STRIPE_STEP der Tuchhöhe.
const MAX_STRIPE_WIDTH: int = 6
const STRIPE_STEP: float = 0.028
## Malfelder: Spalten über die lange Kante, Reihen bis zur Spitze.
const GRID := Vector2i(32, 16)
const IMAGE_SIZE := Vector2i(256, 128)
const DIAGONAL: float = 0.70711
const SYMBOL_MIDDLE := Vector2(0.0, 0.52)
const SYMBOL_SIZE: float = 0.17

# Muster (als Text) → fertiges Bild. Alle Figuren einer Abteilung teilen sich eines.
static var _textures: Dictionary[String, ImageTexture] = {}


## Einfarbige Krawatte ohne Streifen.
static func plain(color: Color) -> Dictionary:
	return {"layout": 0, "colors": [color.to_html(false), color.to_html(false)], "stripes": [], "symbol": 0, "symbol_color": "ffffff", "cells": {}}


## Prüft ein Muster von aussen (Datei, anderes Programm). Ergibt ein sauberes Muster oder {} wenn etwas nicht stimmt.
static func checked(data: Variant) -> Dictionary:
	if not data is Dictionary:
		return {}
	var source: Dictionary = data
	var colors: Variant = source.get("colors")
	var stripes: Variant = source.get("stripes", [])
	var cells: Variant = source.get("cells", {})
	if not _is_index(source.get("layout"), LAYOUTS.size()) or not _is_index(source.get("symbol", 0), SYMBOLS.size()):
		return {}
	if not colors is Array or (colors as Array).size() != 2 or not (colors as Array).all(_is_color) or not _is_color(source.get("symbol_color", "ffffff")):
		return {}
	if not stripes is Array or (stripes as Array).size() > MAX_STRIPES or not cells is Dictionary or (cells as Dictionary).size() > GRID.x * GRID.y:
		return {}
	var result: Dictionary = {"layout": int(source["layout"]), "colors": (colors as Array).duplicate(), "stripes": [],
		"symbol": int(source.get("symbol", 0)), "symbol_color": source.get("symbol_color", "ffffff"), "cells": {}}
	for stripe: Variant in stripes:
		if not stripe is Dictionary or not _is_color((stripe as Dictionary).get("color")) \
				or not _is_index(stripe.get("width"), MAX_STRIPE_WIDTH + 1) or int(stripe["width"]) < 1:
			return {}
		result["stripes"].append({"color": stripe["color"], "width": int(stripe["width"])})
	for cell: Variant in cells:
		var number: String = str(cell)
		if not number.is_valid_int() or not _is_index(int(number), GRID.x * GRID.y) or not _is_color(cells[cell]):
			return {}
		result["cells"][str(int(number))] = cells[cell]
	return result


## Bild des Musters. Gleiche Muster ergeben dasselbe Bild.
static func texture_of(pattern: Dictionary) -> ImageTexture:
	var key: String = JSON.stringify(pattern, "", true)
	if not _textures.has(key):
		if _textures.size() > 64:  # beim Gestalten entstehen viele Zwischenstände
			_textures.clear()
		var image: Image = draw(pattern)
		image.generate_mipmaps()
		_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]


## Zeichnet das Muster. Auch neben dem Dreieck liegt Farbe, damit an der Kante des Tuchs nichts Fremdes durchscheint.
static func draw(pattern: Dictionary) -> Image:
	var image := Image.create_empty(IMAGE_SIZE.x, IMAGE_SIZE.y, false, Image.FORMAT_RGB8)
	var base := Color(pattern["colors"][0])
	var second := Color(pattern["colors"][1])
	var stripes: Array[Color] = []  # je Schritt von der Kante nach innen
	for stripe: Dictionary in pattern["stripes"]:
		for _step: int in int(stripe["width"]):
			stripes.append(Color(stripe["color"]))
	var symbol: int = pattern["symbol"]
	var symbol_color := Color(pattern["symbol_color"])
	var painted: Dictionary[int, Color] = {}
	for cell: String in pattern["cells"]:
		painted[int(cell)] = Color(pattern["cells"][cell])
	for row: int in IMAGE_SIZE.y:
		var y: float = (row + 0.5) / IMAGE_SIZE.y
		for column: int in IMAGE_SIZE.x:
			var x: float = (column + 0.5) / IMAGE_SIZE.x * 2.0 - 1.0
			var color: Color = second if _is_second(pattern["layout"], x, y) else base
			var step: int = maxi(int((1.0 - absf(x) - y) * DIAGONAL / STRIPE_STEP), 0)
			if step < stripes.size():
				color = stripes[step]
			if symbol > 0 and is_in_symbol(symbol, (Vector2(x, y) - SYMBOL_MIDDLE) / SYMBOL_SIZE):
				color = symbol_color
			if not painted.is_empty():
				color = painted.get(cell_at(Vector2(x, y)), color)
			image.set_pixel(column, row, color)
	return image


## Malfeld an einer Stelle des Tuchs (x −1 bis 1, y 0 bis 1).
static func cell_at(place: Vector2) -> int:
	var column: int = clampi(int((place.x + 1.0) / 2.0 * GRID.x), 0, GRID.x - 1)
	return clampi(int(place.y * GRID.y), 0, GRID.y - 1) * GRID.x + column


## Liegt diese Stelle auf dem Tuch?
static func is_on_cloth(place: Vector2) -> bool:
	return place.y >= 0.0 and absf(place.x) + place.y <= 1.0


static func _is_second(layout: int, x: float, y: float) -> bool:
	match layout:
		1: return x > 0.0
		2: return y > 0.42
		3: return (x > 0.0) != (y > 0.36)
		4: return posmod(floori((x + y) * 6.0), 2) == 1
		5: return posmod(floori((x + y) * 6.0) + floori((x - y) * 6.0), 2) == 1
	return false


## Ist die Stelle (−1 bis 1, y nach unten) Teil des Symbols? Eigene, einfache Formen, keine Zeichen eines Verbands.
static func is_in_symbol(symbol: int, p: Vector2) -> bool:
	if absf(p.x) > 1.0 or absf(p.y) > 1.0:
		return false
	var side: float = absf(p.x)
	match symbol:
		1:  # Lilie: Blatt in der Mitte, zwei geschwungene Blätter, Band, drei Füsse
			var middle: bool = side < 0.26 * sqrt(clampf(1.0 - absf(p.y + 0.35) / 0.62, 0.0, 1.0)) and p.y < 0.27
			var curl: float = Vector2(side - 0.50, p.y + 0.02).length()
			var leaf: bool = curl < 0.38 and Vector2(side - 0.60, p.y - 0.12).length() > 0.25 and p.y < 0.27
			var band: bool = side < 0.46 and p.y > 0.29 and p.y < 0.43
			var foot: bool = p.y >= 0.45 and p.y < 0.95 and (side < 0.13 * (1.0 - (p.y - 0.45) * 1.2) or absf(side - 0.14 - (p.y - 0.45) * 0.6) < 0.09)
			return middle or leaf or band or foot
		2:  # Kleeblatt: drei Blätter und ein Stiel
			var top: bool = Vector2(p.x, p.y + 0.48).length() < 0.38
			var beside: bool = Vector2(side - 0.42, p.y - 0.08).length() < 0.38
			return top or beside or (absf(p.x - 0.18 * maxf(p.y, 0.0)) < 0.09 and p.y > 0.0 and p.y < 0.95)
		3:
			var reach: float = absf(fposmod(atan2(p.x, -p.y), TAU / 5.0) - TAU / 10.0) / (TAU / 10.0)
			return p.length() < lerpf(0.40, 0.95, reach * reach)
		4:
			if p.y > 0.62:
				return side < 0.12 and p.y < 0.95
			var tier: float = fposmod(p.y + 0.95, 0.523) / 0.523
			return p.y > -0.95 and side < 0.10 + (0.22 + 0.16 * floorf((p.y + 0.95) / 0.523)) * tier
		5:
			return p.y < 0.55 and (p.y > -0.65 + absf(p.x + 0.25) * 1.7 or p.y > -0.25 + absf(p.x - 0.45) * 1.5)
		6:
			return (side < 0.26 and absf(p.y) < 0.85) or (side < 0.85 and absf(p.y) < 0.26)
	return false


static func _is_index(value: Variant, count: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and int(value) >= 0 and int(value) < count


static func _is_color(value: Variant) -> bool:
	return value is String and (value as String).length() == 6 and (value as String).is_valid_hex_number()
