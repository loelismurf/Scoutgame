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
	assert_eq(_data.zone_of(-500, -500), Vector2i(0, 0))
	assert_eq(_data.zone_of(0, 0), Vector2i(2, 2))
	assert_eq(_data.zone_of(1.0e9, -1.0e9), Vector2i(3_906_252, -3_906_248), "auch eine Million Kilometer weit draussen")
	assert_eq(_data.zone_rect(Vector2i(2, 2)), Rect2(0, 0, 256, 256))


func test_pads_are_exactly_flat() -> void:
	for pad: TerrainPad in _data.pads:
		var inner: float = maxf(pad.radius - 6.0, 0.0)  # am Rand laufen benachbarte Plätze ineinander
		for angle: float in [0.0, 1.3, 2.6, 3.9, 5.2]:
			var point: Vector2 = pad.center + Vector2.from_angle(angle) * inner
			assert_almost_eq(ZoneBuilder.surface_height(_sampler, point.x, point.y), pad.height, 0.001,
				"%s ist eben" % pad.name)


func test_build_zone_ground_is_flat() -> void:
	var zone: Vector2 = Vector2(16, 12)
	for corner: Vector2 in [Vector2(-6, -5), Vector2(6, -5), Vector2(-6, 5), Vector2(6, 5), Vector2.ZERO]:
		assert_almost_eq(ZoneBuilder.surface_height(_sampler, zone.x + corner.x, zone.y + corner.y), 0.0, 0.001)


func test_falkenhuegel_can_be_climbed_from_the_front() -> void:
	var top := Vector2(26, -11)
	for step: int in range(5, 15):  # Süden bis Westen (75 bis 210 Grad); im Osten fällt der Hügel steil ab
		var direction := Vector2.from_angle(TAU * step / 24.0)
		var steepest: float = 0.0
		for meter: int in 26:
			var place: Vector2 = top + direction * meter
			steepest = maxf(steepest, _sampler.slope_degrees_at(place.x, place.y))
		assert_lt(steepest, 43.0, "Richtung %d Grad" % (step * 15))  # Figuren schaffen 45 Grad
	for path: TerrainPath in _data.paths:
		if path.name != "Weg Falkenhuegel":
			continue
		for i: int in path.points.size() - 1:
			for part: int in 10:
				var place: Vector2 = path.points[i].lerp(path.points[i + 1], part / 10.0)
				assert_lt(_sampler.slope_degrees_at(place.x, place.y), 36.0, "Weg bei %s" % place)


func test_heights_are_deterministic() -> void:
	var other: TerrainSampler = TerrainSampler.new(load(WORLD_PATH) as WorldData)
	for point: Vector2 in [Vector2(-300, 120), Vector2(77, -401), Vector2(210, 95)]:
		assert_eq(other.height_at(point.x, point.y), _sampler.height_at(point.x, point.y))


func _lake(lake_name: String) -> TerrainHill:
	for hill: TerrainHill in _data.hills:
		if hill.has_water and hill.name == lake_name:
			return hill
	return null


func test_mountains_in_the_north_and_lake_in_the_east() -> void:
	assert_gt(_sampler.height_at(-260, -430), 60.0, "Grauhorn")
	var lake: TerrainHill = _lake("Birkensee")
	assert_not_null(lake, "Birkensee")
	assert_lt(_sampler.height_at(lake.center.x, lake.center.y), lake.water_level - 2.0, "See ist tief genug")


func test_lake_is_deep_enough_to_dive_but_flat_at_the_shore() -> void:
	for hill: TerrainHill in _data.hills:
		if hill.has_water:
			assert_gt(hill.water_level - _sampler.height_at(hill.center.x, hill.center.y), 9.0 if hill == _lake("Birkensee") else 3.0,
				"%s: in der Mitte tief genug zum Tauchen" % hill.name)
			var deep: float = hill.basin_depth
			var shore: Vector2 = hill.center + Vector2(-hill.radius * 0.7, 0)
			var before: float = _sampler.height_at(shore.x, shore.y)
			hill.basin_depth = 0.0
			assert_eq(_sampler.height_at(shore.x, shore.y), before, "das Becken verändert das Ufer nicht")
			hill.basin_depth = deep


func test_streams_carry_their_flow_for_the_shader() -> void:
	var water: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 1), true, 0.0).paths.water
	var uvs: PackedVector2Array = water.uvs
	var colors: PackedColorArray = water.colors
	assert_eq(uvs.size(), (water.vertices as PackedVector3Array).size())
	assert_gt(uvs[-1].y, uvs[0].y, "bachabwärts braucht das Wasser länger")
	for index: int in range(0, colors.size(), 12):
		assert_eq(colors[index].a, 1.0, "Kennzeichen für den Bach")
		assert_gt(colors[index].b, 0.0, "das Wasser steht nirgends still")


func test_lake_does_not_run_over() -> void:
	for hill: TerrainHill in _data.hills:
		if not hill.has_water:
			continue
		for step: int in 72:
			var point: Vector2 = hill.center + Vector2.from_angle(step * TAU / 72.0) * hill.radius
			assert_gt(_sampler.height_at(point.x, point.y), hill.water_level, "%s: Rand der Wasserfläche liegt im Trockenen (%s)" % [hill.name, point])


func test_gorge_is_deep_at_the_waterfall_and_ends_flat() -> void:
	var gorge: TerrainGorge = _data.gorges[0]
	var top: Vector2 = gorge.points[0]
	var rim: float = _sampler.height_at(top.x - gorge.rim_half_width - 2.0, top.y)
	assert_gt(rim - _sampler.height_at(top.x, top.y), gorge.depth_start - 1.0, "tief beim Wasserfall")
	assert_lt(_sampler.gorge_clearance(top.x, top.y), 0.0, "mitten in der Schlucht")
	assert_eq(_sampler.gorge_clearance(0, 0), INF, "weit weg von jeder Schlucht")


func test_surface_height_matches_terrain_triangles() -> void:
	var result: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 1), false, 1.0)
	var vertices: PackedVector3Array = result.terrain.vertices
	var start: Vector2 = _data.zone_rect(result.zone).position  # eine Zone zählt ab ihrer Ecke
	for i: int in range(0, vertices.size(), 997):
		var corner: Vector3 = vertices[i] + Vector3(start.x, 0.0, start.y)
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


func test_lake_plants_grow_at_the_right_depth() -> void:
	var lake: TerrainHill = _lake("Birkensee")
	var found: Dictionary[String, int] = {}
	for zone_z: int in [1, 2]:
		var scatter: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, zone_z), true, 1.0).scatter
		var start: Vector2 = _data.zone_rect(Vector2i(2, zone_z)).position
		for key: String in scatter:
			var layer: ScatterLayer = _data.scatter_layers[int(key.get_slice(":", 0))]
			if not layer.grows_in_lake():
				continue
			found[layer.name] = found.get(layer.name, 0) + (scatter[key] as Array).size()
			for transform: Transform3D in scatter[key]:
				var spot: Vector3 = transform.origin + Vector3(start.x, 0.0, start.y)
				assert_lt(Vector2(spot.x, spot.z).distance_to(lake.center), lake.radius, "%s am See" % layer.name)
				if layer.floats:
					assert_almost_eq(spot.y, lake.water_level, 0.001, "%s schwimmt" % layer.name)
				else:
					assert_between(lake.water_level - spot.y, layer.lake_depth.x, layer.lake_depth.y, layer.name)
	for layer: ScatterLayer in _data.scatter_layers:
		if layer.grows_in_lake():
			assert_gt(found.get(layer.name, 0), 3, "%s wächst am Birkensee" % layer.name)


func test_no_trees_on_paths_or_pads() -> void:
	var result: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 1), true, 1.0)
	var here: TerrainSampler = _sampler.for_zone(result.zone)
	assert_gt(result.colliders.size(), 10)
	for trunk: Vector4 in result.colliders:
		assert_gt(here.pad_clearance(trunk.x, trunk.z), 0.0, "Baum nicht auf ebener Fläche")
		assert_gt(here.path_clearance(trunk.x, trunk.z)[0], 0.0, "Baum nicht auf dem Weg")


func test_keep_clear_spots_stay_free() -> void:
	var sampler: TerrainSampler = TerrainSampler.new(_data)
	sampler.keep_clear = [Vector3(-100, -300, 40.0)]
	var result: Dictionary = ZoneBuilder.build(sampler, Vector2i(1, 0), true, 1.0)
	var start: Vector2 = _data.zone_rect(result.zone).position
	for trunk: Vector4 in result.colliders:
		assert_gt((Vector2(trunk.x, trunk.z) + start).distance_to(Vector2(-100, -300)), 40.0)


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


func test_ground_layers_fit_the_shader() -> void:
	assert_between(_data.ground_layers.size(), 1, ZoneBuilder.MAX_GROUND_LAYERS, "höchstens 8 Bodenschichten")
	for layer_name: StringName in [_data.ground_swatch, _data.forest_floor_swatch, _data.high_ground_swatch,
			_data.steep_swatch, _data.shore_swatch, _data.snow_swatch]:
		assert_gt(_data.ground_layer_index(layer_name), -1, "Bodenschicht %s gibt es" % layer_name)


func test_ground_weights_add_up_and_follow_the_landscape() -> void:
	for point: Vector2 in [Vector2(16, 12), Vector2(-300, 120), Vector2(-260, -430), Vector2(210, 95)]:
		var height: float = _sampler.height_at(point.x, point.y)
		var weights: PackedFloat32Array = _sampler.ground_weights(point.x, point.y, height, 10.0)
		var total: float = 0.0
		for weight: float in weights:
			total += weight
		assert_almost_eq(total, 1.0, 0.001, "Anteile bei %s ergeben 1" % point)
	var meadow: PackedFloat32Array = _sampler.ground_weights(16, 12, 0.0, 0.0)
	assert_almost_eq(meadow[_data.ground_layer_index(_data.ground_swatch)], 1.0, 0.001, "Lagerwiese ist Gras")
	var cliff: PackedFloat32Array = _sampler.ground_weights(16, 12, 0.0, 70.0)
	assert_almost_eq(cliff[_data.ground_layer_index(_data.steep_swatch)], 1.0, 0.001, "steil = Fels")
	var peak: PackedFloat32Array = _sampler.ground_weights(0, -2000, _data.snow_height + 20.0, 5.0)
	assert_almost_eq(peak[_data.ground_layer_index(_data.snow_swatch)], 1.0, 0.001, "hoch und flach = Schnee")


func test_terrain_normals_are_smooth_across_zone_borders() -> void:
	var left: Dictionary = ZoneBuilder.build(_sampler, Vector2i(1, 1), false, 1.0).terrain
	var right: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 1), false, 1.0).terrain
	var left_normals: Dictionary = _normals_at_x(left, _data.zone_size)  # jede Zone zählt ab ihrer eigenen Ecke
	var right_normals: Dictionary = _normals_at_x(right, 0.0)
	assert_gt(left_normals.size(), 3)
	for z: float in left_normals:
		assert_true((left_normals[z] as Vector3).is_equal_approx(right_normals[z]), "gleiche Normale am Rand z=%s" % z)
	var custom: PackedFloat32Array = left.custom0
	assert_eq(custom.size(), (left.vertices as PackedVector3Array).size() * 4, "4 Zusatzwerte pro Ecke")


func test_path_edges_match_the_ground_below() -> void:
	var result: Dictionary = ZoneBuilder.build(_sampler, Vector2i(2, 2), true, 1.0)
	var ground: Dictionary = result.paths.ground
	var vertices: PackedVector3Array = ground.vertices
	var colors: PackedColorArray = ground.colors
	var path_layer: int = _data.ground_layer_index(&"weg")
	var here: TerrainSampler = _sampler.for_zone(result.zone)
	var edge_checked: int = 0
	for i: int in range(0, vertices.size(), 37):
		var vertex: Vector3 = vertices[i]
		var look: Dictionary = ZoneBuilder.surface_look(here, vertex.x, vertex.z)
		var below: Color = ZoneBuilder._weights_color(look.weights, 0)
		var is_path_center: bool = path_layer < 4 and is_equal_approx(colors[i][path_layer], 1.0) \
			or path_layer >= 4 and is_equal_approx((ground.custom0 as PackedFloat32Array)[i * 4 + path_layer - 4], 1.0)
		if not is_path_center and colors[i].is_equal_approx(below):
			edge_checked += 1
	assert_gt(edge_checked, 10, "Wegränder übernehmen den Boden darunter")


func _normals_at_x(terrain: Dictionary, x: float) -> Dictionary:
	var result: Dictionary = {}
	var vertices: PackedVector3Array = terrain.vertices
	var normals: PackedVector3Array = terrain.normals
	for i: int in vertices.size():
		if is_equal_approx(vertices[i].x, x):
			result[snappedf(vertices[i].z, 0.01)] = normals[i]
	return result


## Eine Strasse darf nirgends aussehen, als höre sie auf: Der Boden ragt nicht durch die Wegfläche (ZoneBuilder.band_raise).
func test_no_grass_grows_through_the_roads() -> void:
	var surface := PathSurface.new(_sampler)
	var roads: Array[TerrainPath] = _data.paths.filter(func(path: TerrainPath) -> bool: return not path.is_water)
	roads.append_array(_sampler.planner.gate_roads())
	for road: TerrainPath in roads:
		var gaps: int = 0
		var points: PackedVector2Array = ZoneBuilder.resample(road.points, 2.3)
		for i: int in points.size():
			for part: float in [-0.4, 0.0, 0.4]:
				var spot: Vector2 = points[i] + ZoneBuilder.band_side(points, i) * road.width * part
				gaps += int(surface.lift_at(spot.x, spot.y) <= 0.0)
		assert_eq(gaps, 0, road.name)


## Auch eine Million Kilometer weit draussen passen zwei Zonen ohne Spalt aneinander, und nichts ist grob gerundet.
func test_zones_fit_together_a_million_kilometres_away() -> void:
	var far := Vector2i(3_906_000, -3_906_000)
	var side: float = _data.zone_size
	var left: Dictionary = ZoneBuilder.build(_sampler, far, true, 0.0)
	var right: Dictionary = ZoneBuilder.build(_sampler, far + Vector2i.RIGHT, true, 0.0)
	var heights: Dictionary[float, bool] = {}
	for step: int in int(side / _data.grid_step) + 1:
		var z: float = step * _data.grid_step
		var here: float = ZoneBuilder.grid_height(left.terrain.vertices, left.rect, _data.grid_step, side, z)
		assert_almost_eq(ZoneBuilder.grid_height(right.terrain.vertices, right.rect, _data.grid_step, 0.0, z), here, 0.001, "Naht bei z=%s" % z)
		heights[here] = true
	assert_gt(heights.size(), 60, "der Boden verläuft fein, nicht in Stufen")


## In der Ferne sind die Strassen Teil des groben Bodens, sonst hörten sie am Rand der geladenen Zonen auf.
func test_far_landscape_shows_the_roads() -> void:
	var road: TerrainPath = _sampler.planner.gate_roads()[0]
	var middle: Vector2 = road.points[road.points.size() / 2]
	var zone: Vector2i = _data.zone_of(middle.x, middle.y)
	var terrain: Dictionary = ZoneBuilder.build(_sampler, zone, false, 0.0).terrain
	var plain: int = int(pow(_data.zone_size / _data.far_grid_step + 1.0, 2.0))
	assert_gt((terrain.vertices as PackedVector3Array).size(), plain, "Bodenpunkte und dazu die Strasse")
	assert_eq((terrain.normals as PackedVector3Array).size(), (terrain.vertices as PackedVector3Array).size())
	assert_eq((terrain.custom0 as PackedFloat32Array).size(), (terrain.vertices as PackedVector3Array).size() * 4)
	for index: int in terrain.indices:
		assert_lt(index, (terrain.vertices as PackedVector3Array).size())
		if index >= (terrain.vertices as PackedVector3Array).size():
			break
