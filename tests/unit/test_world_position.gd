# Genaue Stellen in der endlosen Welt (scripts/world/world_position.gd).
extends GutTest


func after_each() -> void:
	WorldPosition.origin = Vector2.ZERO


func test_scene_and_world_belong_together() -> void:
	WorldPosition.origin = Vector2(4096, -8192)
	var place: WorldPosition = WorldPosition.of(Vector3(1.5, 20.0, -3.25))
	assert_eq([place.x, place.y, place.z], [4097.5, 20.0, -8195.25])
	assert_eq(place.scene(), Vector3(1.5, 20.0, -3.25))
	WorldPosition.origin = Vector2.ZERO
	assert_eq(place.scene(), Vector3(4097.5, 20.0, -8195.25), "derselbe Ort, von einem anderen Nullpunkt aus gesehen")


func test_centimetres_survive_a_million_kilometres() -> void:
	WorldPosition.origin = Vector2(4096.0 * 244_141, 0.0)
	var here: WorldPosition = WorldPosition.of(Vector3(10.0, 0.0, 0.0))
	var beside: WorldPosition = WorldPosition.of(Vector3(10.01, 0.0, 0.0))
	assert_almost_eq(here.distance_to(beside), 0.01, 0.00001)
	var again: WorldPosition = WorldPosition.from_list(JSON.parse_string(JSON.stringify(beside.to_list(), "", true, true)))
	assert_almost_eq(again.scene().x, 10.01, 0.00001, "auch im Spielstand bleibt die Stelle genau")


func test_flat_places_for_the_save() -> void:
	WorldPosition.origin = Vector2(-4096, 4096)
	var list: Array = WorldPosition.flat_to_list(Vector2(5, 6))
	assert_eq(list, [-4091.0, 4102.0])
	assert_eq(WorldPosition.flat_from_list(list), Vector2(5, 6))


func test_broken_lists_are_refused() -> void:
	for wrong: Variant in [null, [], [1.0, 2.0], ["a", 1.0, 2.0], [NAN, 0.0, 0.0], {"x": 1}]:
		assert_null(WorldPosition.from_list(wrong), str(wrong))
