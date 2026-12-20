# Baut aus heruntergeladenen ambientCG-Texturen (CC0) die zwei Textur-Stapel für den Boden-Shader:
#   assets/textures/terrain/terrain_albedo_height.webp    Farbe (RGB) + Höhe (A)
#   assets/textures/terrain/terrain_normal_roughness.webp Normale (RGB) + Rauheit (A)
# Jede Bodenschicht ist ein Quadrat; die Quadrate liegen untereinander in der Reihenfolge von
# WorldData.ground_layers. Godot importiert die Bilder als Texture2DArray (eine Ebene pro Schicht).
#
# Ablauf (siehe documentation/architecture/welt-und-zonen.md, «Bodentexturen»):
# 1. Für jede Schicht unten das ambientCG-Paket «<Name>_1K-JPG.zip» von https://ambientcg.com laden und
#    in einen Ordner entpacken: <Quelle>/<Name>/<Name>_1K-JPG_Color.jpg usw.
# 2. Start:
#    & "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s tools/world/build_terrain_textures.gd -- --quelle=C:/Pfad/zur/Quelle
#    Optional: --groesse=512 (Kantenlänge pro Schicht, Standard 1024).
# 3. Godot einmal öffnen (oder --import), damit die Bilder neu importiert werden.
extends SceneTree

const WORLD_PATH: String = "res://data/world/tannental.tres"
const OUT_DIR: String = "res://assets/textures/terrain"
## Welches ambientCG-Paket zu welcher Bodenschicht gehört. Neue Schicht: hier und in ground_layers eintragen.
const SOURCES: Dictionary[StringName, String] = {
	&"gras": "Grass004",
	&"gras_dunkel": "Ground076",
	&"gras_trocken": "Ground037",
	&"stein": "Rock051",
	&"sand": "Gravel023",
	&"schnee": "Snow010A",
	&"weg": "Ground106",
	&"kies": "Ground081",
}
const WEBP_QUALITY: float = 0.92


func _init() -> void:
	var source_dir: String = ""
	var size: int = 1024
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--quelle="):
			source_dir = arg.trim_prefix("--quelle=")
		elif arg.begins_with("--groesse="):
			size = arg.trim_prefix("--groesse=").to_int()
	if source_dir.is_empty():
		push_error("Bitte den Ordner mit den entpackten Texturen angeben: -- --quelle=C:/Pfad")
		quit(1)
		return
	var world: WorldData = load(WORLD_PATH) as WorldData
	var layers: Array[StringName] = world.ground_layers
	var albedo_height: Image = Image.create_empty(size, size * layers.size(), false, Image.FORMAT_RGBA8)
	var normal_roughness: Image = Image.create_empty(size, size * layers.size(), false, Image.FORMAT_RGBA8)
	for i: int in layers.size():
		var asset: String = SOURCES.get(layers[i], "")
		if asset.is_empty():
			push_error("Keine Quelle für Bodenschicht «%s» – in SOURCES eintragen." % layers[i])
			quit(1)
			return
		var prefix: String = source_dir.path_join(asset).path_join(asset + "_1K-JPG_")
		var color: Image = _load(prefix + "Color.jpg", size)
		var height: Image = _load(prefix + "Displacement.jpg", size)
		var normal: Image = _load(prefix + "NormalGL.jpg", size)
		var roughness: Image = _load(prefix + "Roughness.jpg", size)
		if color == null or height == null or normal == null or roughness == null:
			quit(1)
			return
		albedo_height.blit_rect(_combine(color, height), Rect2i(0, 0, size, size), Vector2i(0, i * size))
		normal_roughness.blit_rect(_combine(normal, roughness), Rect2i(0, 0, size, size), Vector2i(0, i * size))
		print("Schicht %d: %s ← %s" % [i, layers[i], asset])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	albedo_height.save_webp(OUT_DIR.path_join("terrain_albedo_height.webp"), true, WEBP_QUALITY)
	normal_roughness.save_webp(OUT_DIR.path_join("terrain_normal_roughness.webp"), true, WEBP_QUALITY)
	print("Fertig: %d Schichten à %d px in %s" % [layers.size(), size, OUT_DIR])
	quit()


func _load(path: String, size: int) -> Image:
	var image: Image = Image.load_from_file(path)
	if image == null:
		push_error("Datei fehlt: " + path)
		return null
	image.convert(Image.FORMAT_RGBA8)
	if image.get_width() != size or image.get_height() != size:
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return image


# RGB aus «rgb», Alpha aus dem Rotkanal von «alpha» (Graustufenbild).
func _combine(rgb: Image, alpha: Image) -> Image:
	var result: Image = rgb.duplicate() as Image
	for y: int in result.get_height():
		for x: int in result.get_width():
			var pixel: Color = result.get_pixel(x, y)
			pixel.a = alpha.get_pixel(x, y).r
			result.set_pixel(x, y, pixel)
	return result
