# Misst, wie hell jedes färbbare Kleidungsstück gemalt ist, und schreibt den Wert in seine Datei (GarmentData.dye_tone).
# Nötig nach Änderungen an player_clothes.png oder an den Hosen und Röcken im Modell.
#
#   <godot> --headless --path . --script res://tools/looks/measure_dye_tones.gd
extends SceneTree

const FOLDER: String = "res://data/looks/garments/"
const MODEL: String = "res://assets/models/characters/player.glb"
const TEXTURE: String = "res://assets/textures/models/player_clothes.png"


func _init() -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(TEXTURE))
	var model: Node = (load(MODEL) as PackedScene).instantiate()
	for file: String in DirAccess.get_files_at(FOLDER):
		var text: String = FileAccess.get_file_as_string(FOLDER + file)
		if not text.contains("dye = \"cloth\""):
			continue
		var mesh := model.find_child(file.get_basename(), true, false) as MeshInstance3D
		var tone: float = _tone(mesh.mesh, image)
		var lines: PackedStringArray = []
		for line: String in text.strip_edges().split("\n"):
			if not line.begins_with("dye_tone"):
				lines.append(line)
		lines.append("dye_tone = %.3f" % tone)
		var target := FileAccess.open(FOLDER + file, FileAccess.WRITE)
		target.store_string("\n".join(lines) + "\n")
		print("%s: %.3f" % [file.get_basename(), tone])
	model.free()
	quit()


# Mittlere Helligkeit (linear) über die Dreiecke, nach ihrer Fläche gewichtet.
func _tone(mesh: Mesh, image: Image) -> float:
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var sum: float = 0.0
	var total: float = 0.0
	for index: int in range(0, corners.size(), 3):
		var a: int = corners[index]
		var b: int = corners[index + 1]
		var c: int = corners[index + 2]
		var area: float = (points[b] - points[a]).cross(points[c] - points[a]).length()
		var uv: Vector2 = ((uvs[a] + uvs[b] + uvs[c]) / 3.0).clampf(0.0, 0.9999)
		sum += image.get_pixel(int(uv.x * image.get_width()), int(uv.y * image.get_height())).srgb_to_linear().get_luminance() * area
		total += area
	return clampf(sum / maxf(total, 0.000001), 0.01, 1.0)
