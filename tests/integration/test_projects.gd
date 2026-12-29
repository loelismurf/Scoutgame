# Gemeinsames Bauen (Block D): Waldhütte mit Etappen, Mithelfen mit Freigabe, Beitragsliste,
# Belohnung nach eigenem Beitrag (auch für Abwesende), Abbauen, Speichern, Abteilungs-Lagerplatz.
extends GutTest

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const OWNER: int = Server.LOCAL_PLAYER_ID
const HELPER: int = 2
const SMALL_HELPER: int = 3

## Eine ebene Wiese am Waldrand.
const MEADOW := Vector2(-86, 46)

var _main: Node
var _player: Player
var _figures: Dictionary = {}


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(4)
	TestPlot.place(get_tree(), "player:acc_owner", Vector3(MEADOW.x, 0, MEADOW.y), 6)
	await wait_physics_frames(6)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	Server.departments.clear()
	for site: Node in get_tree().get_nodes_in_group(BuildProject.GROUP):
		Server.forget_building(String(site.get_meta(&"object_id")))
	await wait_physics_frames(2)
	_setup(OWNER, _player, "acc_owner", "Fuchs")
	for player_id: int in [HELPER, SMALL_HELPER]:
		if not _figures.has(player_id):
			var figure := Node3D.new()
			_main.add_child(figure)
			_figures[player_id] = figure
		_setup(player_id, _figures[player_id], "acc_%d" % player_id, ["", "", "Dachs", "Eule"][player_id])


func _setup(player_id: int, figure: Node3D, account_id: String, name: String) -> void:
	Server.register_player(player_id, figure)
	var state: PlayerState = Server.get_state(player_id)
	state.account_id = account_id
	state.pfadiname = name
	state.needs.load_from_dict({})
	for item_id: String in ["holz", "bretter", "seil", "stein"]:
		state.inventory.remove(item_id, state.inventory.count(item_id))


func _give_level(player_id: int, level: int) -> void:
	var progression: Progression = Server.get_state(player_id).progression
	var skills: Array[String] = ["baukunst"]
	while progression.skill_level("baukunst") < level:
		progression.add_xp(50, skills)


func _spot(place: Vector2 = MEADOW) -> Vector3:
	return (_main.get_node("World") as GameWorld).ground_position(Vector3(place.x, 0, place.y))


func _stand_near(position: Vector3) -> void:
	for player_id: int in [HELPER, SMALL_HELPER]:
		(_figures[player_id] as Node3D).global_position = position + Vector3(0, 0, -4.5)
	_player.global_position = position + Vector3(0, 0.2, 4.5)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _place_hut(place: Vector2 = MEADOW, offset: Vector3 = Vector3.ZERO) -> BuildProject:
	var center: Vector3 = _spot(place) + offset
	await _stand_near(center)
	_give_level(OWNER, 4)
	var result: RequestResult = Server.request_build(OWNER, "waldhuette", Transform3D(Basis(), center))
	assert_true(result.ok, "Baustelle eingerichtet: %s" % result.message)
	await wait_physics_frames(2)
	return get_tree().get_first_node_in_group(BuildProject.GROUP) as BuildProject


func _fill_stage(player_id: int, site: BuildProject) -> void:
	var building: BuildingData = site.get_building()
	var state: PlayerState = Server.get_state(player_id)
	for item_id: String in ProjectService.missing_for(building, site.get_project()):
		var still: int = int(ProjectService.missing_for(building, site.get_project())[item_id])
		state.inventory.add(item_id, still)
		Server.projects.request_donate(player_id, site, item_id, still)


func _work_stage(player_id: int, site: BuildProject) -> void:
	var stage_before: int = int(site.get_project()["stage"])
	while int(site.get_project().get("stage", 0)) == stage_before and not site.is_done():
		assert_true(Server.projects.request_work(player_id, site).ok)


func test_skill_level_needed() -> void:
	var center: Vector3 = _spot()
	await _stand_near(center)
	Server.get_state(OWNER).progression.load_from_dict({})
	assert_false(Server.request_build(OWNER, "waldhuette", Transform3D(Basis(), center)).ok, "Baukunst Stufe 4 nötig")
	assert_eq(get_tree().get_nodes_in_group(BuildProject.GROUP).size(), 0)


func test_stages_grow_in_the_world() -> void:
	var site: BuildProject = await _place_hut()
	assert_not_null(site)
	assert_eq(String(site.get_meta(&"owner")), Permissions.player_owner("acc_owner"))
	assert_false((site.get_node("Model/Stage1_Foundation") as Node3D).visible, "Baustelle: noch nichts gebaut")
	assert_true((site.get_node("Geruest") as Node3D).visible, "Gerüst steht")
	assert_false(Server.projects.request_work(OWNER, site).ok, "erst Material, dann Arbeit")
	Server.get_state(OWNER).inventory.add("stein", 10)
	assert_true(Server.projects.request_donate(OWNER, site, "stein", 10).ok)
	assert_eq(Server.get_state(OWNER).inventory.count("stein"), 4, "nur so viel wie nötig genommen")
	Server.get_state(OWNER).inventory.add("bretter", 2)
	assert_false(Server.projects.request_donate(OWNER, site, "bretter", 2).ok, "Bretter braucht das Fundament nicht")
	_fill_stage(OWNER, site)
	_work_stage(OWNER, site)
	assert_eq(int(site.get_project()["stage"]), 1, "Etappe 2: Rahmen")
	assert_true((site.get_node("Model/Stage1_Foundation") as Node3D).visible, "Fundament steht jetzt")
	assert_eq(site.get_node("Model/Stage1_Foundation").process_mode, Node.PROCESS_MODE_INHERIT, "mit Kollision")
	assert_false((site.get_node("Model/Stage2_Frame") as Node3D).visible)


func test_helpers_need_permission_and_get_rewarded_by_share() -> void:
	var site: BuildProject = await _place_hut()
	Server.get_state(HELPER).inventory.add("stein", 2)
	assert_false(Server.projects.request_donate(HELPER, site, "stein", 2).ok, "ohne Freigabe kein Mithelfen")
	assert_false(Server.projects.request_set_access(HELPER, site, Permissions.ACCESS_ALL).ok, "nur der Besitzer gibt frei")
	assert_true(Server.projects.request_set_access(OWNER, site, Permissions.ACCESS_DEPARTMENT).ok)
	assert_false(Server.projects.request_donate(HELPER, site, "stein", 2).ok, "nicht in derselben Abteilung")
	Server.raise_stat(OWNER, "story_chapter", 3)
	Server.departments.request_found(OWNER, {"name": "Pfadi Tannzapfen", "description": "",
		"logo": {"shape": 0, "pattern": 0, "symbol": 0, "colors": [0, 1, 2]}, "tie_colors": [0, 1], "focus": "Bauen", "open": true})
	Server.departments.request_join(HELPER, Server.departments.of_account("acc_owner").id)
	assert_true(Server.projects.request_donate(HELPER, site, "stein", 2).ok, "gleiche Abteilung darf helfen")
	assert_true(Server.projects.request_set_access(OWNER, site, Permissions.ACCESS_ALL).ok)
	Server.get_state(SMALL_HELPER).inventory.add("holz", 1)
	assert_true(Server.projects.request_donate(SMALL_HELPER, site, "holz", 1).ok, "alle dürfen helfen")
	assert_false(Server.request_dismantle(OWNER, site).ok, "mit fremder Hilfe nicht allein abreissen")
	# Eule (kleiner Beitrag) geht nach Hause, bevor die Hütte fertig ist.
	Server.remove_player(SMALL_HELPER)
	var helper_xp_before: int = Server.get_state(HELPER).progression.skill_progress("baukunst").x
	for stage_index: int in site.get_building().stages.size():
		_fill_stage(OWNER, site)
		_work_stage(HELPER if stage_index % 2 == 0 else OWNER, site)
	assert_true(site.is_done(), "fertig gebaut")
	assert_false((site.get_node("Geruest") as Node3D).visible, "Gerüst weg")
	assert_true((site.get_node("Ehrentafel") as Node3D).visible, "Ehrentafel hängt")
	var names: String = (site.get_node("Ehrentafel/Names") as Label3D).text
	for name: String in ["Fuchs", "Dachs", "Eule"]:
		assert_string_contains(names, name, "Ehrentafel nennt %s" % name)
	var share_of: Dictionary = ProjectService.shares(site.get_project())
	assert_lt(float(share_of["acc_3"]), GameData.projects.min_share, "Eule unter 5 %")
	assert_gt(Server.get_state(HELPER).progression.get_stat("projects_built"), 0, "Dachs belohnt")
	assert_gt(Server.get_state(HELPER).progression.skill_progress("baukunst").x + 1000, helper_xp_before, "XP bekommen")
	assert_true(site.get_project()["pending_rewards"].has("acc_3"), "Eule war weg: Belohnung wartet")
	var waiting: int = int(site.get_project()["pending_rewards"]["acc_3"])
	assert_eq(waiting, GameData.projects.points_per_item * GameData.projects.xp_per_point, "nur Beitrag, kein Bonus unter 5 %")
	Server.register_player(SMALL_HELPER, _figures[SMALL_HELPER])
	Server.restore_player(SMALL_HELPER, "acc_3", {})
	assert_false(site.get_project()["pending_rewards"].has("acc_3"), "beim Einloggen ausbezahlt")
	assert_eq(Server.get_state(SMALL_HELPER).progression.get_stat("projects_built"), 1)


func test_save_and_restore_site() -> void:
	var site: BuildProject = await _place_hut()
	_fill_stage(OWNER, site)
	_work_stage(OWNER, site)
	Server.get_state(OWNER).inventory.add("holz", 5)
	Server.projects.request_donate(OWNER, site, "holz", 5)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Server.describe_building(site)))
	Server.forget_building(saved["object_id"])
	await wait_physics_frames(2)
	var restored := Server.restore_building(saved) as BuildProject
	assert_not_null(restored, "Baustelle wieder da")
	assert_eq(int(restored.get_project()["stage"]), 1, "Etappe gemerkt")
	assert_eq(int(restored.get_project()["delivered"]["holz"]), 5, "gebrachtes Material gemerkt")
	assert_true((restored.get_node("Model/Stage1_Foundation") as Node3D).visible)
	assert_true(Server.projects.request_work(OWNER, restored).ok == false, "Rahmen braucht noch Material")
	Server.get_state(OWNER).inventory.remove("holz", Server.get_state(OWNER).inventory.count("holz"))
	assert_true(Server.request_dismantle(OWNER, restored).ok, "allein gebaut: abreissen erlaubt")
	assert_eq(Server.get_state(OWNER).inventory.count("holz"), 15, "Material der Etappen + Gebrachtes zurück")


func test_department_plot_builds_for_the_department() -> void:
	Server.raise_stat(OWNER, "story_chapter", 3)
	Server.departments.request_found(OWNER, {"name": "Pfadi Tannzapfen", "description": "",
		"logo": {"shape": 0, "pattern": 0, "symbol": 0, "colors": [0, 1, 2]}, "tie_colors": [0, 1], "focus": "Bauen", "open": true})
	var department: Department = Server.departments.of_account("acc_owner")
	var plot := _main.get_node("World/Interactables/PlotDachs") as Node3D
	var center: Vector3 = plot.global_position + plot.global_basis * Vector3(1.2, 0, 1.2)
	await _stand_near(center)
	_give_level(OWNER, 4)
	assert_false(Server.request_build(OWNER, "waldhuette", Transform3D(Basis(), center)).ok, "Platz gehört noch niemandem")
	Server.departments.request_choose_plot(OWNER, "platz_dachs")
	assert_true(Server.request_build(OWNER, "waldhuette", Transform3D(Basis(), center)).ok, "auf dem eigenen Lagerplatz")
	var site: BuildProject = get_tree().get_first_node_in_group(BuildProject.GROUP) as BuildProject
	assert_eq(String(site.get_meta(&"owner")), Permissions.department_owner(department.id), "gehört der Abteilung")
	Server.departments.request_join(HELPER, department.id)
	Server.get_state(HELPER).inventory.add("stein", 1)
	assert_true(Server.projects.request_donate(HELPER, site, "stein", 1).ok, "Mitglieder helfen ohne extra Freigabe")
	Server.get_state(SMALL_HELPER).inventory.add("stein", 1)
	assert_false(Server.projects.request_donate(SMALL_HELPER, site, "stein", 1).ok, "Fremde nicht")
	for stage_index: int in site.get_building().stages.size():
		_fill_stage(OWNER, site)
		_work_stage(HELPER, site)
	assert_true(site.is_done())
	var last: Dictionary = department.chronicle[-1]
	assert_eq(last["kind"], DepartmentRegistry.CHRONICLE_BUILDING, "fertiger Bau steht in der Abteilungschronik")
	assert_string_contains(String(last["text"]), "Dachs", "mit allen, die geholfen haben")
