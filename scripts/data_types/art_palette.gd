# Die Farbpalette des Spiels (Low-Poly-Stil ohne Detailtexturen). Werte in data/art/palette.tres.
#
# Jede Zeile (PaletteRow) ist eine Farbgruppe, jede Spalte ein Farbfeld. Aus diesen Daten erzeugt
# tools/build_palette.gd das Palettenbild assets/textures/palette_main.png (16 × 16 Felder à 16 px).
# - Godot-Bauteile nennen nur den Feldnamen (PaletteMesh.swatch); der Shader holt die Farbe aus dem Bild.
# - Blender-Modelle legen die UVs ihrer Flächen in das passende Farbfeld des Bildes.
@tool
class_name ArtPalette
extends Resource

const MAIN_PATH: String = "res://data/art/palette.tres"
const IMAGE_PATH: String = "res://assets/textures/palette_main.png"
## Felder pro Zeile und Anzahl Zeilen.
const GRID: int = 16
## Kantenlänge eines Farbfeldes im Bild in Pixeln.
const FIELD_PIXELS: int = 16
## Farbe unbenutzter Felder: grelles Magenta, damit falsch gelegte UVs sofort auffallen.
const UNUSED_COLOR: Color = Color(1.0, 0.0, 1.0)

@export var rows: Array[PaletteRow] = []

static var _main: ArtPalette


## Die Spielpalette (einmal geladen, auch im Editor nutzbar).
static func main() -> ArtPalette:
	if _main == null:
		_main = load(MAIN_PATH) as ArtPalette
	return _main


## Feldnummer (Zeile × 16 + Spalte) oder −1, wenn es den Namen nicht gibt.
func index_of(swatch: StringName) -> int:
	for row_index: int in rows.size():
		var column: int = rows[row_index].names.find(swatch)
		if column >= 0:
			return row_index * GRID + column
	return -1


func has_swatch(swatch: StringName) -> bool:
	return index_of(swatch) >= 0


func color_of(swatch: StringName) -> Color:
	for row: PaletteRow in rows:
		var column: int = row.names.find(swatch)
		if column >= 0 and column < row.colors.size():
			return row.colors[column]
	return UNUSED_COLOR


func swatch_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for row: PaletteRow in rows:
		names.append_array(row.names)
	return names


## Mitte des Farbfeldes in UV-Koordinaten (0..1) – dorthin zeigen die UVs eines Blender-Modells.
static func field_uv(index: int) -> Vector2:
	return (Vector2(index % GRID, index / GRID) + Vector2(0.5, 0.5)) / float(GRID)


## Baut das Palettenbild (256 × 256 px).
func build_image() -> Image:
	var size: int = GRID * FIELD_PIXELS
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	image.fill(UNUSED_COLOR)
	for row_index: int in rows.size():
		var row: PaletteRow = rows[row_index]
		for column: int in mini(row.names.size(), row.colors.size()):
			var rect: Rect2i = Rect2i(column * FIELD_PIXELS, row_index * FIELD_PIXELS, FIELD_PIXELS, FIELD_PIXELS)
			image.fill_rect(rect, row.colors[column])
	return image


## Prüft die Daten. Leere Liste = alles in Ordnung.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	if rows.size() > GRID:
		problems.append("Zu viele Zeilen: %d (höchstens %d)" % [rows.size(), GRID])
	var seen: Dictionary[StringName, String] = {}
	var name_pattern: RegEx = RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	for row: PaletteRow in rows:
		if row.names.size() != row.colors.size():
			problems.append("Gruppe «%s»: %d Namen, aber %d Farben" % [row.group, row.names.size(), row.colors.size()])
		if row.names.size() > GRID:
			problems.append("Gruppe «%s» hat %d Felder (höchstens %d)" % [row.group, row.names.size(), GRID])
		for column: int in row.names.size():
			var swatch: StringName = row.names[column]
			if name_pattern.search(swatch) == null:
				problems.append("Feldname «%s» nicht erlaubt (klein, Unterstrich, ASCII)" % swatch)
			if seen.has(swatch):
				problems.append("Feldname «%s» doppelt (Gruppen %s und %s)" % [swatch, seen[swatch], row.group])
			seen[swatch] = row.group
			if column < row.colors.size() and row.colors[column].is_equal_approx(UNUSED_COLOR):
				problems.append("Feld «%s» verwendet die Fehlerfarbe Magenta" % swatch)
	return problems
