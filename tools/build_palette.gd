# Erzeugt aus data/art/palette.tres
#   - das Palettenbild assets/textures/palette_main.png (für Shader und Blender-Modelle)
#   - die Feldtabelle documentation/architecture/farbpalette.md
# Nach jeder Änderung an der Palette ausführen:
#   godot --headless --path . -s tools/build_palette.gd
# Danach einmal «--import» laufen lassen (oder den Editor öffnen), damit Godot das neue Bild übernimmt.
# Der Test test_art_palette.gd meldet, wenn Bild und Daten nicht mehr zusammenpassen.
extends SceneTree

const DOC_PATH: String = "res://documentation/architecture/farbpalette.md"


func _initialize() -> void:
	var palette: ArtPalette = ArtPalette.main()
	var problems: PackedStringArray = palette.validate()
	if not problems.is_empty():
		for problem: String in problems:
			printerr("PALETTE: ", problem)
		quit(1)
		return
	var image_error: Error = palette.build_image().save_png(ArtPalette.IMAGE_PATH)
	var doc_error: Error = _write_doc(palette)
	print("PALETTE: %d Felder → %s (%s), %s (%s)" % [palette.swatch_names().size(),
		ArtPalette.IMAGE_PATH, error_string(image_error), DOC_PATH, error_string(doc_error)])
	quit(0 if image_error == OK and doc_error == OK else 1)


func _write_doc(palette: ArtPalette) -> Error:
	var lines: PackedStringArray = [
		"# Farbpalette (automatisch erzeugt)",
		"",
		"Nicht von Hand bearbeiten: Quelle ist `data/art/palette.tres`, erzeugt mit `tools/build_palette.gd`.",
		"Regeln: [Produktionsstandards, Abschnitt 4](produktionsstandards.md#4-material--und-farbpalette).",
		"",
		"![Palettenbild](../../assets/textures/palette_main.png)",
		"",
		"Zeile = Farbgruppe, Spalte = Feld. Magenta = unbenutzt (Fehlerfarbe). «UV-Mitte» ist der Punkt, auf den",
		"die UVs einer Fläche in Blender zeigen; in Godot genügt der Feldname (`PaletteMesh.swatch`).",
		"",
		"| Nr. | Feldname | Gruppe | Farbe (Hex) | UV-Mitte |",
		"|---|---|---|---|---|",
	]
	for swatch: StringName in palette.swatch_names():
		var index: int = palette.index_of(swatch)
		var uv: Vector2 = ArtPalette.field_uv(index)
		var group: String = palette.rows[index / ArtPalette.GRID].group
		lines.append("| %d | `%s` | %s | `#%s` | %.5f, %.5f |" % [index, swatch, group,
			palette.color_of(swatch).to_html(false), uv.x, uv.y])
	var file: FileAccess = FileAccess.open(DOC_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines) + "\n")
	return OK
