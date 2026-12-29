# Gegenden des offenen Landes: Seenland, Hochalpen … (scripts/world/wildland/land_regions.gd, data/world/regions/).
extends GutTest

const WORLD: String = "res://data/world/tannental.tres"

var _data: WorldData
var _planner: WildPlanner
var _regions: LandRegions


func before_all() -> void:
	_data = load(WORLD)
	_planner = WildPlanner.new(_data)
	_regions = _planner.regions


## Rund ums Tannental bleibt alles, wie es war.
func test_home_looks_like_before() -> void:
	var wild: WildlandData = _data.wildland
	for place: Vector2 in [Vector2(600, 0), Vector2(-4000, 3000), Vector2(5700, -5700)]:
		assert_null(_regions.region_at(place.x, place.y))
		assert_eq(_regions.hills(place.x, place.y, 0.5), 0.5 * wild.hill_amplitude)
		assert_eq(_regions.forest_threshold(place.x, place.y), wild.forest_threshold)


## In Abenteuern von vor E-133 beginnen die Gegenden erst hinter dem alten Rand der Welt. Sonst läge ein Haus plötzlich am Hang.
func test_old_adventures_change_only_behind_the_old_edge() -> void:
	for layout: int in [LandKey.LAYOUT_GRID, LandKey.LAYOUT_FREE]:
		var old := WildPlanner.new(_data, LandKey.new(4711, layout))
		for place: Vector2 in [Vector2(30_000, 0), Vector2(-61_000, 61_000)]:
			assert_eq(old.regions.hills(place.x, place.y, 0.5), 0.5 * _data.wildland.hill_amplitude)
			assert_null(old.regions.region_at(place.x, place.y))
		assert_not_null(old.regions.region_at(70_000.0, 0.0))
	assert_eq(LandKey.random().layout, LandKey.LAYOUT_REGIONS, "neue Abenteuer haben sie von Anfang an")
	assert_eq(LandKey.from_dict({"seed": 5}).layout, LandKey.LAYOUT_FREE, "alte Spielstände ohne Angabe nicht")


## Wer geradeaus geht, sieht auf rund 100 km jede Art, egal in welche Richtung und wie weit draussen.
func test_every_kind_on_the_way() -> void:
	for start: Vector2 in [Vector2(8000, 0), Vector2(0, -8000), Vector2(1_650_000, 40_000)]:
		var way: Vector2 = Vector2.RIGHT if start.y == 0.0 or start.x > 0.0 else Vector2.UP
		var kinds: Dictionary[String, int] = {}
		for step: int in 220:
			var region: LandRegion = _regions.region_at(start.x + way.x * step * 500.0, start.y + way.y * step * 500.0)
			kinds[region.display_name] = kinds.get(region.display_name, 0) + 1
		assert_gte(kinds.size(), _data.wildland.regions.size() - 1, "ab %s: %s" % [start, kinds])


func test_neighbours_are_different() -> void:
	var same: int = 0
	for x: int in range(-20, 20):
		for z: int in range(-20, 20):
			same += int(_regions.region_in(Vector2i(x, z)) == _regions.region_in(Vector2i(x + 1, z)))
	assert_lt(same, 80, "von 1600 Nachbarn sind höchstens ein paar gleich")


## Hügel und Wald gehen weich ineinander über: keine Stufe im Boden, auch nicht an einer Grenze.
func test_no_step_between_regions() -> void:
	var steepest: float = 0.0
	for line: float in [900.0, -31_000.0]:
		var before: float = _regions.hills(5000.0, line, 1.0)
		for step: int in range(1, 9000):
			var now: float = _regions.hills(5000.0 + step * 8.0, line, 1.0)
			steepest = maxf(steepest, absf(now - before) / 8.0)
			before = now
	assert_lt(steepest, 0.12, "die Gegend allein macht nirgends einen Hang")


## Jede Gegend hält, was ihr Name verspricht.
func test_regions_keep_their_promise() -> void:
	var lakes: Dictionary[String, int] = {}
	var heights: Dictionary[String, float] = {}
	var villages: Dictionary[String, int] = {}
	for region: LandRegion in _data.wildland.regions:
		var middle: WorldPosition = _regions.middle_of(_find(region))
		var origin := Vector2(snappedf(middle.x, 256.0), snappedf(middle.z, 256.0))
		var area := Rect2(-1100, -1100, 2200, 2200)
		lakes[region.display_name] = _planner.features_in(area, origin).lakes.size()
		villages[region.display_name] = _planner.settlements_in(area, origin).size()
		var low: float = INF
		var high: float = -INF
		for x: int in range(-1100, 1101, 100):
			for z: int in range(-1100, 1101, 100):
				var height: float = _planner.base_height(origin.x + x, origin.y + z)
				low = minf(low, height)
				high = maxf(high, height)
		heights[region.display_name] = high - low
	assert_gt(lakes["Seenland"], lakes["Kornland"], str(lakes))
	assert_gt(lakes["Seenland"], 8)
	assert_gt(heights["Hochalpen"], 90.0, str(heights))
	assert_lt(heights["Kornland"], 30.0)
	assert_gt(villages["Kornland"], villages["Tiefer Wald"], str(villages))


## Im Birkenmoor stehen Birken und Lärchen, und jede Szene gibt es in der Schicht wirklich.
func test_trees_of_the_region() -> void:
	var moor: LandRegion = _by_name("Birkenmoor")
	var middle: WorldPosition = _regions.middle_of(_find(moor))
	var zone := Vector2i(floori(middle.x / _data.zone_size), floori(middle.z / _data.zone_size))
	var sampler: TerrainSampler = TerrainSampler.new(_data, _planner).for_zone(zone)
	var result: Dictionary = ZoneBuilder.build(sampler, zone, true, 0.0)
	var trees: int = 0
	for key: String in result.scatter:
		var layer: ScatterLayer = _data.scatter_layers[int(key.get_slice(":", 0))]
		if layer.follows_region:
			var scene: PackedScene = layer.all_scenes(_data.wildland.regions)[int(key.get_slice(":", 1))]
			assert_true(moor.trees.has(scene), scene.resource_path)
			trees += result.scatter[key].size()
	assert_gt(trees, 20)
	var scanned: NatureSet = load("res://data/world/nature_scans.tres")
	result = ZoneBuilder.build(sampler, zone, true, 1.0, 16.0, scanned.extra_layers)
	for key: String in result.scatter:
		var index: int = int(key.get_slice(":", 0)) - _data.scatter_layers.size()
		assert_true(index < 0 or scanned.extra_layers[index].grows_with.is_empty(), "keine jungen Tannen unter Birken")


## Namen wiederholen sich auch auf einer langen Reise fast nie.
func test_village_names_stay_fresh() -> void:
	var names: Dictionary[String, int] = {}
	var count: int = 0
	for x: int in range(30, 3030):  # 1300 km geradeaus
		var name: String = _planner._name_of(Vector2i(x, 40))
		names[name] = names.get(name, 0) + 1
		count += 1
	assert_gt(names.size(), count * 0.85, "%d verschiedene Namen bei %d Dörfern" % [names.size(), count])
	assert_lte(names.values().max(), 4, "keiner kommt dauernd vor")


func test_id_leads_back_to_the_region() -> void:
	assert_eq(LandRegions.cell_of(LandRegions.id_of(Vector2i(-3, 120))), Vector2i(-3, 120))
	for id: String in ["dorf_1_2", "gegend_1", "gegend_a_b", ""]:
		assert_eq(LandRegions.cell_of(id), LandRegions.NO_CELL, id)
	var middle: WorldPosition = _regions.middle_of(Vector2i(4, 2))
	var found: DiscoveryData = _regions.discovery_at(middle.x, middle.z)
	assert_eq(found.id, "gegend_4_2")
	assert_eq(found.display_name, _regions.name_of(Vector2i(4, 2)))
	assert_null(_regions.discovery_at(0.0, 0.0))


func _find(region: LandRegion) -> Vector2i:
	for x: int in range(2, 12):
		if _regions.region_in(Vector2i(x, 3)) == region:
			return Vector2i(x, 3)
	return LandRegions.NO_CELL


func _by_name(display_name: String) -> LandRegion:
	for region: LandRegion in _data.wildland.regions:
		if region.display_name == display_name:
			return region
	return null
