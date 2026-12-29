# Der Rechenkern in C++ (native/README.md): rechnet Höhen, Bodenschichten, Standorte und Kleinkram am Boden mehr als zehnmal so schnell wie
# GDScript, mit genau demselben Ergebnis. Er ist nur ein Zusatz: Fehlt die Bibliothek (anderes System, alte Fassung), ist is_ready()
# falsch, und ZoneBuilder und GroundCover rechnen selbst.
#
# Die Bibliothek kennt keine Spielobjekte. describe() schreibt darum alles, was sie über die Landschaft wissen muss, der Reihe nach
# in eine Zahlenliste; gelesen wird sie im Konstruktor von Land (native/src/land.cpp). Wer hier etwas ändert, ändert es auch dort und
# erhöht FORMAT an beiden Orten.
class_name NativeCore
extends RefCounted

const FORMAT: int = 3  # wie in native/src/godot_bridge.cpp
const LIBRARY: StringName = &"ScoutCore"

## Zum Vergleichen (Tests): false = alles mit GDScript rechnen.
static var enabled: bool = true
static var _fits: bool = _find_library()


static func is_ready() -> bool:
	return enabled and _fits


static func _find_library() -> bool:
	return ClassDB.class_exists(LIBRARY) and ClassDB.class_call_static(LIBRARY, &"format") == FORMAT


## Wie LandNoise.exact.
static func exact_noise(noise: LandNoise, x: float, z: float) -> float:
	return ClassDB.class_call_static(LIBRARY, &"exact_noise", noise.numbers, x, z)


## Die Landschaft in und um «rect» (ab sampler.origin) als Zahlen, so weit auch die Nachbarpunkte am Rand sie brauchen (margin). Leer = GDScript rechnet.
static func describe(sampler: TerrainSampler, rect: Rect2, margin: float) -> PackedFloat64Array:
	if not is_ready():
		return PackedFloat64Array()
	var data: WorldData = sampler.data
	var planner: WildPlanner = sampler.planner
	var wild: WildlandData = planner.config if planner != null else WildlandData.new()
	var forest: ScatterLayer = sampler._forest
	var numbers: PackedFloat64Array = [sampler.origin.x, sampler.origin.y]
	for noise: LandNoise in _noises(sampler):
		numbers.append_array(noise.numbers if noise != null else PackedFloat64Array([0, 0, 0, 0, 0, 0]))
	numbers.append_array([
		data.size * 0.5, data.base_height, data.noise_amplitude, data.relief_amplitude,
		planner != null, wild.hill_amplitude, wild.blend_width, wild.rail_z, wild.rail_flat_width, wild.rail_blend_width, wild.rail_lift_width,
		sampler._wild != null, wild.forest_threshold, forest != null])
	_add_rect(numbers, forest.area if forest != null else Rect2())
	numbers.append_array([
		forest.noise_threshold if forest != null else 0.0, data.ground_layers.size(),
		sampler._ground, sampler._forest_floor, sampler._high_ground, sampler._steep, sampler._snow, sampler._shore,
		data.ground_blend_height, data.ground_blend_angle, data.high_ground_height, data.steep_angle, data.snow_height,
		data.ramps.size()])
	for ramp: TerrainRamp in data.ramps:
		var direction: Vector2 = ramp.direction.normalized()
		numbers.append_array([direction.x, direction.y, ramp.start, ramp.end, ramp.height])
	numbers.append_array(planner.regions.nodes_around(sampler.origin.x + rect.position.x - margin, sampler.origin.y + rect.position.y - margin,
		sampler.origin.x + rect.end.x + margin, sampler.origin.y + rect.end.y + margin) if planner != null else PackedFloat64Array([0, 0, 0, 0]))
	var first: Vector2i = TerrainSampler.tile_key(rect.position.x - margin, rect.position.y - margin)
	var last: Vector2i = TerrainSampler.tile_key(rect.end.x + margin, rect.end.y + margin)
	numbers.append_array([first.x, first.y, last.x - first.x + 1, last.y - first.y + 1])
	for z: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			_add_tile(numbers, sampler.tile_for(Vector2i(x, z)))
	return numbers


static func _add_tile(numbers: PackedFloat64Array, tile: TerrainSampler.Tile) -> void:
	numbers.append(tile.hills.size())
	for hill: TerrainHill in tile.hills:
		numbers.append_array([hill.center.x, hill.center.y, hill.radius, hill.height, hill.has_water, hill.water_level, hill.basin_depth])
	numbers.append(tile.paths.size())
	for path: TerrainSampler.Line in tile.paths:
		_add_rect(numbers, path.bounds)
		numbers.append_array([path.width, path.depth, path.is_water, path.flattens])
		_add_points(numbers, path.points)
	numbers.append(tile.gorges.size())
	for gorge: TerrainSampler.Gorge in tile.gorges:
		_add_rect(numbers, gorge.bounds)
		numbers.append_array([gorge.source.rim_half_width, gorge.source.floor_half_width, gorge.source.depth_start, gorge.source.depth_end])
		_add_points(numbers, gorge.points)
	numbers.append(tile.pads.size())
	for pad: TerrainPad in tile.pads:
		numbers.append_array([pad.center.x, pad.center.y, pad.radius, pad.falloff, pad.height, pad.paved_radius])
	numbers.append(tile.meadows.size())
	for meadow: TerrainMeadow in tile.meadows:
		numbers.append_array([meadow.center.x, meadow.center.y, meadow.extent.x, meadow.extent.y])
	numbers.append(tile.keep_clear.size())
	for spot: Vector3 in tile.keep_clear:
		numbers.append_array([spot.x, spot.y, spot.z])
	numbers.append(tile.lots.size())
	for lot: TerrainLot in tile.lots:
		_add_rect(numbers, lot.rect)
		numbers.append_array([lot.height, lot.falloff])


static func _add_rect(numbers: PackedFloat64Array, rect: Rect2) -> void:
	numbers.append_array([rect.position.x, rect.position.y, rect.size.x, rect.size.y])


static func _add_points(numbers: PackedFloat64Array, points: PackedVector2Array) -> void:
	numbers.append(points.size())
	for point: Vector2 in points:
		numbers.append(point.x)
		numbers.append(point.y)


## Wie ZoneBuilder._height_grid. land: Ergebnis von describe().
static func height_grid(land: PackedFloat64Array, sampler: TerrainSampler, rect: Rect2, step: float) -> PackedFloat32Array:
	var noises: Array[Noise] = _sources(sampler)
	return ClassDB.class_call_static(LIBRARY, &"height_grid", land, noises[0], noises[1], noises[2], noises[3],
		rect.position.x, rect.position.y, _points(rect, step), step)


## Wie ZoneBuilder._ground_look.
static func ground_look(land: PackedFloat64Array, sampler: TerrainSampler, rect: Rect2, step: float, heights: PackedFloat32Array) -> Array:
	var noises: Array[Noise] = _sources(sampler)
	return ClassDB.class_call_static(LIBRARY, &"ground_look", land, noises[0], noises[1], noises[2], noises[3],
		rect.position.x, rect.position.y, _points(rect, step), step, heights)


## Wie ZoneBuilder._find_spots.
static func find_spots(land: PackedFloat64Array, sampler: TerrainSampler, layer: ScatterLayer, area: Rect2, density: float, rect: Rect2,
		heights: PackedFloat32Array, step: float, in_wild: bool, free_spots: PackedVector3Array) -> PackedFloat64Array:
	var asks_wild_forest: bool = in_wild and layer.in_wildland != ScatterLayer.InWildland.ANYWHERE
	var wants_wild_forest: bool = layer.in_wildland == ScatterLayer.InWildland.FOREST
	var numbers: PackedFloat64Array = []
	_add_rect(numbers, area)
	numbers.append_array([
		layer.seed, layer.scenes.size() - 1, layer.spacing, density, layer.min_scale, layer.max_scale,
		layer.noise_threshold, layer.clearance, layer.max_slope, layer.lake_depth.x, layer.lake_depth.y,
		layer.noise_threshold > -1.0 and not (in_wild and wants_wild_forest),
		layer.on_meadows != ScatterLayer.OnMeadows.ALSO, layer.on_meadows == ScatterLayer.OnMeadows.ONLY,
		asks_wild_forest, wants_wild_forest,
		layer.avoids_pads, layer.grows_in_snow, layer.grows_in_lake(), layer.floats, layer.is_decoration()])
	var noises: Array[Noise] = _sources(sampler)
	return ClassDB.class_call_static(LIBRARY, &"find_spots", land, noises[0], noises[1], noises[2], noises[3],
		rect.position.x, rect.position.y, _points(rect, step), step, heights, numbers, free_spots, RandomNumberGenerator.new())


## Wie GroundCover.pick.
static func pick(list: PackedFloat32Array, map: PackedByteArray, side: int, corner: Vector2, likes: Vector3) -> PackedFloat32Array:
	return ClassDB.class_call_static(LIBRARY, &"pick", list, map, side, corner.x, corner.y, likes.x, likes.y, likes.z)


static func _points(rect: Rect2, step: float) -> int:
	return roundi(rect.size.x / step) + 1


# Boden, Buckel, Hügel und Wald im offenen Land.
static func _noises(sampler: TerrainSampler) -> Array[LandNoise]:
	return [sampler.ground_noise, sampler.relief_noise, sampler.planner.hill_noise if sampler.planner != null else null, sampler.forest_noise]


# Nahe der Mitte der Welt rechnet auch der Kern mit Godots eigenem Rauschen (LandNoise.at).
static func _sources(sampler: TerrainSampler) -> Array[Noise]:
	var result: Array[Noise] = []
	for noise: LandNoise in _noises(sampler):
		result.append(noise.source if noise != null else null)
	return result
