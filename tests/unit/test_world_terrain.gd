# Gelände aus Daten (data/world/tannental.tres): Höhen, ebene Flächen, Zonen, Wege und Bewuchs.
extends GutTest

const WORLD_PATH: String = "res://data/world/tannental.tres"

var _data: WorldData
var _sampler: TerrainSampler


func before_all() -> void:
	_data = load(WORLD_PATH) as WorldData
	_sampler = TerrainSampler.new(_data)


func test_world_has_four_by_four_zones() -> void:
	assert_eq(_data.zone_count(), 4)
	assert_eq(_data.zone_of(Vector3(-500, 0, -500)), Vector2i(0, 0))
	assert_eq(_data.zone_of(Vector3(0, 0, 0)), Vector2i(2, 2))
	assert_eq(_data.zone_of(Vector3(9999, 0, -9999)), Vector2i(3, 0), "ausserhalb: auf den Rand begrenzt")
	assert_eq(_data.zone_rect(Vector2i(2, 2)), Rect2(0, 0, 256, 256))


func test_pads_are_exactly_flat() -> void:
	for pad: TerrainPad in _data.pads:
		var inner: float = maxf(pad.radius - _data.grid_step * 1.5, 0.0)
		for angle: float in [0.0, 1.3, 2.6, 3.9, 5.2]:
			var point: Vector2 = pad.center + Vector2.from_angle(angle) * inner
			assert_almost_eq(ZoneBuilder.surface_height(_sampler, point.x, point.y), pad.height, 0.001,
				"%s ist eben" % pad.name)


func test_build_zone_ground_is_flat() -> void:
	var zone: Vector2 = Vector2(16, 12)
	for corner: Vector2 in [Vector2(-6, -5), Vector2(6, -5), Vector2(-6, 5), Vector2(6, 5), Vector2.ZERO]:
		assert_almost_eq(ZoneBuilder.surface_height(_sampler, zone.x + corner.x, zone.y + corner.y), 0.0, 0.001)


func test_heights_are_deterministic() -> void:
	var other: TerrainSampler = TerrainSampler.new(load(WORLD_PATH) as WorldData)
	for point: Vector2 in [Vector2(-300, 120), Vector2(77, -401), Vector2(210, 95)]:
		assert_eq(other.height_at(point.x, point.y), _sampler.height_at(point.x, point.y))


func test_mountains_in_the_north_and_lake_in_the_east() -> void:
	assert_gt(_sampler.height_at(-260, -430), 60.0, "Grauhorn")
	var lake: TerrainHill = null
	for hill: TerrainHill in _data.hills:
		if hill.has_water:
			lake = hill
	assert_not_null(lake, "Birkensee")
	assert_lt(_sampler.height_at(lake.center.x, lake.center.y), lake.water_level - 2.0, "See ist tief genug")


func test_surface_height_matches_terrain_triangles() -> void:
	var result: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 1), false, 1.0)
	var vertices: PackedVector3Array = result.terrain.vertices
	for i: int in range(0, vertices.size(), 997):
		var corner: Vector3 = vertices[i]
		# Fernansicht: grobes Raster, aber die Ecken liegen auf derselben Höhenfunktion.
		assert_almost_eq(corner.y, _sampler.height_at(corner.x, corner.z), 0.001)


func test_zone_contains_paths_water_and_plants() -> void:
	var result: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 2), true, 1.0)
	assert_gt((result.paths.ground.vertices as PackedVector3Array).size(), 100, "Dorfstrasse und Wege")
	assert_gt((result.paths.water.vertices as PackedVector3Array).size(), 30, "Tannbach")
	assert_gt(result.scatter.size(), 5, "Bewuchs in mehreren Blöcken")
	var half: int = (result.scatter as Dictionary).values().reduce(func(sum: int, list: Array) -> int: return sum + list.size(), 0)
	var thin: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 2), true, 0.3)
	var fewer: int = (thin.scatter as Dictionary).values().reduce(func(sum: int, list: Array) -> int: return sum + list.size(), 0)
	assert_lt(fewer, half, "weniger Gras und Blumen bei tiefer Bewuchs-Dichte")


func test_no_trees_on_paths_or_pads() -> void:
	var result: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 1), true, 1.0)
	for trunk: Vector4 in result.colliders:
		assert_gt(_sampler.pad_clearance(trunk.x, trunk.z), 0.0, "Baum nicht auf ebener Fläche")
		assert_gt(_sampler.path_clearance(trunk.x, trunk.z)[0], 0.0, "Baum nicht auf dem Weg")


func test_keep_clear_spots_stay_free() -> void:
	var sampler: TerrainSampler = TerrainSampler.new(_data)
	sampler.keep_clear = [Vector3(-100, -300, 40.0)]
	var result: Dictionary = ZoneBuilder.build(sampler, Vector2i(1, 0), true, 1.0)
	for trunk: Vector4 in result.colliders:
		assert_gt(Vector2(trunk.x, trunk.z).distance_to(Vector2(-100, -300)), 40.0)


func test_world_data_values_are_sensible() -> void:
	assert_gt(_data.size, 0.0)
	assert_almost_eq(fmod(_data.size, _data.zone_size), 0.0, 0.001, "Welt besteht aus ganzen Zonen")
	assert_almost_eq(fmod(_data.zone_size, _data.grid_step), 0.0, 0.001)
	assert_almost_eq(fmod(_data.zone_size, _data.far_grid_step), 0.0, 0.001)
	for layer: ScatterLayer in _data.scatter_layers:
		assert_false(layer.scenes.is_empty(), "%s hat Szenen" % layer.name)
		assert_lte(layer.min_scale, layer.max_scale, layer.name)
	var palette: ArtPalette = ArtPalette.main()
	for path: TerrainPath in _data.paths:
		assert_gt(path.points.size(), 1, path.name)
		if not path.is_water:
			assert_true(palette.has_swatch(path.swatch), "%s: Farbe %s" % [path.name, path.swatch])
