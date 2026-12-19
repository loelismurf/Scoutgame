# Rechnet aus WorldData die Geländehöhe, Bodenfarbe und Abstände zu Wegen – für jeden Punkt der Welt.
#
# Reine Rechnung ohne Szene und ohne Physik: funktioniert in Hintergrund-Threads (Zonen laden), auf einem
# Server ohne Grafik und im Test. Gleiche Daten → überall exakt gleiche Höhen.
class_name TerrainSampler
extends RefCounted

## Wie weit (über die halbe Wegbreite hinaus) das Gelände neben einem Weg noch geglättet wird.
const PATH_CALM_DISTANCE: float = 3.0
## Breite der Böschung eines Baches neben dem Wasser.
const BANK_WIDTH: float = 2.5

var data: WorldData
## Punkte (x, z, Radius), an denen nichts gestreut wird (Sammelstellen, Figuren …). Vor dem Laden setzen.
var keep_clear: Array[Vector3] = []

var _paths: Array[Dictionary] = []
var _forest: ScatterLayer = null
var _palette: ArtPalette


func _init(world: WorldData) -> void:
	data = world
	_palette = ArtPalette.main()
	for path: TerrainPath in data.paths:
		_paths.append(_prepare_path(path))
	for layer: ScatterLayer in data.scatter_layers:
		if layer.name == data.forest_layer_name:
			_forest = layer


## Höhe des Bodens an (x, z).
func height_at(x: float, z: float) -> float:
	var height: float = _shape_height(x, z)
	var calm: float = 0.0
	for path: Dictionary in _paths:
		if not (path.bounds as Rect2).has_point(Vector2(x, z)):
			continue
		var distance: float = _distance_to(path, x, z)
		var half: float = path.width * 0.5
		if path.flattens:
			calm = maxf(calm, 1.0 - smoothstep(half, half + PATH_CALM_DISTANCE, distance))
		if path.is_water:
			height -= path.depth * (1.0 - smoothstep(half * 0.5, half + BANK_WIDTH, distance))
	if data.noise != null:
		height += data.noise.get_noise_2d(x, z) * data.noise_amplitude * (1.0 - calm)
	for pad: TerrainPad in data.pads:
		var to_pad: float = Vector2(x, z).distance_to(pad.center)
		var weight: float = 1.0 - smoothstep(pad.radius, pad.radius + pad.falloff, to_pad)
		height = lerpf(height, pad.height, weight)
	return height


## Steigung in Grad (0 = flach).
func slope_degrees_at(x: float, z: float) -> float:
	var dx: float = height_at(x + 0.5, z) - height_at(x - 0.5, z)
	var dz: float = height_at(x, z + 0.5) - height_at(x, z - 0.5)
	return rad_to_deg(atan(Vector2(dx, dz).length()))


## Abstand zum nächsten Weg oder Bach, gemessen vom Rand (0 = auf dem Weg). Zweiter Wert: ist es Wasser?
func path_clearance(x: float, z: float, max_distance: float = 30.0) -> Array:
	var best: float = INF
	var water: bool = false
	for path: Dictionary in _paths:
		var grown: Rect2 = (path.bounds as Rect2).grow(max_distance)
		if not grown.has_point(Vector2(x, z)):
			continue
		var edge: float = _distance_to(path, x, z) - path.width * 0.5
		if edge < best:
			best = edge
			water = path.is_water
	return [best, water]


## Abstand zum Rand der nächsten ebenen Fläche (negativ = innerhalb).
func pad_clearance(x: float, z: float) -> float:
	var best: float = INF
	for pad: TerrainPad in data.pads:
		best = minf(best, Vector2(x, z).distance_to(pad.center) - pad.radius)
	return best


## Liegt der Punkt unter dem Wasserspiegel eines Sees?
func is_under_lake(x: float, z: float, height: float, margin: float = 0.0) -> bool:
	for hill: TerrainHill in data.hills:
		if hill.has_water and height < hill.water_level + margin \
				and Vector2(x, z).distance_to(hill.center) < hill.radius:
			return true
	return false


## Unregelmässiger Rand von Wäldern und Wiesen: Wert zwischen −1 und 1.
func edge_noise(x: float, z: float) -> float:
	if data.noise == null:
		return 0.0
	return data.noise.get_noise_2d(x * 1.7 + 5000.0, z * 1.7 - 3000.0)


func is_forest(x: float, z: float) -> bool:
	return _forest != null and _forest.area.has_point(Vector2(x, z)) \
		and edge_noise(x, z) > _forest.noise_threshold


## Farbe des Bodens für eine Fläche mit Mittelpunkt (x, z), Höhe und Neigung.
func ground_color(x: float, z: float, height: float, slope_degrees: float) -> Color:
	var clearance: Array = path_clearance(x, z, BANK_WIDTH + 1.0)
	var swatch: StringName = data.ground_swatch
	if clearance[1] and clearance[0] < BANK_WIDTH or is_under_lake(x, z, height, 0.6):
		swatch = data.shore_swatch
	elif height > data.snow_height and slope_degrees < data.steep_angle + 10.0:
		swatch = data.snow_swatch
	elif slope_degrees > data.steep_angle:
		swatch = data.steep_swatch
	elif height > data.high_ground_height:
		swatch = data.high_ground_swatch
	elif is_forest(x, z):
		swatch = data.forest_floor_swatch
	return _palette.color_of(swatch)


# Höhe nur aus Grundform, Anstiegen und Hügeln (ohne Rauschen, Wege und ebene Flächen).
func _shape_height(x: float, z: float) -> float:
	var height: float = data.base_height
	var point: Vector2 = Vector2(x, z)
	for ramp: TerrainRamp in data.ramps:
		var along: float = point.dot(ramp.direction.normalized())
		height += ramp.height * smoothstep(ramp.start, ramp.end, along)
	for hill: TerrainHill in data.hills:
		var distance: float = point.distance_to(hill.center)
		if distance < hill.radius:
			height += hill.height * 0.5 * (1.0 + cos(PI * distance / hill.radius))
	return height


func _prepare_path(path: TerrainPath) -> Dictionary:
	var bounds: Rect2 = Rect2(path.points[0], Vector2.ZERO) if path.points.size() > 0 else Rect2()
	for point: Vector2 in path.points:
		bounds = bounds.expand(point)
	return {
		"points": path.points, "width": path.width, "is_water": path.is_water, "depth": path.depth,
		"flattens": path.flattens_ground,
		"bounds": bounds.grow(path.width * 0.5 + maxf(PATH_CALM_DISTANCE, BANK_WIDTH) + 1.0),
	}


func _distance_to(path: Dictionary, x: float, z: float) -> float:
	var points: PackedVector2Array = path.points
	var point: Vector2 = Vector2(x, z)
	var best: float = INF
	for i: int in points.size() - 1:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, points[i], points[i + 1])
		best = minf(best, point.distance_squared_to(closest))
	return sqrt(best)
