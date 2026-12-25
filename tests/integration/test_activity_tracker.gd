# Was der Server unterwegs zählt (scripts/progression/activity_tracker.gd), in der echten Welt.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const LAKE_CENTER := Vector3(210, 0, 95)
const MEADOW := Vector3(0, 0, 60)

var _main: Node
var _world: GameWorld
var _player: Player
var _tracker: ActivityTracker
var _id: int


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	await wait_physics_frames(5)
	_tracker = Server.activity
	_tracker.set_process(false)  # der Test zählt selbst
	_id = Server.get_player_ids()[0]


func before_each() -> void:
	Server.get_state(_id).progression.stats.clear()
	_tracker.clear()


func after_all() -> void:
	_tracker.set_process(true)
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _visit(place: Vector3, seconds: float = 1.0) -> void:
	_player.global_position = place
	_tracker.observe(_id, seconds)


func _stat(key: String) -> int:
	_tracker.flush(_id)
	return Server.get_state(_id).progression.get_stat(key)


func test_walking_counts_but_jumping_to_another_place_does_not() -> void:
	var start: Vector3 = _world.ground_position(MEADOW, 0.1)
	_visit(start)
	_visit(start + Vector3(4, 0, 0))
	_visit(start + Vector3(8, 0, 0))
	_visit(start + Vector3(300, 0, 0))
	assert_eq(_stat("walked_m"), 8)
	assert_eq(_stat("swum_m"), 0)


func test_swimming_and_diving() -> void:
	var level: float = _world.streamer.sampler.lake_level_at(LAKE_CENTER.x, LAKE_CENTER.z)
	var surface := Vector3(LAKE_CENTER.x, level - _player.config.float_depth, LAKE_CENTER.z)
	_visit(surface)
	_visit(surface + Vector3(3, 0, 0))
	assert_eq(_stat("swum_m"), 3)
	assert_eq(_stat("dived_s"), 0, "an der Oberfläche taucht man nicht")
	_visit(surface + Vector3(3, -2, 0), 2.0)
	assert_eq(_stat("dived_s"), 2)
	assert_eq(_stat("walked_m"), 0)


func test_snow_counts_high_up() -> void:
	var peak := Vector3(0, _world.streamer.world_data.snow_height + 5.0, 0)
	_visit(peak)
	_visit(peak + Vector3(5, 0, 0))
	assert_eq(_stat("snow_m"), 5)


func test_stars_only_in_a_clear_night() -> void:
	var clock := get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	var clear: int = -1
	var rainy: int = -1
	for day: int in 200:
		var weather: WeatherData = clock.weather_of_day(day)
		if weather.id in _tracker.config.clear_weathers:
			clear = day
		elif weather.rain > 0.0:
			rainy = day
	var place: Vector3 = _world.ground_position(MEADOW, 0.1)
	clock.set_time(clear, 12.0)
	_visit(place, 60.0)
	assert_eq(_stat("stars_min"), 0, "am Tag")
	clock.set_time(clear, 23.0)
	_visit(place, 60.0)
	assert_eq(_stat("stars_min"), 1)
	clock.set_time(rainy, 23.0)
	_visit(place, 60.0)
	assert_eq(_stat("stars_min"), 1, "Wolken verdecken die Sterne")
	assert_eq(_stat("rain_min"), 1)
	assert_eq(_stat("weathers_seen"), 2)


func test_animals_are_seen_once() -> void:
	var clock := get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	clock.set_time(0, 11.0)
	var herd: AnimalHerd
	for candidate: AnimalHerd in get_tree().get_nodes_in_group(AnimalHerd.GROUP):
		if candidate.is_their_time():
			herd = candidate
	assert_not_null(herd)
	_visit(herd.global_position)
	var seen: int = _stat("animals_seen")
	assert_gt(seen, 0)
	assert_eq(_stat("animal:" + herd.data.id), 1)
	_visit(herd.global_position)
	assert_eq(_stat("animals_seen"), seen)
