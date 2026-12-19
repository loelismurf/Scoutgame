# Welt «Tannental» im Spiel: Zonen laden um die Figur, entladen weit weg, Spielobjekte stehen auf dem Boden.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node
var _world: GameWorld
var _streamer: WorldStreamer
var _player: Player


func before_each() -> void:
	SaveSession.enabled = false
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_streamer = _world.streamer
	_player = _main.get_node("Player")
	await wait_physics_frames(2)


func after_each() -> void:
	_main.free()
	SaveSession.enabled = true


func test_zone_under_the_player_is_loaded_at_once() -> void:
	assert_true(_streamer.is_loaded_at(_player.global_position))
	await wait_physics_frames(15)
	assert_true(_player.is_on_floor(), "Figur steht auf dem Gelände")


func test_far_away_zones_load_and_old_ones_unload() -> void:
	_streamer.set_load_distance(100.0)
	var far: Vector3 = _world.ground_position(Vector3(-400, 0, 400), 0.1)
	_player.restore_transform(far, 0.0)
	await wait_process_frames(3)  # Zonen lädt der WorldStreamer im normalen Bild-Takt
	assert_true(_streamer.is_loaded_at(far), "neue Zone sofort da")
	assert_false(_streamer.loaded_zones().has(Vector2i(3, 0)), "Zone am anderen Ende ist entladen")
	assert_true(_player.is_on_floor() or _player.global_position.y > far.y - 0.5, "nicht durchgefallen")


func test_gameplay_objects_stand_on_the_ground() -> void:
	for path: String in ["GatherPoints/Steine1", "Interactables/LookoutSign", "BuildZone", "Interactables/Eule"]:
		var node: Node3D = _world.get_node(path)
		var ground: float = _streamer.height_at(node.global_position.x, node.global_position.z)
		assert_almost_eq(node.global_position.y, ground, 0.01, "%s steht auf dem Boden" % path)
	var location: Node3D = _world.get_node("LookoutLocation")
	assert_almost_eq(location.global_position.y - _streamer.height_at(location.global_position.x, location.global_position.z),
		1.5, 0.01, "Quest-Ort mit ground_offset")


func test_player_stuck_in_ground_comes_up() -> void:
	var spot: Vector3 = _world.ground_position(Vector3(30, 0, -14))
	_player.restore_transform(spot - Vector3(0, 2.0, 0), 0.0)
	await wait_physics_frames(3)
	assert_gt(_player.global_position.y, spot.y - 0.3, "wieder oben")


func test_world_edge_stops_the_player() -> void:
	var edge: Vector3 = _world.ground_position(Vector3(600, 0, 0), 0.5)
	_player.restore_transform(edge, 0.0)
	await wait_physics_frames(3)
	assert_lt(_player.global_position.x, 512.0, "unsichtbare Grenze am Rand")
