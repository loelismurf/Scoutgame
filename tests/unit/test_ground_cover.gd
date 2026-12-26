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
	var rect: Rect2 = _data.zone_rect(zone)
	var heights: PackedFloat32Array = ZoneBuilder._height_grid(_sampler, rect, _data.grid_step)
	return CoverMap.build(_sampler, {"rect": rect, "terrain": ZoneBuilder._terrain(_sampler, rect, _data.grid_step, heights)})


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


# Die Stufen lassen nur Stücke weg, die der Shader dort ohnehin ausblendet (Rechnung wie in ground_cover.gdshader).
func test_levels_never_drop_a_visible_piece() -> void:
	for step: int in 60:
		var share: float = step * 0.02
		var part: float = 1.0 - float(GroundCover._level_for(share)) / GroundCover.LEVELS
		for number: int in 21:
			var chance: float = number / 20.0
			var room: float = 1.0 - smoothstep(0.55, 1.0, share + (chance - 0.5) * GroundCover.FADE_SPREAD)
			if room > 0.001:
				assert_lte(chance, part, "Anteil %.2f, Zufallszahl %.2f" % [share, chance])
	assert_eq(GroundCover._level_for(0.0), 0)
	assert_eq(GroundCover._level_for(1.2), GroundCover.LEVELS - 1)
	assert_true(GroundCover.SHADER.code.contains("* %.2f)" % GroundCover.FADE_SPREAD), "gleiche Zahl im Shader")
