# Lädt die von Godot importierten Bilder (.ctex) kleiner oder gar nicht (LaunchMode).
#
# In einer .ctex-Datei liegt ein Bild in allen Grössen hintereinander, die grösste zuerst. Wer die grösste überspringt, liest und
# belegt nur einen Viertel. Am Bild wird nichts gerechnet, darum geht es sogar schneller als das volle Bild.
# Was sich nicht verkleinern lässt (Symbole ohne Stufen, kleine Bilder, andere Formate), lädt Godot wie sonst auch.
class_name SmallTextureLoader
extends ResourceFormatLoader

## Kleiner als das wird keine Kante, Symbole und Oberflächen bleiben lesbar.
const SMALLEST_EDGE: int = 512
const MAGIC: String = "GST2"
## Aufbau der Datei: Kennung, Version, Breite, Höhe, Angaben, Grenze, drei leere Felder, dann Art, Breite, Höhe, Stufen, Format.
const SIZE_AT: int = 8
const KIND_AT: int = 36
const LEVELS_AT: int = 44
## Art 0: Die Stufen stehen als rohe Bilddaten da (alles, was für die Grafikkarte gepackt ist).
const KIND_RAW: int = 0
## Bytes pro Block von 4 × 4 Bildpunkten in den üblichen Formaten (BPTC, ASTC, ETC2, S3TC).
const BLOCK_SIZES: Array[int] = [8, 16]

var _shrink: int
var _is_blank: bool


func _init(shrink: int = 0, is_blank: bool = false) -> void:
	_shrink = shrink
	_is_blank = is_blank


func _get_recognized_extensions() -> PackedStringArray:
	return ["ctex"]


func _handles_type(type: StringName) -> bool:
	return type == &"CompressedTexture2D" or type == &"Texture2D"


func _get_resource_type(path: String) -> String:
	return "CompressedTexture2D" if path.get_extension() == "ctex" else ""


func _load(path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_buffer(4).get_string_from_ascii() != MAGIC:
		return ERR_FILE_UNRECOGNIZED  # Godot versucht es dann selbst
	file.seek(SIZE_AT)
	var size := Vector2i(file.get_32(), file.get_32())
	if _is_blank:
		var blank := PlaceholderTexture2D.new()
		blank.size = size
		return blank
	file.seek(KIND_AT)
	if file.get_32() != KIND_RAW:
		return ERR_FILE_UNRECOGNIZED
	file.seek(LEVELS_AT)
	var levels: int = file.get_32()
	var format := file.get_32() as Image.Format
	var skipped: int = 0
	while skipped < mini(_shrink, levels) and maxi(size.x, size.y) >> (skipped + 1) >= SMALLEST_EDGE:
		skipped += 1
	var block: int = _block_size(size, levels, file.get_length() - file.get_position())
	# Nur ganze Blöcke, sonst passt die Reihe der übrigen Stufen nicht mehr.
	if skipped == 0 or not block in BLOCK_SIZES or size.x % (4 << skipped) != 0 or size.y % (4 << skipped) != 0:
		return ERR_FILE_UNRECOGNIZED
	for level: int in skipped:
		file.seek(file.get_position() + _blocks(size, level) * block)
	var rest: PackedByteArray = file.get_buffer(file.get_length() - file.get_position())
	return ImageTexture.create_from_image(Image.create_from_data(size.x >> skipped, size.y >> skipped, true, format, rest))


# Bytes pro Block, zurückgerechnet aus der Länge aller Stufen (0 = geht nicht auf).
static func _block_size(size: Vector2i, levels: int, bytes: int) -> int:
	var blocks: int = 0
	for level: int in levels + 1:
		blocks += _blocks(size, level)
	@warning_ignore("integer_division")
	return bytes / blocks if bytes % blocks == 0 else 0


static func _blocks(size: Vector2i, level: int) -> int:
	@warning_ignore("integer_division")
	return ((maxi(size.x >> level, 1) + 3) / 4) * ((maxi(size.y >> level, 1) + 3) / 4)
