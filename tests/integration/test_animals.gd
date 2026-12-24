# Tiere in der Welt: stehen am richtigen Ort, gehen umher, flüchten, grüssen, kommen und gehen mit der Tageszeit.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node
var _world: GameWorld
var _player: Player
var _clock: WorldClock


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	_clock = _main.get_node("World/Clock")
	_clock.paused = true
	_clock.set_time(0, 9.0)
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _herds() -> Array[AnimalHerd]:
	var result: Array[AnimalHerd] = []
	for node: Node in get_tree().get_nodes_in_group(AnimalHerd.GROUP):
		result.append(node as AnimalHerd)
	return result


func _visit(herd: AnimalHerd, away: float) -> void:
	_player.restore_transform(_world.ground_position(herd.global_position + Vector3(0, 0, away), 0.1), 0.0)
	_player.reset_physics_interpolation()
	await wait_physics_frames(3)


func test_every_species_lives_somewhere() -> void:
	var found: Dictionary[String, bool] = {}
	for herd: AnimalHerd in _herds():
		found[herd.data.id] = true
	for data: AnimalData in GameData.get_all_animals():
		assert_true(found.has(data.id), "%s kommt in der Welt vor" % data.display_name)


func test_all_herds_find_good_ground() -> void:
	var sampler: TerrainSampler = _world.streamer.sampler
	for herd: AnimalHerd in _herds():
		_clock.set_time(0, float(herd.data.from_hour) + 0.5 if herd.data.from_hour != herd.data.to_hour else 12.0)
		await _visit(herd, herd.radius + 12.0)
		herd.update_now()
		var animals: Array[Animal] = herd.animals()
		assert_eq(animals.size(), herd.count, "%s: alle da" % herd.name)
		var places: Dictionary[Vector3, bool] = {}
		for animal: Animal in animals:
			var at: Vector3 = animal.global_position
			places[at.snapped(Vector3.ONE * 0.1)] = true
			var ground: float = _world.streamer.height_at(at.x, at.z)
			match herd.data.home:
				AnimalData.Home.LAND:
					assert_almost_eq(at.y, ground + _world.streamer.path_lift_at(at.x, at.z), 0.05, "%s steht auf Boden, Weg oder Pflaster" % animal.name)
					assert_false(sampler.is_under_lake(at.x, at.z, ground), "%s steht im Trockenen" % animal.name)
					assert_lt(sampler.slope_degrees_at(at.x, at.z), herd.data.max_slope + 0.1, "%s: Hang" % animal.name)
				AnimalData.Home.WATER:
					assert_almost_eq(at.y, sampler.lake_level_at(at.x, at.z), 0.01, "%s schwimmt auf dem Wasser" % animal.name)
					assert_true(sampler.is_under_lake(at.x, at.z, ground), "%s: dort ist See" % animal.name)
				AnimalData.Home.SKY:
					assert_gt(at.y, ground + 20.0, "%s fliegt hoch" % animal.name)
		assert_eq(places.size(), herd.count, "%s: nicht alle am selben Fleck" % herd.name)


func test_herd_appears_and_vanishes() -> void:
	var fox := _world.get_node("Tiere/Fuchs") as AnimalHerd
	_clock.set_time(0, 12.0)
	await _visit(fox, 20.0)
	fox.update_now()
	assert_eq(fox.animals().size(), 0, "Füchse schlafen am Mittag")
	_clock.set_time(0, 20.0)
	fox.update_now()
	assert_eq(fox.animals().size(), 1, "abends unterwegs")
	await _visit(fox, 200.0)
	fox.update_now()
	assert_eq(fox.animals().size(), 0, "niemand in der Nähe")


func test_shy_animal_runs_away_and_calms_down() -> void:
	_clock.set_time(0, 20.0)
	var fox_home := _world.get_node("Tiere/Fuchs") as AnimalHerd
	await _visit(fox_home, 30.0)
	fox_home.update_now()
	var fox: Animal = fox_home.animals()[0]
	var human: Vector3 = fox.global_position + Vector3(4, 0, 0)
	var before: float = fox.global_position.distance_to(human)
	fox.notice_human(human, 0.0)
	assert_eq(fox.state, Animal.State.FLEE, "rennt weg")
	for i: int in 30:
		fox._process(0.1)
	assert_gt(fox.global_position.distance_to(human), before + 6.0)
	for i: int in 60:
		fox._process(0.1)
	assert_ne(fox.state, Animal.State.FLEE, "beruhigt sich wieder")


func test_standing_still_lets_you_come_closer() -> void:
	_clock.set_time(0, 20.0)
	var herd := _world.get_node("Tiere/RehHochsitz") as AnimalHerd
	await _visit(herd, 40.0)
	herd.update_now()
	var deer: Animal = herd.animals()[0]
	var human: Vector3 = deer.global_position + Vector3(deer.data.shy_distance * 0.7, 0, 0)
	deer.notice_human(human, 0.0)
	assert_ne(deer.state, Animal.State.FLEE, "stillstehen: das Reh bleibt")
	deer.notice_human(human, 3.0)
	assert_eq(deer.state, Animal.State.FLEE, "gehen: das Reh flüchtet")


func test_bird_flies_off_and_hedgehog_curls_up() -> void:
	_clock.set_time(0, 10.0)
	var birds := _world.get_node("Tiere/VoegelLager") as AnimalHerd
	await _visit(birds, 25.0)
	birds.update_now()
	var bird: Animal = birds.animals()[0]
	var ground: float = bird.global_position.y
	bird.notice_human(bird.global_position + Vector3(1, 0, 0), 2.0)
	assert_eq(bird.state, Animal.State.FLY)
	for i: int in 10:
		bird._process(0.1)
	assert_eq(bird.current_move(), Animal.FLY)
	assert_gt(bird.global_position.y, ground + 1.0, "in der Luft")
	for i: int in 60:
		bird._process(0.1)
	assert_ne(bird.state, Animal.State.FLY, "wieder gelandet")

	_clock.set_time(0, 22.0)
	var garden := _world.get_node("Tiere/Igel") as AnimalHerd
	await _visit(garden, 15.0)
	garden.update_now()
	var hedgehog: Animal = garden.animals()[0]
	hedgehog.notice_human(hedgehog.global_position + Vector3(1, 0, 0), 2.0)
	assert_eq(hedgehog.current_move(), Animal.REST, "rollt sich ein")
	hedgehog._process(30.0)
	assert_eq(hedgehog.current_move(), Animal.REST, "bleibt eingerollt, solange jemand da ist")
	hedgehog.notice_human(hedgehog.global_position + Vector3(9, 0, 0), 2.0)
	assert_ne(hedgehog.state, Animal.State.FLEE)


func test_dog_greets() -> void:
	_clock.set_time(0, 12.0)
	var home := _world.get_node("Tiere/Blaess") as AnimalHerd
	await _visit(home, 14.0)
	home.update_now()
	var dog: Animal = home.animals()[0]
	dog._start_pause()
	dog.notice_human(dog.global_position + Vector3(2, 0, 0), 1.0)
	assert_eq(dog.current_move(), &"wag", "wedelt")
	assert_eq(dog.state, Animal.State.PAUSE)


func test_pasture_has_no_trees() -> void:
	var sampler: TerrainSampler = _world.streamer.sampler
	assert_true(sampler.is_meadow(-40, -296), "Alpweide")
	assert_false(sampler.is_forest(-40, -296))
	assert_eq(sampler.forest_amount(-40, -296), 0.0, "Gras statt Waldboden")
	assert_false(sampler.is_meadow(-150, -200), "sonst bleibt der Wald")
	for name: String in ["KueheWeide", "Ziegen", "Schafe", "RehHochsitz"]:
		var center: Vector3 = (_world.get_node("Tiere/" + name) as Node3D).global_position
		assert_true(sampler.is_meadow(center.x, center.z), "%s steht auf einer Wiese" % name)
