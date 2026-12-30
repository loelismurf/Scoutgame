# Baumhaus, Aussichtsturm und Leiter: Bauplatz am Baumhaus-Baum, Etappen mit Kosten, Begehen und Klettern.
extends GutTest

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
## Der Weg auf den Turm: Treppen links und rechts im Wechsel, von der Eingangsseite (-Z) aus gesehen.
const TOWER_ROUTE: Array[Vector2] = [
	Vector2(-0.93, -2.6), Vector2(-0.93, 1.35), Vector2(0.93, 1.35), Vector2(0.93, -1.35), Vector2(-0.93, -1.35),
	Vector2(-0.93, 1.35), Vector2(0.93, 1.35), Vector2(0.93, -1.35), Vector2(-0.93, -1.35), Vector2(-0.93, 1.9),
]

var _main: Node
var _player: Player
var _tree: BuildAnchor


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_tree = _main.get_node("World/Nature/BaumhausBaum1") as BuildAnchor
	await wait_physics_frames(10)
	Server.get_state(PLAYER_ID).account_id = "acc_builder"  # Besitzer der Bauten
	var skills: Array[String] = ["baukunst"]
	while Server.get_state(PLAYER_ID).progression.skill_level("baukunst") < 8:
		Server.grant_xp(PLAYER_ID, 200, skills)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	for site: Node in get_tree().get_nodes_in_group(BuildProject.GROUP):
		Server.forget_building(String(site.get_meta(&"object_id")))
	await wait_physics_frames(2)


func _stand_at(position: Vector3) -> void:
	_player.restore_transform(position + Vector3(0, 0.1, 0), 0.0)
	await wait_physics_frames(6)


func _site() -> BuildProject:
	return get_tree().get_first_node_in_group(BuildProject.GROUP) as BuildProject


func _build_until(site: BuildProject, stage_count: int) -> void:
	var state: PlayerState = Server.get_state(PLAYER_ID)
	for index: int in stage_count:
		for item_id: String in ProjectService.missing_for(site.get_building(), site.get_project()):
			var still: int = int(ProjectService.missing_for(site.get_building(), site.get_project())[item_id])
			state.inventory.add(item_id, still)
			var donated: RequestResult = Server.projects.request_donate(PLAYER_ID, site, item_id, still)
			assert_true(donated.ok, "Material gebracht: %s" % donated.message)
		var stage: int = int(site.get_project()["stage"])
		while not site.is_done() and int(site.get_project()["stage"]) == stage:
			state.needs.load_from_dict({})  # ausgeruht: Hier geht es nicht um Energie
			if not Server.projects.request_work(PLAYER_ID, site).ok:
				fail_test("Arbeiten an Etappe %d nicht möglich" % stage)
				return


# Läuft mit gedrückter Vorwärts-Taste zu einem Punkt (nur waagrecht gemessen).
func _walk_to(target: Vector3) -> bool:
	var rig: CameraRig = _player.get_node("CameraRig")
	var arrived: bool = false
	for frame: int in 240:
		var way: Vector3 = target - _player.global_position
		way.y = 0.0
		if way.length() < 0.15:
			arrived = true
			break
		rig.snap_to_target(atan2(-way.x, -way.z))
		Input.action_press("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	return arrived


func _climb_to_end() -> void:
	for frame: int in 300:
		if not _player.is_climbing():
			break
		await get_tree().physics_frame
	await wait_physics_frames(20)


func test_treehouse_needs_a_treehouse_tree() -> void:
	await _stand_at(_tree.to_global(Vector3(0, 0, -5)))
	var beside: Transform3D = _tree.placement().translated(Vector3(3, 0, 0))
	var refused: RequestResult = Server.request_build(PLAYER_ID, "baumhaus", beside)
	assert_false(refused.ok, "neben dem Baum geht es nicht")
	assert_string_contains(refused.message, "Baumhaus-Baum")
	var turned: Transform3D = _tree.placement().rotated_local(Vector3.UP, 0.8)
	assert_false(Server.request_build(PLAYER_ID, "baumhaus", turned).ok, "verdreht auch nicht")
	assert_true(Server.request_build(PLAYER_ID, "baumhaus", _tree.placement()).ok, "genau am Baum")
	await wait_physics_frames(2)
	assert_eq(String(_site().get_meta(&"owner")), Permissions.player_owner(Server.get_state(PLAYER_ID).account_id))
	assert_false(Server.request_build(PLAYER_ID, "baumhaus", _tree.placement()).ok, "der Baum ist besetzt")
	var removed: RequestResult = Server.request_dismantle(PLAYER_ID, _site())
	assert_true(removed.ok, removed.message)
	await wait_physics_frames(2)
	assert_false(_tree.is_occupied(), "nach dem Abbauen wieder frei")


func test_preview_snaps_to_the_tree() -> void:
	var placer: BuildPlacer = _player.get_node("BuildPlacer") as BuildPlacer
	await _stand_at((_main.get_node("World") as GameWorld).ground_position(Vector3(0, 0, 8)))
	placer.start(GameData.get_building("baumhaus"))
	await wait_physics_frames(3)
	assert_string_contains(placer.problem(), "Baumhaus-Baum", "Hinweis, solange kein Baum da ist")
	await _stand_at(_tree.to_global(Vector3(0, 0, -5)))
	assert_eq(placer.problem(), "")
	assert_true((placer.get("_placement") as Transform3D).is_equal_approx(_tree.placement()), "rastet am Baum ein")
	assert_true(placer.get("_valid"), "Bauen erlaubt")
	placer.cancel()


func test_climb_up_and_down_the_ladder() -> void:
	await _stand_at(_tree.to_global(Vector3(3.7, 0, -1.25)))
	assert_true(Server.request_build(PLAYER_ID, "baumhaus", _tree.placement()).ok)
	var site: BuildProject = _site()
	var interactor: Interactor = _player.get_node("Interactor") as Interactor
	_build_until(site, 1)
	await wait_physics_frames(5)
	assert_true(interactor.current_target == null or interactor.current_target.prompt_text != "Hinaufklettern",
		"ohne Plattform noch keine Leiter")
	_build_until(site, 1)
	await wait_physics_frames(5)
	assert_eq(interactor.current_target.prompt_text, "Hinaufklettern")
	interactor.try_interact()
	assert_true(_player.is_climbing())
	await _climb_to_end()
	assert_almost_eq(site.to_local(_player.global_position).y, 3.5, 0.1, "steht auf der Plattform")
	assert_true(_player.is_on_floor())
	assert_eq(interactor.current_target.prompt_text, "Hinunterklettern")
	interactor.try_interact()
	await _climb_to_end()
	assert_lt(site.to_local(_player.global_position).y, 0.5, "wieder unten")
	interactor.try_interact()
	await wait_physics_frames(20)
	_player.global_position += Vector3(6, 0, 0)
	await wait_physics_frames(2)
	assert_false(_player.is_climbing(), "wer versetzt wird, klettert nicht weiter")


func test_tower_can_be_climbed_to_the_platform() -> void:
	TestPlot.place(get_tree(), "player:acc_builder", Vector3(-86, 0, 46), 6)
	await wait_physics_frames(4)
	var center: Vector3 = (_main.get_node("World") as GameWorld).ground_position(Vector3(-86, 0, 46))
	await _stand_at(center + Vector3(-0.93, 0, -4))
	assert_true(Server.request_build(PLAYER_ID, "aussichtsturm", Transform3D(Basis(), center)).ok)
	var site: BuildProject = _site()
	_build_until(site, site.get_building().stages.size())
	assert_true(site.is_done())
	await wait_physics_frames(3)
	assert_eq((site.get_node("Interactable") as Interactable).prompt_text, "Aussichtsturm ansehen")
	for point: Vector2 in TOWER_ROUTE:
		assert_true(await _walk_to(center + Vector3(point.x, 0, point.y)), "kommt bis %s" % point)
	assert_almost_eq(_player.global_position.y - center.y, 8.3, 0.1, "oben auf der Plattform")
