# Gras, Farn und Blumen (ScatterLayer.is_small_plant) rund um die Kamera, in kleinen Blöcken.
#
# Man sieht sie nur rund 100 m weit. Darum stehen sie nicht mit der ganzen Zone da, sondern werden blockweise aufgestellt,
# wenn die Kamera näher kommt, und dahinter wieder weggeräumt. Wo was wächst, hat ZoneBuilder schon gerechnet; hier entstehen
# nur die Zeichnungen (WorldStreamer.add_drawings). Pro Bild kommen wenige dazu, damit nichts ruckelt.
class_name PlantBlocks
extends Node3D

## Nach so vielen Metern Weg wird geprüft, welche Blöcke nah genug sind.
const CHECK_STEP: float = 4.0
## So viel weiter weg als die Sichtweite darf ein Block sein, bevor er verschwindet (verhindert Hin und Her).
const MARGIN: float = 16.0
## So viele Zeichnungen entstehen höchstens pro Bild.
const DRAWINGS_PER_FRAME: int = 60

var streamer: WorldStreamer

var _results: Dictionary[Vector2i, Dictionary] = {}  # Zone → Ergebnis von ZoneBuilder.build
var _blocks: Dictionary[Vector2i, Node3D] = {}
var _missing: Array[Vector2i] = []  # fehlende Blöcke, der nächste zuletzt
var _last_check: Vector2 = Vector2.INF


func set_zone(zone: Vector2i, result: Dictionary) -> void:
	remove_zone(zone)
	_results[zone] = result
	_last_check = Vector2.INF


func remove_zone(zone: Vector2i) -> void:
	if not _results.has(zone):
		return
	for block: Vector2i in _results[zone].plants:
		_free_block(block)
	_results.erase(zone)
	_last_check = Vector2.INF


## Alles wegräumen; in den nächsten Bildern entsteht es neu (andere Sichtweite).
func clear() -> void:
	for block: Vector2i in _blocks.keys():
		_free_block(block)
	_last_check = Vector2.INF


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var here := Vector2(camera.global_position.x, camera.global_position.z)
	if here.distance_squared_to(_last_check) > CHECK_STEP * CHECK_STEP:
		_last_check = here
		_check_blocks(here)
	var made: int = 0
	while not _missing.is_empty() and made < DRAWINGS_PER_FRAME:
		made += _add_block(_missing.pop_back())


func _check_blocks(here: Vector2) -> void:
	var size: float = streamer.plant_block
	var sight: float = streamer.small_plant_sight()
	var middle := Vector2(size, size) * 0.5
	for block: Vector2i in _blocks.keys():
		if here.distance_to(Vector2(block) * size + middle) > sight + size + MARGIN:
			_free_block(block)
	_missing.clear()
	var distances: Dictionary[Vector2i, float] = {}
	var first := Vector2i(((here - Vector2.ONE * sight) / size).floor())
	var last := Vector2i(((here + Vector2.ONE * sight) / size).floor())
	for x: int in range(first.x, last.x + 1):
		for z: int in range(first.y, last.y + 1):
			var block := Vector2i(x, z)
			var away: float = here.distance_to(Vector2(block) * size + middle)
			if away <= sight + size and not _blocks.has(block) and not _keys_of(block).is_empty():
				distances[block] = away
				_missing.append(block)
	_missing.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return distances[a] > distances[b])


func _zone_of(block: Vector2i) -> Vector2i:
	var middle: Vector2 = (Vector2(block) + Vector2(0.5, 0.5)) * streamer.plant_block
	return streamer.world_data.zone_of(Vector3(middle.x, 0.0, middle.y))


# Schlüssel in result.scatter, die zu diesem Block gehören.
func _keys_of(block: Vector2i) -> PackedStringArray:
	var result: Dictionary = _results.get(_zone_of(block), {})
	return result.plants.get(block, PackedStringArray()) if not result.is_empty() else PackedStringArray()


func _add_block(block: Vector2i) -> int:
	var root := Node3D.new()
	var result: Dictionary = _results[_zone_of(block)]
	for key: String in _keys_of(block):
		streamer.add_drawings(root, result, key)
	add_child(root)
	_blocks[block] = root
	return root.get_child_count()


func _free_block(block: Vector2i) -> void:
	if _blocks.has(block):
		_blocks[block].queue_free()
		_blocks.erase(block)
