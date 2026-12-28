# Was auf der Karte entdeckt ist: Felder, Zusammenlegen, Speichern und das Nebelbild.
extends GutTest


func test_marking_reveals_a_circle() -> void:
	var map := ExploredMap.new()
	assert_true(map.is_empty())
	assert_true(map.mark(Vector2(10, -20), 110.0), "etwas Neues")
	assert_false(map.mark(Vector2(10, -20), 110.0), "dasselbe noch einmal")
	assert_true(map.knows(Vector2(10, -20)))
	assert_true(map.knows(Vector2(-70, -20)))
	assert_false(map.knows(Vector2(200, -20)))
	assert_almost_eq(map.count() * ExploredMap.CELL * ExploredMap.CELL, PI * 110.0 * 110.0, 6000.0, "ungefähr ein Kreis")


func test_works_across_chunks_and_far_away() -> void:
	var map := ExploredMap.new()
	for place: Vector2 in [Vector2.ZERO, Vector2(-1024, 1024), Vector2(-50_000, 61_000)]:
		map.mark(place, 100.0)
		for side: Vector2 in [Vector2(60, 60), Vector2(-60, 60), Vector2(60, -60), Vector2(-60, -60)]:
			assert_true(map.knows(place + side), "%s" % (place + side))
	assert_true(map.knows_any(Rect2(-1200, 900, 300, 300)))
	assert_false(map.knows_any(Rect2(3000, 3000, 256, 256)))
	assert_true(map.knows_any(Rect2(-50_176, 60_416, 1024, 1024)), "ganzer Block")


func test_survives_saving_and_ignores_rubbish() -> void:
	var map := ExploredMap.new()
	map.mark(Vector2(-300, 700), 200.0)
	var copy := ExploredMap.new()
	copy.load_from_dict(JSON.parse_string(JSON.stringify(map.to_dict())))
	assert_eq(copy.count(), map.count())
	assert_eq(copy.to_dict(), map.to_dict())
	copy.load_from_dict({"0,0": "zu kurz", "x": 3, "1,2,3": ""})
	assert_true(copy.is_empty())
	copy.load_from_dict(null)
	assert_true(copy.is_empty())


func test_merging_keeps_both() -> void:
	var one := ExploredMap.new()
	var two := ExploredMap.new()
	one.mark(Vector2.ZERO, 100.0)
	two.mark(Vector2(150, 0), 100.0)
	assert_true(one.merge(two))
	assert_false(one.merge(two), "nichts Neues mehr")
	assert_true(one.knows(Vector2(-60, 0)) and one.knows(Vector2(220, 0)))


func test_fog_is_opaque_only_where_nobody_was() -> void:
	var map := ExploredMap.new()
	map.mark_rect(Rect2(0, 0, 64, 32))
	var image: Image = map.fog_image(Vector2i(-1, -1), Vector2i(4, 3))
	assert_eq(image.get_pixel(1, 1).a, 0.0)
	assert_eq(image.get_pixel(2, 1).a, 0.0)
	assert_eq(image.get_pixel(3, 1).a, 1.0)
	assert_eq(image.get_pixel(1, 0).a, 1.0)
