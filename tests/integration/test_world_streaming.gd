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
	for path: String in ["GatherPoints/Steine1", "Interactables/LookoutSign", "Interactables/Eule"]:
		var node: Node3D = _world.get_node(path)
		var ground: float = _streamer.height_at(node.global_position.x, node.global_position.z)
		assert_almost_eq(node.global_position.y, ground, 0.01, "%s steht auf dem Boden" % path)
	var location: Node3D = _world.get_node("LookoutLocation")
	assert_almost_eq(location.global_position.y - _streamer.height_at(location.global_position.x, location.global_position.z),
		1.5, 0.01, "Quest-Ort mit ground_offset")


# Häuser und andere Bauten der Zonen dürfen keinen Ort verdecken, an dem jemand steht oder etwas benutzt wird.
func test_buildings_leave_people_and_objects_free() -> void:
	var probe: SphereShape3D = SphereShape3D.new()
	probe.radius = 0.25
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	var checked: int = 0
	_streamer.ensure_loaded_at(Vector3(-20.0, 0, 100))
	await wait_physics_frames(3)
	query.transform = Transform3D(Basis.IDENTITY, _world.ground_position(Vector3(-20.0, 0, 100), 1.0))
	assert_false(_world.get_world_3d().direct_space_state.intersect_shape(query).is_empty(), "Gegenprobe: die Ladenwand wird erkannt")
	for area: Vector3 in [Vector3(0, 0, 115), Vector3(0, 0, -20), Vector3(0, 0, 190)]:
		for side: Vector3 in [Vector3(-20, 0, 0), Vector3(20, 0, 0)]:
			_streamer.ensure_loaded_at(area + side)
		await wait_physics_frames(2)
		for group: String in ["NpcSpots", "Interactables"]:
			for node: Node in _world.get_node(group).get_children():
				var spot: Node3D = node as Node3D
				if spot == null or Vector2(spot.global_position.x - area.x, spot.global_position.z - area.z).length() > 60.0:
					continue
				checked += 1
				query.transform = Transform3D(Basis.IDENTITY, spot.global_position + Vector3(0, 1.0, 0))
				for hit: Dictionary in _world.get_world_3d().direct_space_state.intersect_shape(query):
					var path: String = str((hit.collider as Node).get_path())
					assert_false(path.contains("/Zone"), "%s steht frei (trifft %s)" % [spot.name, path.get_slice("/Zone", 1)])
	assert_gt(checked, 40, "genug Orte geprüft")


func test_player_stuck_in_ground_comes_up() -> void:
	var spot: Vector3 = _world.ground_position(Vector3(30, 0, -14))
	_player.restore_transform(spot - Vector3(0, 2.0, 0), 0.0)
	await wait_physics_frames(3)
	assert_gt(_player.global_position.y, spot.y - 0.3, "wieder oben")


func test_there_is_no_edge() -> void:
	var before: Vector3 = _player.global_position
	_player.restore_transform(_world.ground_position(Vector3(70_000, 0, 0), 0.5), 0.0)
	await wait_physics_frames(3)
	assert_gt(WorldPosition.of(_player.global_position).x, 69_900.0, "früher war nach 62 km Schluss")
	_player.restore_transform(before, 0.0)
	await wait_physics_frames(3)


## height_at liest bei geladenen Zonen die fertigen Dreiecke. Das muss überall dieselbe Höhe geben wie das Rechnen aus dem Gelände.
func test_heights_are_the_same_from_the_loaded_ground() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var checked: int = 0
	var worst: float = 0.0
	for zone: Vector2i in _streamer.loaded_zones():
		var rect: Rect2 = _streamer.zone_result(zone).rect
		for i: int in 200:
			var place: Vector2 = rect.position + Vector2(rng.randf(), rng.randf()) * rect.size
			if i < 2:
				place = rect.position + rect.size * (i * 0.999999)  # Ecken der Zone
			worst = maxf(worst, absf(_streamer.height_at(place.x, place.y) - ZoneBuilder.surface_height(_streamer.sampler, place.x, place.y)))
			checked += 1
	assert_gt(checked, 100)
	assert_lt(worst, 0.001)
