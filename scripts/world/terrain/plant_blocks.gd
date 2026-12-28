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
const DRAWINGS_PER_FRAME: int = 40

var streamer: WorldStreamer

var _results: Dictionary[Vector2i, Dictionary] = {}  # Zone → Ergebnis von ZoneBuilder.build
var _blocks: Dictionary[Vector2i, Node3D] = {}
var _missing: Array[Vector2i] = []  # fehlende Blöcke, der nächste zuletzt
var _started: Dictionary[Vector2i, PackedStringArray] = {}  # begonnene Blöcke → Schlüssel, die noch fehlen
var _last_check: Vector2 = Vector2.INF


func set_zone(zone: Vector2i, result: Dictionary) -> void:
	remove_zone(zone)
	_results[zone] = result
	_last_check = Vector2.INF


func remove_zone(zone: Vector2i) -> void:
	if not _results.has(zone):
		return
	for place: Vector2i in _results[zone].plants:
		_free_block(_first_block(zone) + place)
	_results.erase(zone)
	_last_check = Vector2.INF


## Alles wegräumen; in den nächsten Bildern entsteht es neu (andere Sichtweite).
func clear() -> void:
	for block: Vector2i in _blocks.keys():
		_free_block(block)
	_last_check = Vector2.INF


## Beim nächsten Bild neu schauen, welche Blöcke nah genug sind.
func look_again() -> void:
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
	while made < DRAWINGS_PER_FRAME and not (_started.is_empty() and _missing.is_empty()):
		if _started.is_empty():
			_start_block(_missing.pop_back())
		made += _add_drawings(_started.keys()[0])


func _check_blocks(here: Vector2) -> void:
	var size: float = streamer.plant_block
	var sight: float = streamer.small_plant_sight()
	var middle := Vector2(size, size) * 0.5
	for block: Vector2i in _blocks.keys():
		if here.distance_to(_corner_of(block) + middle) > sight + size + MARGIN:
			_free_block(block)
	_missing.clear()
	var distances: Dictionary[Vector2i, float] = {}
	var there := Vector3(here.x, 0.0, here.y)
	var x_world: float = WorldPosition.of(there).x
	var z_world: float = WorldPosition.of(there).z
	for x: int in range(floori((x_world - sight) / size), floori((x_world + sight) / size) + 1):
		for z: int in range(floori((z_world - sight) / size), floori((z_world + sight) / size) + 1):
			var block := Vector2i(x, z)
			var away: float = here.distance_to(_corner_of(block) + middle)
			if away <= sight + size and not _blocks.has(block) and not _keys_of(block).is_empty():
				distances[block] = away
				_missing.append(block)
	_missing.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return distances[a] > distances[b])


# Blöcke sind ab der Mitte der Welt durchgezählt; darum behalten sie ihre Nummer, wenn die Szene mit der Figur mitrückt.
func _zone_of(block: Vector2i) -> Vector2i:
	return streamer.world_data.zone_of((block.x + 0.5) * streamer.plant_block, (block.y + 0.5) * streamer.plant_block)


# Nummer des ersten Blocks einer Zone.
func _first_block(zone: Vector2i) -> Vector2i:
	return Vector2i((streamer.world_data.zone_rect(zone).position / streamer.plant_block).round())


# Ecke eines Blocks in der Szene.
func _corner_of(block: Vector2i) -> Vector2:
	return Vector2(block.x * streamer.plant_block - WorldPosition.origin.x, block.y * streamer.plant_block - WorldPosition.origin.y)


# Schlüssel in result.scatter, die zu diesem Block gehören.
func _keys_of(block: Vector2i) -> PackedStringArray:
	var zone: Vector2i = _zone_of(block)
	var result: Dictionary = _results.get(zone, {})
	return result.plants.get(block - _first_block(zone), PackedStringArray()) if not result.is_empty() else PackedStringArray()


func _start_block(block: Vector2i) -> void:
	var root := Node3D.new()
	root.physics_interpolation_mode = WorldStreamer.STILL
	root.position = streamer.corner_of(_zone_of(block))
	add_child(root)
	_blocks[block] = root
	_started[block] = _keys_of(block).duplicate()


# Die nächste Pflanzensorte eines begonnenen Blocks. Gibt die Zahl der neuen Zeichnungen zurück.
func _add_drawings(block: Vector2i) -> int:
	var keys: PackedStringArray = _started[block]
	if keys.is_empty():
		_started.erase(block)
		return 0
	var made: int = streamer.add_drawings(_blocks[block], _results[_zone_of(block)], keys[keys.size() - 1]).size()
	keys.remove_at(keys.size() - 1)
	_started[block] = keys
	return made


func _free_block(block: Vector2i) -> void:
	if _blocks.has(block):
		_blocks[block].queue_free()
		_blocks.erase(block)
		_started.erase(block)
