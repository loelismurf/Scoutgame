# Verteilt die Gegenden (LandRegion) über die endlose Welt, damit es auch nach hundert Kilometern noch etwas Neues zu sehen gibt.
#
# Die Welt ist in Quadrate von rund 10 km geteilt (WildlandData.region_size). Jedes hat irgendwo in seinem Innern einen Mittelpunkt
# und eine Art; ein Ort gehört zum nächsten Mittelpunkt. Je sieben Quadrate nebeneinander sind alle verschieden: Wer geradeaus geht,
# kommt nach etwa 70 km durch jede Art einmal. An den Grenzen gehen Hügel und Wald auf ein, zwei Kilometern weich ineinander über.
#
# Damit das schnell geht, stehen die Werte nur alle 256 m fest (_node). Dazwischen wird gemischt (mix). Den Rechenkern in C++
# bekommt von NativeCore dieselben Punkte (nodes_around).
#
# Rund ums Tannental (WildlandData.regions_from) gelten überall die Grundwerte.
class_name LandRegions
extends RefCounted

## Abstand der Punkte, an denen die Werte feststehen.
const NODE: float = 256.0
## Diese Zahlen stehen an jedem Punkt: Höhe der Hügel, Anhebung, Schwelle für den Wald, Anteil der goldenen Felder.
const HILLS: int = 0
const LIFT: int = 1
const FOREST: int = 2
const FIELDS: int = 3
const VALUES: int = 4
## Vom Rand der Heimat bis die Gegend draussen ganz gilt.
const HOME_BLEND: float = 2000.0
## So weit vom Mittelpunkt des Quadrats darf der Mittelpunkt einer Gegend liegen (Anteil).
const JITTER: float = 0.3
## Die Grenzen verlaufen in Bögen: so weit und so langsam.
const WARP: float = 900.0
const WARP_SPEED: float = 0.6
## Bäume zweier Gegenden mischen sich an der Grenze auf diesem Streifen.
const TREE_BLEND: float = 500.0
## So viele Punkte bleiben höchstens im Gedächtnis.
const KEPT_NODES: int = 20_000
## Zähler im Fortschritt: so viele Gegenden hat jemand schon gesehen.
const COUNTER: String = "regions"
const ID_PREFIX: String = "gegend_"
const NO_CELL: Vector2i = Vector2i.MAX

var _config: WildlandData
var _world: WorldData
var _warp: LandNoise
var _home: PackedFloat64Array
var _lock: Mutex = Mutex.new()
var _nodes: Dictionary[Vector2i, PackedFloat64Array] = {}
var _squares: Dictionary[Vector2i, PackedFloat64Array] = {}


func _init(world: WorldData, config: WildlandData, warp: LandNoise) -> void:
	_world = world
	_config = config
	_warp = warp
	_home = [config.hill_amplitude, 0.0, config.forest_threshold, 0.0]


## Gilt an dieser Stelle der Welt noch das Land der Heimat?
func is_home(x: float, z: float) -> bool:
	return _config.regions.is_empty() or maxf(absf(x), absf(z)) < _config.regions_from + HOME_BLEND * 0.5


## Höhe der Hügel an dieser Stelle der Welt. noise: das langsame Rauschen dort (−1 bis 1). hill_amount, lift_amount: so viel (0–1)
## zählen Hügel und Anhebung; neben der Bahn wird beides kleiner.
func hills(x: float, z: float, noise: float, hill_amount: float = 1.0, lift_amount: float = 1.0) -> float:
	if _is_all_home(x, z):
		return noise * _home[HILLS] * hill_amount
	var square: PackedFloat64Array = _square(floori(x / NODE), floori(z / NODE))
	var along: float = x / NODE - floorf(x / NODE)
	var across: float = z / NODE - floorf(z / NODE)
	return noise * mix(square, along, across, HILLS) * hill_amount + mix(square, along, across, LIFT) * lift_amount


## Über diesem Wert des Waldrauschens wächst Wald.
func forest_threshold(x: float, z: float) -> float:
	return _value(x, z, FOREST)


## Anteil der goldenen Felder (0–1).
func golden_fields(x: float, z: float) -> float:
	return _value(x, z, FIELDS)


func _value(x: float, z: float, which: int) -> float:
	if _is_all_home(x, z):
		return _home[which]
	return mix(_square(floori(x / NODE), floori(z / NODE)), x / NODE - floorf(x / NODE), z / NODE - floorf(z / NODE), which)


# Abkürzung: So nahe am Tannental haben alle Punkte ringsum die Grundwerte.
func _is_all_home(x: float, z: float) -> bool:
	return maxf(absf(x), absf(z)) < _config.regions_from - NODE


## Mischt die Werte der vier Ecken (links oben, rechts oben, links unten, rechts unten). Genau so rechnet auch Land::region (land.cpp).
static func mix(square: PackedFloat64Array, along: float, across: float, which: int) -> float:
	var top: float = square[which] + (square[VALUES + which] - square[which]) * along
	var bottom: float = square[VALUES * 2 + which] + (square[VALUES * 3 + which] - square[VALUES * 2 + which]) * along
	return top + (bottom - top) * across


## Die Punkte in und um diese Fläche der Welt: [erster Punkt x, z, Anzahl x, z, dann die Werte Zeile für Zeile].
func nodes_around(from_x: float, from_z: float, to_x: float, to_z: float) -> PackedFloat64Array:
	var from := Vector2i(floori(from_x / NODE), floori(from_z / NODE))
	var to := Vector2i(floori(to_x / NODE), floori(to_z / NODE)) + Vector2i.ONE
	var result: PackedFloat64Array = [from.x, from.y, to.x - from.x + 1, to.y - from.y + 1]
	for z: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			result.append_array(_node(Vector2i(x, z)))
	return result


## Die Gegend an dieser Stelle (null = Heimat, rund ums Tannental).
func region_at(x: float, z: float) -> LandRegion:
	return region_in(cell_at(x, z)) if not is_home(x, z) else null


## Wächst in dieser ganzen Fläche der Welt dieselbe Mischung von Bäumen?
func has_same_trees(from_x: float, from_z: float, size: Vector2) -> bool:
	var first: LandRegion = region_at(from_x + size.x * 0.5, from_z + size.y * 0.5)
	for x: float in [from_x - TREE_BLEND, from_x + size.x + TREE_BLEND]:
		for z: float in [from_z - TREE_BLEND, from_z + size.y + TREE_BLEND]:
			if region_at(x, z) != first:
				return false
	return true


## Welche Bäume wachsen hier? «chance» (0–1) macht die Grenze unscharf. Leer = die Mischung aus dem Tannental.
func trees_at(x: float, z: float, chance: Vector2) -> Array[PackedScene]:
	var region: LandRegion = region_at(x + (chance.x - 0.5) * TREE_BLEND * 2.0, z + (chance.y - 0.5) * TREE_BLEND * 2.0)
	if region != null:
		return region.trees
	return []


## Das Quadrat, zu dessen Mittelpunkt diese Stelle gehört.
func cell_at(x: float, z: float) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var best_distance: float = INF
	for entry: Array in _cells_near(x, z):
		if entry[1] < best_distance:
			best = entry[0]
			best_distance = entry[1]
	return best


## Art der Gegend in diesem Quadrat.
func region_in(cell: Vector2i) -> LandRegion:
	var count: int = _config.regions.size()
	# Je count × count Quadrate haben eine eigene Reihenfolge der Arten. Darin sind Nachbarn immer verschieden.
	var block := Vector2i(floori(cell.x / float(count)), floori(cell.y / float(count)))
	var order: Array = range(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector4i(_config.seed, block.x, block.y, 71))
	for index: int in range(count - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var kept: int = order[index]
		order[index] = order[other]
		order[other] = kept
	return _config.regions[order[posmod(cell.x + 3 * cell.y, count)]]


## Was man entdeckt, wenn man zum ersten Mal in diese Gegend kommt (null = Heimat).
func discovery_at(x: float, z: float) -> DiscoveryData:
	return discovery_of(cell_at(x, z)) if not is_home(x, z) else null


func discovery_of(cell: Vector2i) -> DiscoveryData:
	var region: LandRegion = region_in(cell)
	var data := DiscoveryData.new()
	data.id = id_of(cell)
	data.display_name = name_of(cell)
	data.counter = COUNTER
	data.reward_xp = _config.region_xp
	data.description = "%s: %s" % [TranslationServer.translate(region.display_name), TranslationServer.translate(region.description)]
	return data


## Kennung für den Spielstand, z. B. «gegend_2_-1», und zurück (NO_CELL = keine Gegend).
static func id_of(cell: Vector2i) -> String:
	return "%s%d_%d" % [ID_PREFIX, cell.x, cell.y]


static func cell_of(id: String) -> Vector2i:
	var parts: PackedStringArray = id.trim_prefix(ID_PREFIX).split("_")
	if not id.begins_with(ID_PREFIX) or parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return NO_CELL
	return Vector2i(int(parts[0]), int(parts[1]))


## Mittelpunkt der Gegend in der Welt (für die Schrift auf der Karte).
func middle_of(cell: Vector2i) -> WorldPosition:
	var middle: PackedFloat64Array = _middle(cell)
	return WorldPosition.new(middle[0], 0.0, middle[1])


## Eigenname der Gegend in diesem Quadrat, z. B. «Blauweiher».
func name_of(cell: Vector2i) -> String:
	var region: LandRegion = region_in(cell)
	if region.name_starts.is_empty() or region.name_ends.is_empty():
		return region.display_name
	var pick: int = posmod(hash(Vector4i(_config.seed, cell.x, cell.y, 72)), region.name_starts.size() * region.name_ends.size())
	return region.name_starts[pick % region.name_starts.size()] + region.name_ends[pick / region.name_starts.size()]


# Die vier Ecken um eine Stelle, hintereinander.
func _square(x: int, z: int) -> PackedFloat64Array:
	var key := Vector2i(x, z)
	_lock.lock()
	var square: PackedFloat64Array = _squares.get(key, PackedFloat64Array())
	if square.is_empty():
		if _squares.size() > KEPT_NODES:
			_squares.clear()
			_nodes.clear()
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			square.append_array(_node(key + corner))
		_squares[key] = square
	_lock.unlock()
	return square


func _node(key: Vector2i) -> PackedFloat64Array:
	_lock.lock()
	if not _nodes.has(key):
		_nodes[key] = _plan_node(key.x * NODE, key.y * NODE)
	var node: PackedFloat64Array = _nodes[key]
	_lock.unlock()
	return node


# Je näher ein Mittelpunkt, desto mehr zählt seine Gegend. Weiter weg als «region_blend» hinter dem nächsten zählt keiner mehr.
func _plan_node(x: float, z: float) -> PackedFloat64Array:
	var outside: float = smoothstep(_config.regions_from, _config.regions_from + HOME_BLEND, maxf(absf(x), absf(z)))
	if outside <= 0.0 or _config.regions.is_empty():
		return _home
	var cells: Array[Array] = _cells_near(x, z)
	var nearest: float = INF
	for entry: Array in cells:
		nearest = minf(nearest, entry[1])
	var total: float = 0.0
	var sums: PackedFloat64Array = [0.0, 0.0, 0.0, 0.0]
	var ground: float = _world.base_height + TerrainSampler.ramp_height(_world, x, z)
	for entry: Array in cells:
		var weight: float = 1.0 - smoothstep(0.0, _config.region_blend, entry[1] - nearest)
		if weight > 0.0:
			var region: LandRegion = region_in(entry[0])
			total += weight
			sums[HILLS] += region.hill_amplitude * weight
			sums[LIFT] += (region.ground_height - ground) * weight
			sums[FOREST] += region.forest_threshold * weight
			sums[FIELDS] += region.golden_fields * weight
	var node: PackedFloat64Array = []
	for index: int in VALUES:
		node.append(lerpf(_home[index], sums[index] / total, outside))
	return node


# Die neun Quadrate ringsum mit dem Abstand zu ihrem Mittelpunkt: [[Quadrat, Meter], …]
func _cells_near(x: float, z: float) -> Array[Array]:
	if _warp != null:
		var from: Vector2 = Vector2(_warp.at(x * WARP_SPEED + 9000.0, z * WARP_SPEED), _warp.at(x * WARP_SPEED, z * WARP_SPEED - 7000.0)) * WARP
		x += from.x
		z += from.y
	var size: float = _config.region_size
	var here := Vector2i(floori(x / size), floori(z / size))
	var result: Array[Array] = []
	for down: int in range(-1, 2):
		for right: int in range(-1, 2):
			var cell: Vector2i = here + Vector2i(right, down)
			var middle: PackedFloat64Array = _middle(cell)
			result.append([cell, sqrt((x - middle[0]) * (x - middle[0]) + (z - middle[1]) * (z - middle[1]))])
	return result


func _middle(cell: Vector2i) -> PackedFloat64Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector4i(_config.seed, cell.x, cell.y, 70))
	return [(cell.x + 0.5 + rng.randf_range(-JITTER, JITTER)) * _config.region_size, (cell.y + 0.5 + rng.randf_range(-JITTER, JITTER)) * _config.region_size]
