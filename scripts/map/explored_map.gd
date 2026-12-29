# Was von der Welt schon entdeckt ist: ein Bit pro Feld von 32 m. Der Rest liegt auf der Karte im Nebel.
#
# Die Felder sind in Blöcke von 32 × 32 zusammengefasst (rund 1 km, 128 Bytes). Gespeichert werden nur Blöcke, in denen schon
# jemand war. Gezählt werden sie ab der Mitte des Tannentals; wer hier fragt, meint Stellen der Szene (siehe WorldPosition).
# Jede Person hat eine solche Karte (PlayerState.explored), jeder Verein auch (Department.explored).
class_name ExploredMap
extends RefCounted

const CELL: float = 32.0
const CHUNK: int = 32
const CHUNK_METERS: float = CELL * CHUNK
const CHUNK_BYTES: int = CHUNK * CHUNK / 8
## So lang ist ein Block als Text (Base64).
const TEXT_LENGTH: int = (CHUNK_BYTES + 2) / 3 * 4

## Wächst mit jeder Änderung. Wer etwas daraus zeichnet, merkt so, dass das Bild alt ist.
var version: int = 0

var _chunks: Dictionary[Vector2i, PackedByteArray] = {}
var _chunk_versions: Dictionary[Vector2i, int] = {}


static func cell_of(place: Vector2) -> Vector2i:
	return Vector2i(floori((place.x + WorldPosition.origin.x) / CELL), floori((place.y + WorldPosition.origin.y) / CELL))


## Fläche eines Felds in der Szene.
static func rect_of(cell: Vector2i, cells: Vector2i = Vector2i.ONE) -> Rect2:
	return Rect2(cell.x * CELL - WorldPosition.origin.x, cell.y * CELL - WorldPosition.origin.y, cells.x * CELL, cells.y * CELL)


# Das erste Feld, das nicht mehr zu einer Fläche gehört, die hier endet.
static func _end_cell_of(place: Vector2) -> Vector2i:
	return Vector2i(ceili((place.x + WorldPosition.origin.x) / CELL), ceili((place.y + WorldPosition.origin.y) / CELL))


## Deckt einen Kreis auf. true = etwas davon war neu.
func mark(place: Vector2, radius: float) -> bool:
	var before: int = version
	var from: Vector2i = cell_of(place - Vector2.ONE * radius)
	var to: Vector2i = cell_of(place + Vector2.ONE * radius)
	for z: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			if rect_of(Vector2i(x, z)).get_center().distance_to(place) <= radius:
				_set_cell(Vector2i(x, z))
	return version != before


## Deckt ein Rechteck auf. true = etwas davon war neu.
func mark_rect(rect: Rect2) -> bool:
	var before: int = version
	var from: Vector2i = cell_of(rect.position)
	var to: Vector2i = _end_cell_of(rect.end)
	for z: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			_set_cell(Vector2i(x, z))
	return version != before


## Ist diese Stelle (x, z in Metern) entdeckt?
func knows(place: Vector2) -> bool:
	return has_cell(cell_of(place))


## Ist irgendetwas in diesem Rechteck entdeckt?
func knows_any(rect: Rect2) -> bool:
	var from: Vector2i = cell_of(rect.position)
	var to: Vector2i = _end_cell_of(rect.end)
	if maxi(to.x - from.x, to.y - from.y) >= CHUNK:  # grosse Flächen: ein angefangener Block genügt
		for z: int in range(floori(float(from.y) / CHUNK), ceili(float(to.y) / CHUNK)):
			for x: int in range(floori(float(from.x) / CHUNK), ceili(float(to.x) / CHUNK)):
				if _chunks.has(Vector2i(x, z)):
					return true
		return false
	for z: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			if has_cell(Vector2i(x, z)):
				return true
	return false


func has_cell(cell: Vector2i) -> bool:
	var chunk: Vector2i = _chunk_of(cell)
	if not _chunks.has(chunk):
		return false
	var index: int = _index_in(cell, chunk)
	return _chunks[chunk][index >> 3] & (1 << (index & 7)) != 0


func is_empty() -> bool:
	return _chunks.is_empty()


## Alle Blöcke (CHUNK_METERS), in denen schon etwas entdeckt ist.
func known_blocks() -> Array[Vector2i]:
	return _chunks.keys()


## Zahl der entdeckten Felder.
func count() -> int:
	var result: int = 0
	for bits: PackedByteArray in _chunks.values():
		for value: int in bits:
			while value != 0:
				result += value & 1
				value >>= 1
	return result


## Übernimmt alles, was die andere Karte kennt. true = etwas davon war neu.
func merge(other: ExploredMap) -> bool:
	var before: int = version
	for chunk: Vector2i in other._chunks:
		var added: PackedByteArray = other._chunks[chunk]
		var bits: PackedByteArray = _bits_of(chunk)
		var is_new: bool = false
		for index: int in CHUNK_BYTES:
			var value: int = bits[index] | added[index]
			is_new = is_new or value != bits[index]
			bits[index] = value
		if is_new:
			_store(chunk, bits)
	return version != before


## Stand eines Blocks (0 = noch nie jemand da). Ändert er sich, ist ein Bild davon alt.
func chunk_version(chunk: Vector2i) -> int:
	return _chunk_versions.get(chunk, 0)


## Nebel als Bild: ein Bildpunkt pro Feld ab «from», deckend, wo noch niemand war. Weich wird er beim Vergrössern (Texturfilter).
func fog_image(from: Vector2i, size: Vector2i) -> Image:
	var pixels := PackedByteArray()
	pixels.resize(size.x * size.y * 2)
	pixels.fill(255)
	for z: int in size.y:
		for x: int in size.x:
			if has_cell(from + Vector2i(x, z)):
				pixels[(z * size.x + x) * 2 + 1] = 0
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_LA8, pixels)


func to_dict() -> Dictionary:
	var result: Dictionary = {}
	for chunk: Vector2i in _chunks:
		result["%d,%d" % [chunk.x, chunk.y]] = Marshalls.raw_to_base64(_chunks[chunk])
	return result


## Ersetzt den Inhalt. Unbrauchbare Einträge werden übergangen.
func load_from_dict(data: Variant) -> void:
	_chunks.clear()
	_chunk_versions.clear()
	version += 1
	if not data is Dictionary:
		return
	for key: Variant in data:
		var parts: PackedStringArray = String(key).split(",")
		var is_block: bool = data[key] is String and String(data[key]).length() == TEXT_LENGTH
		var bits: PackedByteArray = Marshalls.base64_to_raw(data[key]) if is_block else PackedByteArray()
		if parts.size() == 2 and bits.size() == CHUNK_BYTES:
			_store(Vector2i(int(parts[0]), int(parts[1])), bits)


func _set_cell(cell: Vector2i) -> void:
	if has_cell(cell):
		return
	var chunk: Vector2i = _chunk_of(cell)
	var bits: PackedByteArray = _bits_of(chunk)
	var index: int = _index_in(cell, chunk)
	bits[index >> 3] = bits[index >> 3] | (1 << (index & 7))
	_store(chunk, bits)


func _store(chunk: Vector2i, bits: PackedByteArray) -> void:
	version += 1
	_chunks[chunk] = bits
	_chunk_versions[chunk] = version


func _bits_of(chunk: Vector2i) -> PackedByteArray:
	if _chunks.has(chunk):
		return _chunks[chunk].duplicate()
	var bits := PackedByteArray()
	bits.resize(CHUNK_BYTES)
	return bits


static func _chunk_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))


static func _index_in(cell: Vector2i, chunk: Vector2i) -> int:
	return (cell.y - chunk.y * CHUNK) * CHUNK + cell.x - chunk.x * CHUNK
