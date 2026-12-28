# Heime im ganzen Land (E-097): ohne Dorf und ohne Strasse, auch im Tannental – und klare Gründe, wo es nicht geht.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _world: GameWorld
var _player: Player
var _home: HomePlotData
var _club: HomePlotData


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	(_world.get_node("Clock") as WorldClock).paused = true
	_world.streamer.set_load_distance(100.0)
	_home = GameData.get_building("grundstueck_eigenheim")
	_club = GameData.get_building("grundstueck_pfadiheim")
	Server.get_state(ME).account_id = "ich"
	await wait_physics_frames(8)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func after_each() -> void:
	for node: Node in _main.get_node("World/Buildings").get_children():
		if String(node.get_meta(&"owner")) != Permissions.OWNER_WORLD:
			Server.forget_building(String(node.get_meta(&"object_id")))
	await wait_physics_frames(2)


func _site_at(data: HomePlotData, x: float, z: float, turn: int = 0) -> HomeRules.Site:
	return HomeRules.check_site(get_tree(), data, HomeRules.snap_site(data, _world.ground_position(Vector3(x, 0, z)), turn))


func _go(x: float, z: float) -> void:
	_player.restore_transform(_world.ground_position(Vector3(x, 0, z), 0.3), 0.0)
	for attempt: int in 100:
		await wait_physics_frames(5)
		if not _world.streamer.is_refreshing() and _world.streamer.loaded_zones().size() >= 4:
			return


func _clear_trees(place: Vector3, reach: float) -> void:
	for tree: HarvestSpot in Server.harvest_field().spots_near(place, reach):
		Server.harvest_field()._set_state(tree.id, {"phase": HarvestField.Phase.CLEARED, "stage": 0, "time_left": 600.0, "yaw": 0.0, "position": tree.transform.origin})
	await wait_physics_frames(3)


# /haus führt zum eigenen Grundstück.
func _go_home(plot: HomePlot) -> void:
	Server.get_state(Server.LOCAL_PLAYER_ID).quest_log.load_from_dict({"completed": [TravelService.CONFIG.after_quest]})
	var before: Transform3D = _player.global_transform
	assert_true(Server.travel.request_home(Server.LOCAL_PLAYER_ID).ok)
	assert_lt(_player.global_position.distance_to(plot.gate_position()), 3.0, "/haus führt vor das eigene Gartentor")
	_player.restore_transform(before.origin, 0.0)
	await wait_physics_frames(3)


# Steckt auf der ersten passenden Stelle in diesem Raster ein Eigenheim ab. wants_path: mit oder ohne Weg.
func _stake(from: Vector2, step: float, wants_path: bool) -> HomePlot:
	for index: int in 900:
		var x: float = from.x + (index % 30) * step
		var z: float = from.y + floorf(index / 30.0) * step
		var land := HomeRules.Site.new()
		var placement: Transform3D = HomeRules.snap_site(_home, Vector3(x, 0, z), index % 4)
		HomeRules.check_land(_world.streamer.sampler, _home, placement, land, [])
		if not land.problem.is_empty() or land.path.is_empty() == wants_path:
			continue
		await _go(x, z)
		await _clear_trees(placement.origin, _home.side())
		if not HomeRules.check_site(get_tree(), _home, placement).problem.is_empty():
			continue
		for cost: ItemAmount in _home.costs:
			Server.get_state(ME).inventory.add(cost.item.id, cost.amount)
		var result: RequestResult = Server.request_build(ME, _home.id, placement)
		assert_true(result.ok, result.message)
		return HomeService.plot_of(get_tree(), "player:ich")
	return null


func _assert_stands_on(plot: HomePlot) -> void:
	await _go(plot.global_position.x + 5.0, plot.global_position.z + 5.0)
	await wait_physics_frames(40)
	for corner: Vector2 in [plot.rect().position, plot.rect().end, plot.rect().get_center()]:
		assert_almost_eq(_world.streamer.height_at(corner.x, corner.y), plot.global_position.y, 0.01, "eben")
	assert_true(_player.is_on_floor(), "steht auf dem Rasen")
	assert_almost_eq(_player.global_position.y, plot.global_position.y, 0.1)


# Zufällige Stellen: Ein guter Teil des Landes taugt, auch fern der Dörfer und im Tannental.
func test_plots_fit_all_over_the_land() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for area: Array in [["ganzes Land", 2500.0], ["Tannental", 450.0]]:
		for data: HomePlotData in [_home, _club]:
			var reasons: Dictionary[String, int] = {}
			var count: int = 150
			var alone: int = 0
			var started: int = Time.get_ticks_msec()
			for index: int in count:
				var site: HomeRules.Site = _site_at(data, random.randf_range(-area[1], area[1]), random.randf_range(-area[1], area[1]))
				var reason: String = "geht" if site.problem.is_empty() or site.problem.contains("oden:") else site.problem
				reasons[reason] = reasons.get(reason, 0) + 1
				if reason == "geht" and site.village == null:
					alone += 1
			gut.p("%s, %s (%.1f ms je Stelle): %s" % [area[0], data.display_name, float(Time.get_ticks_msec() - started) / count, reasons])
			assert_gt(alone, 5, "%s, %s: ohne Dorf in der Nähe" % [area[0], data.display_name])


func test_the_camp_fits_on_much_of_the_land() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for area: Array in [["ganzes Land", 2500.0, 150], ["Tannental", 450.0, 250]]:
		var free: int = 0
		for index: int in 600:
			var spot: Vector3 = _world.ground_position(Vector3(random.randf_range(-area[1], area[1]), 0, random.randf_range(-area[1], area[1])))
			if BuildRules.check_ground(_player, GameData.get_building("lagerplatz"), Transform3D(Basis(), spot)).is_empty():
				free += 1
		gut.p("%s, Lagerplatz: %d von 600" % [area[0], free])
		assert_gt(free, area[2])


func test_home_far_from_any_village_and_road() -> void:
	var plot: HomePlot = await _stake(Vector2(700, -900), 40.0, false)
	assert_not_null(plot)
	assert_eq(plot.get_project().path.size(), 0, "keine Strasse, also kein Weg")
	await _assert_stands_on(plot)


func test_home_in_the_tannental_with_a_path() -> void:
	var plot: HomePlot = await _stake(Vector2(-440, -440), 29.0, true)
	await _go_home(plot)
	assert_not_null(plot)
	assert_false(_world.streamer.sampler.is_wild(plot.global_position.x, plot.global_position.z))
	assert_eq(plot.get_project().path.size(), 2, "ein Weg führt zur Strasse")
	await _assert_stands_on(plot)
	# Direkt am Zaun ändert sich beim Umziehen der Boden, dort steht darum nichts.
	var bench: BuildingData = GameData.get_building("sitzbank")
	var beside := Transform3D(Basis(), _world.ground_position(plot.global_position + Vector3(_home.side() * 0.5 + 3.0, 0, 0)))
	assert_ne(BuildRules.check_placement(_player, bench, beside, "ich"), "")
	# Ein Ort der endlosen Geschichte weicht an den Rand aus.
	var inside := Vector2(plot.global_position.x + 1.0, plot.global_position.z)
	assert_false(plot.rect().grow(StorySites.PLOT_GAP - 0.1).has_point(StorySites.place_of(get_tree(), inside)))


func test_reasons_where_it_does_not_work() -> void:
	assert_ne(_site_at(_home, 0, 0).problem, "", "nicht auf dem Weg beim Pfadiheim")
	var eule: Node3D = _main.get_node("World/Interactables/Eule")
	assert_ne(_site_at(_home, eule.global_position.x, eule.global_position.z).problem, "")
	assert_string_contains(_site_at(_home, _world.streamer.world_data.half_extent() - 5.0, 0).problem, "Welt")
	var routes: int = 0
	for npc: Node in get_tree().get_nodes_in_group(Npc.GROUP):
		for route: PackedVector2Array in (npc as Npc).daily_routes():
			routes += 1
			for index: int in route.size():
				assert_ne(_site_at(_home, route[index].x, route[index].y).problem, "", "%s kommt hier vorbei" % npc.name)
	assert_gt(routes, 20)


func test_a_building_nearby_blocks_the_plot() -> void:
	var plot: HomePlot = await _stake(Vector2(700, -900), 40.0, false)
	var spot: Transform3D = plot.global_transform
	Server.forget_building(plot.object_id())
	await wait_physics_frames(5)
	assert_eq(HomeRules.check_site(get_tree(), _home, spot).problem, "")
	var bench: BuildingData = GameData.get_building("sitzbank")
	Server._spawn_building(_main.get_node("World/Buildings"), bench, spot.translated(Vector3(11, 0, 0)), Uuid.v4(), "player:du")
	assert_string_contains(HomeRules.check_site(get_tree(), _home, spot).problem, "steht schon")


func _object(spot: Transform3D) -> RequestResult:
	for cost: ItemAmount in GameData.get_building("sitzbank").costs:
		Server.get_state(ME).inventory.add(cost.item.id, cost.amount)
	_player.global_position = spot.origin + Vector3(0, 0.1, -2)
	await wait_physics_frames(4)
	return Server.request_build(ME, "sitzbank", spot)


# E-098: Bauten aus dem Baumenü gehen auf öffentlichem Land, beim eigenen Heim und beim Heim der eigenen Abteilung.
func test_objects_on_own_and_joined_plots_only() -> void:
	var plot: HomePlot = await _stake(Vector2(700, -900), 40.0, false)
	await _go(plot.global_position.x, plot.global_position.z)
	var inside := Transform3D(Basis(), plot.global_position + Vector3(3, 0, 3))
	var bench_of := func() -> Array[Node3D]: return BuildRules.objects_in(get_tree(), plot.rect())

	assert_true((await _object(inside)).ok, "beim eigenen Eigenheim")
	assert_eq(String(bench_of.call()[0].get_meta(&"owner")), "player:ich")
	var on_fence := Transform3D(Basis(), plot.global_position + Vector3(_home.side() * 0.5, 0, -3))
	assert_false((await _object(on_fence)).ok, "nicht halb auf dem Zaun")
	var cell: Vector2 = HomeGrid.cell_center(plot.cells(), HomeGrid.cell_of(plot.cells(), 3.0, 3.0))
	var under := Transform3D(Basis(), plot.from_grid(Vector3(cell.x, HomeGrid.floor_y(0), cell.y)))
	var floors: Array = GameData.homes.all_elements().filter(func(element: HomeElementData) -> bool:
		return element.snap == HomeElementData.Snap.FLOOR and not plot.slots_of(element, under).is_empty())
	assert_string_contains(HomeRules.check_piece(plot, floors[0], under), "steht schon", "kein Boden über der Bank")
	assert_false(Server.homes.request_action(ME, "leave", plot, null).ok, "zuerst den Garten räumen")
	_player.global_position = inside.origin + Vector3(0, 0.1, -2)
	await wait_physics_frames(2)
	assert_true(Client.may_modify(bench_of.call()[0]))
	assert_true(Server.request_dismantle(ME, bench_of.call()[0]).ok)
	await wait_physics_frames(3)

	plot.set_meta(&"owner", "player:fremd")
	assert_string_contains((await _object(inside)).message, "jemand anderem", "fremdes Eigenheim")

	var club := Department.new()
	club.id = "abt9"
	club.name = "Pfadi Test"
	club.members = {"du": {"name": "Du", "role": "abteilungsleitung", "joined_at": 0}}
	Server.departments.restore(club.to_dict())
	plot.set_meta(&"owner", "department:abt9")
	assert_string_contains((await _object(inside)).message, "jemand anderem", "Verein, dem man nicht beigetreten ist")
	club.members["ich"] = {"name": "Ich", "role": "mitglied", "joined_at": 0}
	Server.departments.restore(club.to_dict())
	assert_true((await _object(inside)).ok, "Verein, dem man beigetreten ist")
	assert_eq(String(bench_of.call()[0].get_meta(&"owner")), "department:abt9", "gehört dem Verein")
	assert_true(Server.request_dismantle(ME, bench_of.call()[0]).ok, "jedes Mitglied räumt wieder auf")


func test_foreign_department_places_are_closed() -> void:
	var zone: BuildZone = get_tree().get_first_node_in_group(BuildZone.GROUP)
	var spot := Transform3D(Basis(), _world.ground_position(zone.global_position + Vector3(2, 0, 2)))
	assert_string_contains(BuildRules.check_placement(_player, GameData.get_building("sitzbank"), spot, "niemand"), "Abteilung")
