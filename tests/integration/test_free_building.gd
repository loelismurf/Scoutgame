# Bauen auf eigenem Grund (E-155): auf dem eigenen Grundstück und beim Heim der eigenen Abteilung. Und klare Gründe, wo es nicht geht.
extends GutTest

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const BENCH: String = "sitzbank"
const ACCOUNT: String = "aaaaaaaa-0000-4000-8000-000000000001"
## Eine ebene Wiese am Waldrand.
const MEADOW := Vector2(-86, 46)

var _main: Node
var _world: GameWorld
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	Server.get_state(PLAYER_ID).account_id = ACCOUNT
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


func _at(x: float, z: float, turn: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), _world.ground_position(Vector3(x, 0, z)))


func _problem(building_id: String, x: float, z: float) -> String:
	return BuildRules.check_ground(_player, GameData.get_building(building_id), _at(x, z))


func _build(building_id: String, spot: Transform3D) -> RequestResult:
	var state: PlayerState = Server.get_state(PLAYER_ID)
	for cost: ItemAmount in GameData.get_building(building_id).costs:
		state.inventory.add(cost.item.id, cost.amount)
	_player.global_position = spot.origin + Vector3(0, 0.1, -4)
	await wait_physics_frames(4)
	return Server.request_build(PLAYER_ID, building_id, spot)


func test_no_fixed_zones_left() -> void:
	for zone: BuildZone in get_tree().get_nodes_in_group(BuildZone.GROUP):
		assert_false(zone.plot_id.is_empty(), "nur noch Plätze von Abteilungen")


func _plot(owner_text: String, building_id: String = "grundstueck_eigenheim") -> HomePlot:
	return TestPlot.place(get_tree(), owner_text, Vector3(MEADOW.x, 0, MEADOW.y), 8, 1, building_id)


# Viele zufällige Stellen im ganzen Land: Das Gelände taugt oft, aber gebaut wird nur auf eigenem Grund.
func test_no_benches_on_public_land() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var free: int = 0
	for index: int in 300:
		var spot: Transform3D = _at(random.randf_range(-2500, 2500), random.randf_range(-2500, 2500), random.randf() * TAU)
		if not BuildRules.check_ground(_player, GameData.get_building(BENCH), spot).is_empty():
			continue
		free += 1
		if index % 50 == 0:
			assert_eq((await _build(BENCH, spot)).message, BuildRules.PROBLEM_NOT_YOURS)
	assert_gt(free, 100)
	assert_eq((await _build(BENCH, _at(MEADOW.x, MEADOW.y))).message, BuildRules.PROBLEM_NOT_YOURS, "ohne Grundstück auch hier nicht")


func test_only_on_your_own_plot() -> void:
	_plot("player:" + ACCOUNT)
	assert_true((await _build(BENCH, _at(MEADOW.x, MEADOW.y))).ok, "auf dem eigenen Grundstück")
	assert_false((await _build(BENCH, _at(MEADOW.x - 14, MEADOW.y))).ok, "daneben nicht")


func test_reasons_where_it_does_not_work() -> void:
	assert_string_contains(_problem(BENCH, 0, 14), "Weg")
	var planner: WildPlanner = _world.streamer.sampler.planner
	var village: SettlementPlan = planner.settlements_in(Rect2(600, -1500, 1500, 3000))[0]
	assert_ne(_problem(BENCH, village.center.x + 5, village.center.y + 5), "", "Dorfmitte bleibt frei")
	var lot: SettlementPlan.Lot = village.lots[village.lots.size() - 1]
	assert_ne(_problem(BENCH, lot.place.x, lot.place.y), "", "auch wo das Haus erst später kommt")
	var lake: TerrainHill = _world.streamer.sampler.lakes_in(Rect2(-3000, -3000, 6000, 6000))[0]
	assert_string_contains(_problem(BENCH, lake.center.x, lake.center.y), "nass")
	var eule: Node3D = _main.get_node("World/Interactables/Eule")
	assert_ne(_problem(BENCH, eule.global_position.x + 0.8, eule.global_position.z), "", "der Eule nicht vor die Füsse")
	var floating: Transform3D = _at(16, 12).translated(Vector3(0, 3, 0))
	assert_string_contains(BuildRules.check_ground(_player, GameData.get_building(BENCH), floating), "Boden")


func test_big_buildings_need_flatter_ground_than_the_camp() -> void:
	var tower: BuildingData = GameData.get_building("aussichtsturm")
	var steep: int = 0
	for index: int in 200:
		if BuildRules.check_ground(_player, tower, _at(-450 + (index % 20) * 45, -450 + floorf(index / 20.0) * 90)).contains("steil"):
			steep += 1
	assert_gt(steep, 5, "am Hang kippt der Turm")


func test_two_buildings_do_not_overlap() -> void:
	_plot("player:" + ACCOUNT)
	assert_true((await _build(BENCH, _at(MEADOW.x, MEADOW.y))).ok)
	await wait_seconds(0.6)
	assert_false((await _build(BENCH, _at(MEADOW.x + 0.4, MEADOW.y))).ok)
	assert_true((await _build(BENCH, _at(MEADOW.x + 3, MEADOW.y))).ok)


func test_limit_per_person() -> void:
	_plot("player:" + ACCOUNT)
	var before: int = GameData.rules.max_buildings
	GameData.rules.max_buildings = 2
	assert_true((await _build(BENCH, _at(MEADOW.x - 3, MEADOW.y))).ok)
	assert_true((await _build(BENCH, _at(MEADOW.x, MEADOW.y))).ok)
	var third: RequestResult = await _build(BENCH, _at(MEADOW.x + 3, MEADOW.y))
	GameData.rules.max_buildings = before
	assert_false(third.ok)


func test_building_at_the_home_of_the_department() -> void:
	Server.raise_stat(PLAYER_ID, "story_chapter", 3)
	assert_true(Server.departments.request_found(PLAYER_ID, {"name": "Pfadi Freiland", "description": "",
		"logo": {"shape": 0, "pattern": 0, "symbol": 0, "colors": [0, 1, 2]}, "tie_colors": [0, 1], "focus": "Bauen", "open": true}).ok)
	var owner_text: String = Permissions.department_owner(Server.departments.of_account(ACCOUNT).id)
	_plot(owner_text, "grundstueck_pfadiheim")
	assert_true((await _build(BENCH, _at(MEADOW.x, MEADOW.y))).ok, "Mitglieder bauen beim Pfadiheim")
	var owners: Array = _main.get_node("World/Buildings").get_children().map(func(node: Node) -> String: return String(node.get_meta(&"owner")))
	assert_eq(owners.count(owner_text), 2, "Grundstück und Bank gehören der Abteilung")


# Ein zweites Eigenheim gibt es, wenn das erste ganz ausgebaut ist, und es kostet fünfmal so viel.
func test_second_plot_after_the_last_stage() -> void:
	var data := GameData.get_building("grundstueck_eigenheim") as HomePlotData
	var owner_text: String = "player:" + ACCOUNT
	var first: HomePlot = _plot(owner_text)
	assert_false(HomeService.may_add_plot(get_tree(), data.kind, owner_text))
	assert_eq(HomeService.plot_to_move(get_tree(), data.kind, owner_text), first, "vorher zieht man damit um")
	first.set_project(first.get_project().merged({"stage": GameData.home_config.max_stage()}, true))
	assert_true(HomeService.may_add_plot(get_tree(), data.kind, owner_text))
	assert_null(HomeService.plot_to_move(get_tree(), data.kind, owner_text))
	var costs: Array[ItemAmount] = HomeService.stake_costs(get_tree(), data, owner_text)
	for index: int in costs.size():
		assert_eq(costs[index].amount, data.costs[index].amount * 5, costs[index].item.id)
	var spot: Transform3D = await _free_site(data)
	var inventory: Inventory = Server.get_state(PLAYER_ID).inventory
	for cost: ItemAmount in costs:
		inventory.remove(cost.item.id, inventory.count(cost.item.id))
		inventory.add(cost.item.id, cost.amount - 1)
	assert_false(Server.request_build(PLAYER_ID, data.id, spot).ok, "knapp zu wenig Material")
	for cost: ItemAmount in costs:
		inventory.add(cost.item.id, 1)
	var result: RequestResult = Server.request_build(PLAYER_ID, data.id, spot)
	assert_true(result.ok, result.message)
	assert_eq(inventory.count("holz"), 0, "alles bezahlt")
	var plots: Array[HomePlot] = HomeService.plots_of(get_tree(), owner_text)
	assert_eq(plots.size(), 2)
	assert_eq(plots[0], first, "das erste bleibt das erste")
	assert_eq(plots[1].stage(), 1)
	assert_false(Server.request_build(PLAYER_ID, data.id, spot).ok, "ein drittes gibt es nicht")
	assert_true(Server.request_build(PLAYER_ID, data.id, spot, null, plots[1].object_id()).ok, "umziehen kann man jedes")
	assert_eq(HomeService.plots_of(get_tree(), owner_text).size(), 2)
	assert_true(Server.homes.request_action(PLAYER_ID, "leave", plots[1], null).ok)
	assert_eq(inventory.count("holz"), floori(costs[0].amount * GameData.rules.dismantle_refund_ratio + 0.001), "Anteil vom bezahlten Preis zurück")


# Sucht eine Stelle fürs zweite Grundstück und stellt die Figur dorthin.
func _free_site(data: HomePlotData) -> Transform3D:
	for index: int in 900:
		var at := Vector3(-440 + (index % 30) * 29.0, 0, -440 + floorf(index / 30.0) * 29.0)
		var placement: Transform3D = HomeRules.snap_site(data, at, index % 4)
		var site: HomeRules.Site = HomeRules.check_site(get_tree(), data, placement)
		if site.problem.is_empty():
			_player.restore_transform(_world.ground_position(placement.origin, 0.3), 0.0)
			await wait_physics_frames(20)
			if HomeRules.check_site(get_tree(), data, placement).problem.is_empty():
				return placement
	fail_test("kein Platz gefunden")
	return Transform3D()
