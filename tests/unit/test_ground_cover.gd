# Kleinkram am Boden (scripts/world/cover/, data/world/cover/): dicht auf Wiesen, nichts auf Wegen, Pflaster und in Häusern.
extends GutTest

## So viele Grasbüschel, Blumen und Büsche standen vor E-059 auf einem Quadratmeter Wiese.
const PIECES_BEFORE: float = 0.16

var _data: WorldData
var _sampler: TerrainSampler


func before_all() -> void:
	_data = load("res://data/world/tannental.tres")
	_sampler = TerrainSampler.new(_data)


func _cover_at(images: Dictionary, zone: Vector2i, x: float, z: float) -> Color:
	var local: Vector2 = (Vector2(x, z) - _data.zone_rect(zone).position) * CoverMap.PIXELS_PER_METER
	return (images.cover as Image).get_pixelv(Vector2i(local))


func _images(zone: Vector2i) -> Dictionary:
	var here: TerrainSampler = _sampler.for_zone(zone)  # eine Zone zählt ab ihrer Ecke
	var rect := Rect2(Vector2.ZERO, Vector2.ONE * _data.zone_size)
	var heights: PackedFloat32Array = ZoneBuilder._height_grid(here, rect, _data.grid_step)
	return CoverMap.build(_sampler, {"zone": zone, "rect": rect, "terrain": ZoneBuilder._terrain(here, rect, _data.grid_step, heights)})


func test_meadow_is_at_least_twenty_times_denser() -> void:
	assert_gt(GroundCover.pieces_per_square_meter(), PIECES_BEFORE * 20.0)


func test_every_layer_has_a_shape() -> void:
	for file: String in ResourceLoader.list_directory(GroundCover.LAYER_FOLDER):
		var layer: CoverLayer = load(GroundCover.LAYER_FOLDER + file)
		var mesh: ArrayMesh = CoverMeshes.build(layer.shape)
		var triangles: int = mesh.surface_get_array_index_len(0) / 3
		assert_between(triangles, 1, 60, "%s: wenige Dreiecke, denn es gibt Zehntausende davon" % file)
		assert_gt(layer.in_meadow + layer.in_forest + layer.on_stones, 0.0, "%s wächst irgendwo" % file)
		assert_eq(layer.shape == CoverLayer.Shape.FLOWER, not layer.petals.is_empty(), "%s: Blütenfarben" % file)


func test_simple_shapes_have_fewer_triangles() -> void:
	for shape: CoverLayer.Shape in CoverLayer.Shape.values():
		if CoverMeshes.has_simple(shape):
			var full: int = CoverMeshes.build(shape).surface_get_array_index_len(0)
			assert_lt(CoverMeshes.build(shape, true).surface_get_array_index_len(0), full, str(shape))


func test_grass_on_the_meadow_but_not_on_ways_and_in_houses() -> void:
	var zone := Vector2i(2, 2)
	var images: Dictionary = _images(zone)
	assert_gt(_cover_at(images, zone, 100, 60).r, 0.6, "Wiese")
	for path: TerrainPath in _data.paths:
		if path.name == "Weg Birkensee":
			var middle: Vector2 = path.points[0].lerp(path.points[1], 0.5)
			assert_lt(_cover_at(images, zone, middle.x, middle.y).r, 0.05, "kein Gras auf dem Weg")
	assert_eq(_cover_at(images, zone, 26, 124).r, 0.0, "kein Gras im Gasthaus")
	assert_eq(_cover_at(images, zone, 5, 115).r, 0.0, "kein Gras auf dem Dorfplatz")
	assert_lt(_cover_at(images, zone, 210, 95).r, 0.05, "kein Gras im See")


func test_heights_match_the_ground() -> void:
	var zone := Vector2i(-2, 5)
	var images: Dictionary = _images(zone)
	var rect: Rect2 = _data.zone_rect(zone)
	for point: Vector2i in [Vector2i(0, 0), Vector2i(17, 90), Vector2i(128, 128)]:
		var place: Vector2 = rect.position + Vector2(point) * _data.grid_step
		assert_almost_eq((images.heights as Image).get_pixelv(point).r, _sampler.height_at(place.x, place.y), 0.01)


func test_better_profiles_show_more() -> void:
	var previous: float = 0.0
	for profile: GraphicsProfile in Graphics.profiles():
		assert_gt(profile.cover_distance, previous, profile.id)
		previous = profile.cover_distance


func test_lists_hold_every_piece_once_and_far_visible_ones_first() -> void:
	var layer: CoverLayer = load("res://data/world/cover/gras_kurz.tres")
	var whole: Array[PackedFloat32Array] = GroundCover._make_lists(layer, 7000, 1.0, 1.0, 1)
	var quarters: Array[PackedFloat32Array] = GroundCover._make_lists(layer, 7000, 1.0, 1.0, 2)
	assert_eq(whole[0].size() / GroundCover.NUMBERS_PER_PIECE, int(layer.per_square_meter * GroundCover.TILE_SIZE * GroundCover.TILE_SIZE))
	var sum: int = 0
	for part: int in 4:
		var list: PackedFloat32Array = quarters[part]
		sum += list.size()
		var last: float = 0.0
		var is_sorted: bool = true
		var is_inside: bool = true
		for at: int in range(0, list.size(), GroundCover.NUMBERS_PER_PIECE):
			is_sorted = is_sorted and list[at + GroundCover.VANISHES] >= last - 0.00001
			last = list[at + GroundCover.VANISHES]
			is_inside = is_inside and Vector2i(int(list[at + 3] / 8.0), int(list[at + 11] / 8.0)) == Vector2i(part % 2, part / 2)
		assert_true(is_sorted, "Teil %d: sortiert" % part)
		assert_true(is_inside, "Teil %d: nur Stücke aus diesem Viertel" % part)
	assert_eq(sum, whole[0].size(), "kein Stück doppelt oder verloren")


func test_only_growing_pieces_are_drawn() -> void:
	var layer: CoverLayer = load("res://data/world/cover/gras_kurz.tres")
	var list: PackedFloat32Array = GroundCover._make_lists(layer, 7000, 1.0, 1.0, 1)[0]
	var side: int = 64
	var map: PackedByteArray = []
	map.resize(side * side * 4)  # überall 0: nichts wächst
	var bare: int = GroundCover.pick(list, map, side, Vector2.ZERO, Vector3(1, 0, 0)).size()
	assert_lt(bare, list.size() / 100, "auf kahlem Boden (fast) nichts")
	map.fill(255)
	assert_eq(GroundCover.pick(list, map, side, Vector2.ZERO, Vector3(1, 0, 0)).size(), list.size(), "auf der Wiese alles")
	map.fill(128)
	var half: float = float(GroundCover.pick(list, map, side, Vector2.ZERO, Vector3(1, 0, 0)).size()) / list.size()
	assert_between(half, 0.48, 0.58, "bei halbem Bewuchs etwa die Hälfte")


func test_fewer_pieces_far_away() -> void:
	var list: PackedFloat32Array = GroundCover._make_lists(load("res://data/world/cover/gras_weit.tres"), 7003, 1.0, 1.0, 1)[0]
	var all: int = list.size() / GroundCover.NUMBERS_PER_PIECE
	assert_eq(GroundCover._count_until(list, GroundCover.share_at(0.0, 1.0)), all, "nah: alle")
	assert_between(GroundCover._count_until(list, GroundCover.share_at(0.75, 1.0)), 1, all - 1, "weiter weg: ein Teil")
	assert_eq(GroundCover._count_until(list, GroundCover.share_at(1.2, 1.0)), 0, "ausser Reichweite: keines")
