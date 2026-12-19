# Farbpalette (data/art/palette.tres, scripts/data_types/art_palette.gd, PaletteMesh).
extends GutTest

const IMPORT_FILE: String = ArtPalette.IMAGE_PATH + ".import"


func test_palette_data_is_valid() -> void:
	var problems: PackedStringArray = ArtPalette.main().validate()
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_field_numbers_follow_rows_and_columns() -> void:
	var palette: ArtPalette = ArtPalette.main()
	assert_eq(palette.index_of(&"holz_hell"), 0, "erstes Feld der ersten Zeile")
	assert_eq(palette.index_of(&"holz_mittel"), 1)
	assert_eq(palette.index_of(&"stein_hell"), ArtPalette.GRID, "erstes Feld der zweiten Zeile")
	assert_eq(palette.index_of(&"gibt_es_nicht"), -1)
	assert_eq(ArtPalette.field_uv(0), Vector2(0.5, 0.5) / ArtPalette.GRID, "UV zeigt in die Feldmitte")


func test_image_matches_data() -> void:
	# Schlägt fehl, wenn palette.tres geändert, das Bild aber nicht neu erzeugt wurde:
	#   godot --headless --path . -s tools/build_palette.gd
	var palette: ArtPalette = ArtPalette.main()
	var image: Image = (load(ArtPalette.IMAGE_PATH) as Texture2D).get_image()
	assert_eq(image.get_size(), Vector2i.ONE * ArtPalette.GRID * ArtPalette.FIELD_PIXELS)
	var wrong: PackedStringArray = []
	for swatch: StringName in palette.swatch_names():
		var pixel: Vector2i = Vector2i(ArtPalette.field_uv(palette.index_of(swatch)) * Vector2(image.get_size()))
		var expected: Color = palette.color_of(swatch)
		var actual: Color = image.get_pixelv(pixel)
		if absf(actual.r - expected.r) > 0.01 or absf(actual.g - expected.g) > 0.01 or absf(actual.b - expected.b) > 0.01:
			wrong.append("%s: Bild %s, Daten %s" % [swatch, actual.to_html(false), expected.to_html(false)])
	assert_eq(wrong.size(), 0, "Palettenbild veraltet – tools/build_palette.gd ausführen:\n" + "\n".join(wrong))


func test_image_is_imported_without_color_loss() -> void:
	var settings: String = FileAccess.get_file_as_string(IMPORT_FILE)
	assert_string_contains(settings, "compress/mode=0", "verlustfrei, sonst verschieben sich die Farben")
	assert_string_contains(settings, "detect_3d/compress_to=0", "keine automatische Komprimierung beim Einsatz in 3D")
	assert_string_contains(settings, "mipmaps/generate=false", "keine Mipmaps, sonst mischen sich Nachbarfelder")


func test_palette_mesh_sets_material_and_field() -> void:
	var mesh: PaletteMesh = PaletteMesh.new()
	mesh.swatch = &"stein"
	assert_eq(mesh.material_override, PaletteMesh.PALETTE_MATERIAL)
	assert_eq(mesh.get_instance_shader_parameter(&"swatch"), ArtPalette.main().index_of(&"stein"))
	mesh.swatch = &"gras"
	assert_eq(mesh.get_instance_shader_parameter(&"swatch"), ArtPalette.main().index_of(&"gras"), "Wechsel wirkt sofort")
	mesh.free()


func test_npcs_use_palette_fields() -> void:
	for npc: NpcData in GameData.get_all_npcs():
		assert_true(ArtPalette.main().has_swatch(npc.body_swatch), "%s: Farbfeld «%s»" % [npc.id, npc.body_swatch])
