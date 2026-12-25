# Freies Bauen ohne Bauzonen (E-096): überall, wo Platz ist – und klare Gründe, wo nicht.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const BENCH: String = "sitzbank"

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
	Server.get_state(PLAYER_ID).account_id = "aaaaaaaa-0000-4000-8000-000000000001"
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


func _build(building_id: String, spot: Transform3D, for_department: bool = false) -> RequestResult:
	var state: PlayerState = Server.get_state(PLAYER_ID)
	for cost: ItemAmount in GameData.get_building(building_id).costs:
		state.inventory.add(cost.item.id, cost.amount)
	_player.global_position = spot.origin + Vector3(0, 0.1, -4)
	await wait_physics_frames(4)
	return Server.request_build(PLAYER_ID, building_id, spot, for_department)


func test_no_fixed_zones_left() -> void:
	for zone: BuildZone in get_tree().get_nodes_in_group(BuildZone.GROUP):
		assert_false(zone.plot_id.is_empty(), "nur noch Plätze von Abteilungen")


# Viele zufällige Stellen im ganzen Land: Ein guter Teil ist bebaubar, und was die Regel erlaubt, nimmt auch der Server an.
func test_benches_stand_all_over_the_land() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var free: int = 0
	var built: int = 0
	for index: int in 300:
		var spot: Transform3D = _at(random.randf_range(-2500, 2500), random.randf_range(-2500, 2500), random.randf() * TAU)
		if not BuildRules.check_ground(_player, GameData.get_building(BENCH), spot).is_empty():
			continue
		free += 1
		if index % 25 == 0:
			var result: RequestResult = await _build(BENCH, spot)
			built += 1 if result.ok else 0
			if not result.ok:
				assert_eq(result.message, BuildRules.PROBLEM_BLOCKED, "höchstens ein Baum im Weg")
	gut.p("bebaubar: %d von 300, gebaut: %d" % [free, built])
	assert_gt(free, 100)
	assert_gt(built, 2)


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
	assert_true((await _build(BENCH, _at(16, 12))).ok)
	await wait_seconds(0.6)
	assert_false((await _build(BENCH, _at(16.4, 12))).ok)
	assert_true((await _build(BENCH, _at(19, 12))).ok)


func test_limit_per_person() -> void:
	var before: int = GameData.rules.max_buildings
	GameData.rules.max_buildings = 2
	assert_true((await _build(BENCH, _at(16, 12))).ok)
	assert_true((await _build(BENCH, _at(19, 12))).ok)
	var third: RequestResult = await _build(BENCH, _at(22, 12))
	GameData.rules.max_buildings = before
	assert_false(third.ok)


func test_building_for_the_department_anywhere() -> void:
	assert_false((await _build(BENCH, _at(16, 12), true)).ok, "ohne Abteilung geht es nicht")
	Server.raise_stat(PLAYER_ID, "story_chapter", 3)
	assert_true(Server.departments.request_found(PLAYER_ID, {"name": "Pfadi Freiland", "description": "",
		"logo": {"shape": 0, "pattern": 0, "symbol": 0, "colors": [0, 1, 2]}, "tie_colors": [0, 1], "focus": "Bauen", "open": true}).ok)
	assert_true((await _build(BENCH, _at(16, 12), true)).ok)
	var owners: Array = _main.get_node("World/Buildings").get_children().map(func(node: Node) -> String: return String(node.get_meta(&"owner")))
	assert_has(owners, Permissions.department_owner(Server.departments.of_account(Server.get_state(PLAYER_ID).account_id).id))
