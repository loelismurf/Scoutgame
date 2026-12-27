# Schreibt Höhe, Wege, Bäche, Wald und See des Tannentals als Bild, aus dem tools/textures/build_hiking_map.py die Wanderkarte zeichnet.
#   & "D:\\Programme\\Godot\\Godot_v4.8-stable_win64_console.exe" --headless --path . -s tools/world/export_map_data.gd
# Ergebnis: documentation/grafik/bilder/karten/tannental_gelaende.exr, ein Bildpunkt = 1 Meter, zwei Bilder nebeneinander:
#   links Rot = Höhe in Metern, Grün = Abstand zum Weg, Blau = Abstand zum Bach (höchstens FAR); rechts Rot = Wald, Grün = See, Blau = Platz.
extends SceneTree

const WORLD_PATH: String = "res://data/world/tannental.tres"
const SAMPLER_PATH: String = "res://scripts/world/terrain/terrain_sampler.gd"
const OUT_PATH: String = "res://documentation/grafik/bilder/karten/tannental_gelaende.exr"
const AREA: Rect2i = Rect2i(-380, -270, 720, 500)
const FAR: float = 12.0


func _initialize() -> void:
	var sampler: Variant = load(SAMPLER_PATH).new(load(WORLD_PATH))  # erst hier laden: vorher kennt Godot die Autoloads nicht
	var picture: Image = Image.create_empty(AREA.size.x * 2, AREA.size.y, false, Image.FORMAT_RGBF)
	for row: int in AREA.size.y:
		for column: int in AREA.size.x:
			var x: float = AREA.position.x + column + 0.5
			var z: float = AREA.position.y + row + 0.5
			var height: float = sampler.height_at(x, z)
			var clearance: Array = sampler.path_clearance(x, z, FAR)
			var edge: float = clampf(clearance[0], -4.0, FAR)
			var is_water: bool = clearance[1]
			picture.set_pixel(column, row, Color(height, FAR if is_water else edge, edge if is_water else FAR))
			picture.set_pixel(column + AREA.size.x, row, Color(clampf(sampler.forest_amount(x, z), 0.0, 1.0),
				1.0 if sampler.is_under_lake(x, z, height) else 0.0, 1.0 if sampler.is_paved(x, z) else 0.0))
	DirAccess.make_dir_recursive_absolute(OUT_PATH.get_base_dir())
	var error: Error = picture.save_exr(OUT_PATH)
	print("[export_map_data] ", OUT_PATH, " ", error_string(error))
	quit(0 if error == OK else 1)
