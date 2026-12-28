# Rechnet aus WorldData die Geländehöhe, die Bodenschichten und Abstände zu Wegen – für jeden Punkt der Welt.
#
# Reine Rechnung ohne Szene und ohne Physik: funktioniert in Hintergrund-Threads (Zonen laden), auf einem
# Server ohne Grafik und im Test. Gleiche Daten → überall exakt gleiche Höhen.
class_name TerrainSampler
extends RefCounted

## Wege aus dieser Bodenschicht sind aus Erde.
const SOFT_PATH: StringName = &"weg"
## Wie weit (über die halbe Wegbreite hinaus) das Gelände neben einem Weg noch geglättet wird.
const PATH_CALM_DISTANCE: float = 3.0
## So weit neben dem Rand einer Schlucht bleibt der Boden ganz ohne Buckel (dort schliesst das Fels-Modell an) …
const GORGE_EDGE: float = 6.5
## … und ab hier ist er wieder normal uneben.
const GORGE_CALM_DISTANCE: float = 12.0
## Breite der Böschung eines Baches neben dem Wasser.
const BANK_WIDTH: float = 2.5

## So nah an einem Grundstück wächst kein Baum und kein Busch.
const LOT_CLEARANCE: float = 1.5

## Kantenlänge der Felder, in denen gemerkt wird, was dort liegt (Wege, Plätze, Hügel …).
const TILE_SIZE: float = 64.0
## So weit über den Feldrand hinaus wird geschaut (grösser als jeder abgefragte Abstand).
const TILE_MARGIN: float = 40.0


# Ein Weg, Bach oder eine Strasse, fertig zum Rechnen.
class Line:
	var points: PackedVector2Array
	var width: float
	var is_water: bool
	var depth: float
	var flattens: bool
	var is_soft: bool  # Erdweg, auf dem Spuren bleiben
	var bounds: Rect2


class Gorge:
	var source: TerrainGorge
	var points: PackedVector2Array
	var bounds: Rect2


# Was in der Nähe eines Punktes liegt. Damit muss eine Höhenrechnung nicht alle Wege und Plätze der Welt durchgehen.
class Tile:
	var paths: Array[Line] = []
	var gorges: Array[Gorge] = []
	var hills: Array[TerrainHill] = []
	var pads: Array[TerrainPad] = []
	var meadows: Array[TerrainMeadow] = []
	var keep_clear: Array[Vector3] = []
	var lots: Array[TerrainLot] = []


# Der nächste Weg oder Bach bei einem Punkt. Wer viele Punkte rechnet, benutzt immer dasselbe Objekt: Eine neue Liste pro
# Antwort wäre langsam, und Hintergrund-Threads warten beim Anlegen aufeinander.
class NearestPath:
	var edge: float = INF  # Abstand vom Rand (0 = auf dem Weg)
	var is_water: bool = false

	func look(paths: Array[Line], x: float, z: float, max_distance: float) -> void:
		edge = INF
		is_water = false
		var here := Vector2(x, z)
		for path: Line in paths:
			if not path.bounds.grow(max_distance).has_point(here):
				continue
			var distance: float = TerrainSampler._distance_to(path, x, z) - path.width * 0.5
			if distance < edge:
				edge = distance
				is_water = path.is_water


var data: WorldData
## Punkte (x, z, Radius), an denen nichts gestreut wird (Sammelstellen, Figuren …). Vor dem Laden setzen.
var keep_clear: Array[Vector3] = []:
	set(value):
		keep_clear = value
		_lock.lock()
		_tiles.clear()
		_lock.unlock()
## Grundstücke der Spieler: Kennung → TerrainLot. Nur mit set_lots ändern.
var lots: Dictionary[String, TerrainLot] = {}
## Dörfer, Strassen und Seen im offenen Land (null = Welt ohne offenes Land).
var planner: WildPlanner = null

var _paths: Array[Line] = []
var _gorges: Array[Gorge] = []
var _wild_paths: Dictionary[TerrainPath, Line] = {}
# Nummern der Bodenschichten (−1 = gibt es nicht).
var _ground: int = -1
var _forest_floor: int = -1
var _high_ground: int = -1
var _steep: int = -1
var _snow: int = -1
var _shore: int = -1
var _forest: ScatterLayer = null
var _wild: WildlandData = null
var _core: float = 512.0
var _tiles: Dictionary[Vector2i, Tile] = {}
var _lock: Mutex = Mutex.new()


func _init(world: WorldData, wild_planner: WildPlanner = null) -> void:
	data = world
	_core = data.size * 0.5
	_ground = data.ground_layer_index(data.ground_swatch)
	_forest_floor = data.ground_layer_index(data.forest_floor_swatch)
	_high_ground = data.ground_layer_index(data.high_ground_swatch)
	_steep = data.ground_layer_index(data.steep_swatch)
	_snow = data.ground_layer_index(data.snow_swatch)
	_shore = data.ground_layer_index(data.shore_swatch)
	for path: TerrainPath in data.paths:
		_paths.append(_prepare_path(path))
	for gorge: TerrainGorge in data.gorges:
		_gorges.append(_prepare_gorge(gorge))
	for layer: ScatterLayer in data.scatter_layers:
		if layer.name == data.forest_layer_name:
			_forest = layer
	if data.wildland != null and data.wildland.zones > 0:
		planner = wild_planner if wild_planner != null else WildPlanner.new(data)
		_wild = planner.config


## Eigene Kopie für einen Hintergrund-Thread: gleiche Ergebnisse, aber die Threads warten nicht aufeinander.
func for_thread() -> TerrainSampler:
	var copy := TerrainSampler.new(data, planner)
	copy.keep_clear = keep_clear
	copy.lots = lots.duplicate()
	return copy


## Neuer Stand der Grundstücke.
func set_lots(value: Dictionary[String, TerrainLot]) -> void:
	lots = value
	_lock.lock()
	_tiles.clear()
	_wild_paths.clear()
	_lock.unlock()


## Alle Grundstücke, die diese Fläche verändern.
func lots_in(rect: Rect2) -> Array[TerrainLot]:
	var result: Array[TerrainLot] = []
	for lot: TerrainLot in lots.values():
		if lot.area().intersects(rect):
			result.append(lot)
	return result


## Das Grundstück an diesem Punkt (oder null).
func lot_at(x: float, z: float) -> TerrainLot:
	for lot: TerrainLot in _tile(x, z).lots:
		if lot.rect.has_point(Vector2(x, z)):
			return lot
	return null


## Alle Wege, Strassen und Bäche, die diese Fläche berühren.
func paths_in(rect: Rect2) -> Array[TerrainPath]:
	var result: Array[TerrainPath] = []
	for index: int in _paths.size():
		if _paths[index].bounds.intersects(rect):
			result.append(data.paths[index])
	if planner != null and not _core_rect().encloses(rect):
		for path: TerrainPath in planner.features_in(rect).paths:
			result.append(path)
	for lot: TerrainLot in lots.values():
		if lot.path != null and WildPlanner._bounds(lot.path.points).grow(lot.path.width).intersects(rect):
			result.append(lot.path)
	return result


## Alle Seen, die diese Fläche berühren.
func lakes_in(rect: Rect2) -> Array[TerrainHill]:
	var result: Array[TerrainHill] = []
	for hill: TerrainHill in data.hills:
		if hill.has_water and WildPlanner._touches(rect, hill.center, hill.radius):
			result.append(hill)
	if planner != null and not _core_rect().encloses(rect):
		for lake: TerrainHill in planner.features_in(rect).lakes:
			result.append(lake)
	return result


## Alle ebenen Flächen (Plätze, Häuser, Dörfer), die diese Fläche berühren.
func pads_in(rect: Rect2) -> Array[TerrainPad]:
	var result: Array[TerrainPad] = []
	for pad: TerrainPad in data.pads:
		if WildPlanner._touches(rect, pad.center, pad.radius):
			result.append(pad)
	if planner != null and not _core_rect().encloses(rect):
		for pad: TerrainPad in planner.features_in(rect).pads:
			result.append(pad)
	return result


## Liegt der Punkt im offenen Land ausserhalb des Tannentals?
func is_wild(x: float, z: float) -> bool:
	return maxf(absf(x), absf(z)) >= _core


func _core_rect() -> Rect2:
	return Rect2(-_core, -_core, _core * 2.0, _core * 2.0)


## In welchem Feld liegt der Punkt? Wer viele Punkte der Reihe nach rechnet, holt sich das Feld nur, wenn es wechselt (tile_for).
static func tile_key(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / TILE_SIZE), floori(z / TILE_SIZE))


# Was rund um den Punkt liegt.
func _tile(x: float, z: float) -> Tile:
	return tile_for(tile_key(x, z))


## Was in und um ein Feld liegt. Wird beim ersten Mal zusammengesucht und dann behalten.
func tile_for(key: Vector2i) -> Tile:
	_lock.lock()
	var tile: Tile = _tiles.get(key)
	_lock.unlock()
	if tile == null:
		tile = _build_tile(key)
		_lock.lock()
		_tiles[key] = tile
		_lock.unlock()
	return tile


func _build_tile(key: Vector2i) -> Tile:
	var tile := Tile.new()
	var rect: Rect2 = Rect2(Vector2(key) * TILE_SIZE, Vector2.ONE * TILE_SIZE).grow(TILE_MARGIN)
	for path: Line in _paths:
		if path.bounds.intersects(rect):
			tile.paths.append(path)
	for gorge: Gorge in _gorges:
		if gorge.bounds.intersects(rect):
			tile.gorges.append(gorge)
	for hill: TerrainHill in data.hills:
		if WildPlanner._touches(rect, hill.center, hill.radius):
			tile.hills.append(hill)
	for pad: TerrainPad in data.pads:
		if WildPlanner._touches(rect, pad.center, pad.radius + pad.falloff):
			tile.pads.append(pad)
	for meadow: TerrainMeadow in data.meadows:
		if WildPlanner._touches(rect, meadow.center, meadow.extent.length() * 1.5):
			tile.meadows.append(meadow)
	for spot: Vector3 in keep_clear:
		if WildPlanner._touches(rect, Vector2(spot.x, spot.y), spot.z):
			tile.keep_clear.append(spot)
	if planner != null and not _core_rect().encloses(rect):
		var features: Dictionary = planner.features_in(rect)
		tile.pads.append_array(features.pads)
		tile.hills.append_array(features.lakes)
		for path: TerrainPath in features.paths:
			_lock.lock()
			if not _wild_paths.has(path):
				_wild_paths[path] = _prepare_path(path)
			tile.paths.append(_wild_paths[path])
			_lock.unlock()
	for lot: TerrainLot in lots.values():
		if not lot.area().intersects(rect):
			continue
		tile.lots.append(lot)
		if lot.path != null:
			tile.paths.append(_prepare_path(lot.path))
	return tile


## Steht hier ein Spielobjekt, um das herum nichts wachsen soll?
func is_kept_clear_in(tile: Tile, x: float, z: float) -> bool:
	for spot: Vector3 in tile.keep_clear:
		if Vector2(x, z).distance_to(Vector2(spot.x, spot.y)) < spot.z:
			return true
	for lot: TerrainLot in tile.lots:
		if lot.distance_to(x, z) < LOT_CLEARANCE:
			return true
	return false


## Bleiben hier Fussspuren? Erdwege, Waldboden, Ufer und Schnee; nicht Gras, Kies, Pflaster und Fels.
func is_soft_ground(x: float, z: float, height: float) -> bool:
	if is_paved(x, z):
		return false
	for path: Line in _tile(x, z).paths:
		if not path.is_water and path.bounds.has_point(Vector2(x, z)) and _distance_to(path, x, z) < path.width * 0.5:
			return path.is_soft
	return height > data.snow_height or forest_amount(x, z) > 0.6 or shore_amount(x, z, height) > 0.6


## Höhe des Bodens an (x, z).
func height_at(x: float, z: float) -> float:
	return height_in(_tile(x, z), x, z)


## Wie height_at, wenn das Feld schon bekannt ist. Dieselbe Rechnung steht für ganze Zonen in native/src/land.cpp (Land::height).
func height_in(tile: Tile, x: float, z: float) -> float:
	var height: float = shape_height(data, x, z, tile.hills)
	if planner != null:
		height += planner.hills_at(x, z)
	var calm: float = 0.0
	for path: Line in tile.paths:
		if not path.bounds.has_point(Vector2(x, z)):
			continue
		var distance: float = _distance_to(path, x, z)
		var half: float = path.width * 0.5
		if path.flattens:
			calm = maxf(calm, 1.0 - smoothstep(half, half + PATH_CALM_DISTANCE, distance))
		if path.is_water:
			height -= path.depth * (1.0 - smoothstep(half * 0.5, half + BANK_WIDTH, distance))
	for gorge: Gorge in tile.gorges:
		if not gorge.bounds.has_point(Vector2(x, z)):
			continue
		var nearest: Vector2 = _nearest_on_line(gorge.points, x, z)
		var source: TerrainGorge = gorge.source
		calm = maxf(calm, 1.0 - smoothstep(source.rim_half_width + GORGE_EDGE, source.rim_half_width + GORGE_CALM_DISTANCE, nearest.x))
		height -= lerpf(source.depth_start, source.depth_end, nearest.y) \
			* (1.0 - smoothstep(source.floor_half_width, source.rim_half_width, nearest.x))
	if data.noise != null:
		height += data.noise.get_noise_2d(x, z) * data.noise_amplitude * (1.0 - calm)
	if data.relief_noise != null:
		height += data.relief_noise.get_noise_2d(x, z) * data.relief_amplitude * (1.0 - calm)
	for pad: TerrainPad in tile.pads:
		var to_pad: float = Vector2(x, z).distance_to(pad.center)
		var weight: float = 1.0 - smoothstep(pad.radius, pad.radius + pad.falloff, to_pad)
		height = lerpf(height, pad.height, weight)
	for lot: TerrainLot in tile.lots:
		height = lerpf(height, lot.height, 1.0 - smoothstep(0.0, lot.falloff, lot.distance_to(x, z)))
	return height


## Steigung in Grad (0 = flach).
func slope_degrees_at(x: float, z: float) -> float:
	var dx: float = height_at(x + 0.5, z) - height_at(x - 0.5, z)
	var dz: float = height_at(x, z + 0.5) - height_at(x, z - 0.5)
	return rad_to_deg(atan(Vector2(dx, dz).length()))


## Abstand zum nächsten Weg oder Bach, gemessen vom Rand (0 = auf dem Weg). Zweiter Wert: ist es Wasser?
func path_clearance(x: float, z: float, max_distance: float = 30.0) -> Array:
	var nearest := NearestPath.new()
	nearest.look(_tile(x, z).paths, x, z, max_distance)
	return [nearest.edge, nearest.is_water]


## Nächster Punkt (x, z) eines Bachs in der Nähe; INF, wenn keiner da ist.
func nearest_stream(x: float, z: float) -> Vector2:
	var here: Vector2 = Vector2(x, z)
	var best: Vector2 = Vector2.INF
	for path: Line in _tile(x, z).paths:
		if not path.is_water:
			continue
		for i: int in path.points.size() - 1:
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(here, path.points[i], path.points[i + 1])
			if not best.is_finite() or here.distance_squared_to(closest) < here.distance_squared_to(best):
				best = closest
	return best


## Knirscht es hier unter den Schuhen? Kieswege, Strassen und Pflaster.
func is_hard_path(x: float, z: float) -> bool:
	if is_paved(x, z):
		return true
	for path: Line in _tile(x, z).paths:
		if not path.is_water and not path.is_soft and path.bounds.has_point(Vector2(x, z)) and _distance_to(path, x, z) < path.width * 0.5:
			return true
	return false


## Abstand zum Rand der nächsten Schlucht (negativ = in der Schlucht).
func gorge_clearance(x: float, z: float) -> float:
	return gorge_clearance_in(_tile(x, z), x, z)


func gorge_clearance_in(tile: Tile, x: float, z: float) -> float:
	var best: float = INF
	for gorge: Gorge in tile.gorges:
		if gorge.bounds.has_point(Vector2(x, z)):
			best = minf(best, _nearest_on_line(gorge.points, x, z).x - gorge.source.rim_half_width)
	return best


## Abstand zum Rand der nächsten ebenen Fläche (negativ = innerhalb).
func pad_clearance(x: float, z: float) -> float:
	var best: float = INF
	for pad: TerrainPad in _tile(x, z).pads:
		best = minf(best, Vector2(x, z).distance_to(pad.center) - pad.radius)
	return best


## Liegt der Punkt auf dem Pflaster eines Platzes?
func is_paved(x: float, z: float) -> bool:
	return paved_pad_at(x, z) != null


## Der Platz, auf dessen Pflaster der Punkt liegt (null = keiner).
func paved_pad_at(x: float, z: float) -> TerrainPad:
	for pad: TerrainPad in _tile(x, z).pads:
		if pad.paved_radius > 0.0 and pad.center.distance_to(Vector2(x, z)) < pad.paved_radius:
			return pad
	return null


## Schiebt einen Punkt vom Pflaster hinaus auf dessen Rand (Wege enden dort bündig).
func pushed_off_paving(point: Vector2) -> Vector2:
	for pad: TerrainPad in _tile(point.x, point.y).pads:
		var from_center: Vector2 = point - pad.center
		if from_center.length() < pad.paved_radius:
			return pad.center + from_center.normalized() * pad.paved_radius
	return point


## Liegt der Punkt unter dem Wasserspiegel eines Sees?
func is_under_lake(x: float, z: float, height: float, margin: float = 0.0) -> bool:
	return is_under_lake_in(_tile(x, z), x, z, height, margin)


func is_under_lake_in(tile: Tile, x: float, z: float, height: float, margin: float = 0.0) -> bool:
	for hill: TerrainHill in tile.hills:
		if hill.has_water and height < hill.water_level + margin \
				and Vector2(x, z).distance_to(hill.center) < hill.radius:
			return true
	return false


## Wasserspiegel des Sees an diesem Punkt; −INF, wenn hier kein See ist.
func lake_level_at(x: float, z: float) -> float:
	return lake_level_in(_tile(x, z), x, z)


func lake_level_in(tile: Tile, x: float, z: float) -> float:
	for hill: TerrainHill in tile.hills:
		if hill.has_water and Vector2(x, z).distance_to(hill.center) < hill.radius:
			return hill.water_level
	return -INF


## Unregelmässiger Rand von Wäldern und Wiesen: Wert zwischen −1 und 1.
func edge_noise(x: float, z: float) -> float:
	if data.noise == null:
		return 0.0
	return data.noise.get_noise_2d(x * 1.7 + 5000.0, z * 1.7 - 3000.0)


func is_forest(x: float, z: float) -> bool:
	if _wild != null and is_wild(x, z):
		return wild_forest(x, z) > 0.0
	return _forest != null and _forest.area.has_point(Vector2(x, z)) \
		and edge_noise(x, z) > _forest.noise_threshold and not is_meadow(x, z)


## Wald im offenen Land: über 0 = Wald, darunter offene Flur. Am Rand des Tannentals schliesst er an dessen Wälder an.
func wild_forest(x: float, z: float) -> float:
	return wild_forest_in(_tile(x, z), x, z)


func wild_forest_in(tile: Tile, x: float, z: float) -> float:
	if _wild == null or _wild.forest_noise == null:
		return -1.0
	var value: float = _wild.forest_noise.get_noise_2d(x, z) + edge_noise(x, z) * 0.3 - _wild.forest_threshold
	var near: float = 1.0 - smoothstep(0.0, 130.0, maxf(absf(x), absf(z)) - _core)
	if near > 0.0:
		var wooded: bool = x < -_core or (z < -_core * 0.4)
		value = lerpf(value, 0.35 if wooded else -0.35, near)
	for pad: TerrainPad in tile.pads:  # Dörfer stehen auf Lichtungen
		var to_center: float = pad.center.distance_to(Vector2(x, z))
		value = minf(value, lerpf(-0.4, 0.5, smoothstep(pad.radius * 0.9, pad.radius + pad.falloff + 10.0, to_center)))
	for lot: TerrainLot in tile.lots:
		value = minf(value, lerpf(-0.4, 0.5, smoothstep(0.0, lot.falloff + 4.0, lot.distance_to(x, z))))
	return value


## Wie stark ein Punkt zu einer Lichtung oder Weide gehört (0 = nein, 1 = ganz).
func meadow_amount(x: float, z: float) -> float:
	return meadow_amount_in(_tile(x, z), x, z, edge_noise(x, z))


## Mit bekanntem Feld und schon gerechnetem Rauschen (edge_noise).
func meadow_amount_in(tile: Tile, x: float, z: float, edge: float) -> float:
	var amount: float = 0.0
	for meadow: TerrainMeadow in tile.meadows:
		amount = maxf(amount, meadow.amount_at(x, z, edge))
	return amount


func is_meadow(x: float, z: float) -> bool:
	return meadow_amount(x, z) > 0.5


## Wächst hier kein Baum (keine Streu-Schicht mit Stamm)? Für neue Orte der endlosen Geschichte.
func is_tree_free(x: float, z: float) -> bool:
	if _wild != null and is_wild(x, z):
		return wild_forest(x, z) < -0.02
	for layer: ScatterLayer in data.scatter_layers:
		if layer.collision_radius <= 0.0 or not layer.area.has_point(Vector2(x, z)):
			continue
		if layer.on_meadows == ScatterLayer.OnMeadows.NEVER and is_meadow(x, z):
			continue
		if layer.noise_threshold <= -1.0 or edge_noise(x, z) > layer.noise_threshold:
			return false
	return true


## Anteile der Bodenschichten (WorldData.ground_layers) an einem Punkt mit Höhe und Neigung.
## Die Werte zusammen ergeben 1. Wie ein Maler: Zuerst ist alles Gras, dann wird Schicht um Schicht
## darübergemalt – Waldboden, trockenes Gras, Fels, Schnee, Ufer. Spätere Schichten decken frühere zu.
## Die Übergänge sind weich (Breite: ground_blend_height, ground_blend_angle).
func ground_weights(x: float, z: float, height: float, slope_degrees: float) -> PackedFloat32Array:
	var weights: PackedFloat32Array = PackedFloat32Array()
	weights.resize(data.ground_layers.size())
	paint_ground(weights, _tile(x, z), NearestPath.new(), x, z, height, slope_degrees)
	return weights


## Wie ground_weights, schreibt aber in eine vorhandene Liste. Dieselbe Rechnung steht für ganze Zonen in
## native/src/land.cpp (Land::paint_ground).
func paint_ground(weights: PackedFloat32Array, tile: Tile, nearest: NearestPath, x: float, z: float, height: float,
		slope_degrees: float) -> void:
	weights.fill(0.0)
	_paint(weights, _ground, 1.0)
	_paint(weights, _forest_floor, _forest_amount_in(tile, x, z))
	var blend_h: float = data.ground_blend_height
	var blend_a: float = data.ground_blend_angle
	_paint(weights, _high_ground,
		smoothstep(data.high_ground_height - blend_h, data.high_ground_height + blend_h, height))
	_paint(weights, _steep,
		smoothstep(data.steep_angle - blend_a, data.steep_angle + blend_a, slope_degrees))
	var snow: float = smoothstep(data.snow_height - blend_h, data.snow_height + blend_h, height)
	if snow > 0.0:
		snow *= 1.0 - smoothstep(data.steep_angle + 5.0, data.steep_angle + 15.0, slope_degrees)
	_paint(weights, _snow, snow)
	_paint(weights, _shore, _shore_amount_in(tile, nearest, x, z, height))


## Wie stark ein Punkt zum Wald gehört (0 = Wiese, 1 = Waldboden), mit weichem Waldrand.
func forest_amount(x: float, z: float) -> float:
	return _forest_amount_in(_tile(x, z), x, z)


func _forest_amount_in(tile: Tile, x: float, z: float) -> float:
	if _wild != null and is_wild(x, z):
		return smoothstep(-0.05, 0.05, wild_forest_in(tile, x, z))
	if _forest == null or not _forest.area.has_point(Vector2(x, z)):
		return 0.0
	var edge: float = edge_noise(x, z)
	return smoothstep(_forest.noise_threshold - 0.08, _forest.noise_threshold + 0.08, edge) * (1.0 - meadow_amount_in(tile, x, z, edge))


## Wie stark ein Punkt zum Ufer eines Baches oder Sees gehört (0 = trocken, 1 = Ufer).
func shore_amount(x: float, z: float, height: float) -> float:
	return _shore_amount_in(_tile(x, z), NearestPath.new(), x, z, height)


func _shore_amount_in(tile: Tile, nearest: NearestPath, x: float, z: float, height: float) -> float:
	var amount: float = 0.0
	if not tile.paths.is_empty():
		nearest.look(tile.paths, x, z, BANK_WIDTH + 2.0)
		if nearest.is_water:
			amount = 1.0 - smoothstep(BANK_WIDTH - 1.0, BANK_WIDTH + 1.0, nearest.edge)
	for hill: TerrainHill in tile.hills:
		if hill.has_water and Vector2(x, z).distance_to(hill.center) < hill.radius:
			amount = maxf(amount, 1.0 - smoothstep(hill.water_level + 0.2, hill.water_level + 1.2, height))
	return amount


# Eine Schicht mit Stärke «amount» (0–1) über die bisherigen Anteile malen.
func _paint(weights: PackedFloat32Array, index: int, amount: float) -> void:
	if index < 0 or amount <= 0.0:
		return
	for i: int in weights.size():
		weights[i] *= 1.0 - amount
	weights[index] += amount


## Höhe nur aus Grundform, Anstiegen und Hügeln (ohne Rauschen, Wege und ebene Flächen).
static func shape_height(world: WorldData, x: float, z: float, hills: Array[TerrainHill]) -> float:
	var height: float = world.base_height
	var point: Vector2 = Vector2(x, z)
	for ramp: TerrainRamp in world.ramps:
		var along: float = point.dot(ramp.direction.normalized())
		height += ramp.height * smoothstep(ramp.start, ramp.end, along)
	for hill: TerrainHill in hills:
		var distance: float = point.distance_to(hill.center)
		if distance < hill.radius:
			height += hill.height * 0.5 * (1.0 + cos(PI * distance / hill.radius))
			var basin: float = hill.radius * TerrainHill.BASIN_SHARE
			if hill.basin_depth > 0.0 and distance < basin:
				height -= hill.basin_depth * 0.5 * (1.0 + cos(PI * distance / basin))
	return height


func _prepare_path(path: TerrainPath) -> Line:
	var line := Line.new()
	line.points = path.points
	line.width = path.width
	line.is_water = path.is_water
	line.depth = path.depth
	line.flattens = path.flattens_ground
	line.is_soft = path.swatch == SOFT_PATH
	var bounds: Rect2 = Rect2(path.points[0], Vector2.ZERO) if path.points.size() > 0 else Rect2()
	for point: Vector2 in path.points:
		bounds = bounds.expand(point)
	line.bounds = bounds.grow(path.width * 0.5 + maxf(PATH_CALM_DISTANCE, BANK_WIDTH) + 1.0)
	return line


func _prepare_gorge(source: TerrainGorge) -> Gorge:
	var gorge := Gorge.new()
	gorge.source = source
	gorge.points = source.points
	var bounds: Rect2 = Rect2(source.points[0], Vector2.ZERO)
	for point: Vector2 in source.points:
		bounds = bounds.expand(point)
	gorge.bounds = bounds.grow(source.rim_half_width + GORGE_CALM_DISTANCE + 1.0)
	return gorge


# Nächster Punkt auf einem Linienzug: x = Abstand dorthin, y = wie weit entlang der Linie (0 = Anfang, 1 = Ende).
func _nearest_on_line(points: PackedVector2Array, x: float, z: float) -> Vector2:
	var point: Vector2 = Vector2(x, z)
	var best: float = INF
	var best_along: float = 0.0
	var walked: float = 0.0
	for i: int in points.size() - 1:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, points[i], points[i + 1])
		var distance: float = point.distance_to(closest)
		if distance < best:
			best = distance
			best_along = walked + points[i].distance_to(closest)
		walked += points[i].distance_to(points[i + 1])
	return Vector2(best, best_along / maxf(walked, 0.001))


static func _distance_to(path: Line, x: float, z: float) -> float:
	var points: PackedVector2Array = path.points
	var point: Vector2 = Vector2(x, z)
	var best: float = INF
	for i: int in points.size() - 1:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, points[i], points[i + 1])
		best = minf(best, point.distance_squared_to(closest))
	return sqrt(best)
