# Pfadiheime und Eigenheime im laufenden Spiel: abstecken, bauen, benutzen, umziehen, speichern.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
const OTHER: int = 77

var _main: Node
var _world: GameWorld
var _player: Player
var _planner: WildPlanner
var _club: HomePlotData
var _home: HomePlotData
var _plot: HomePlot
var _messages: Array[String] = []


func before_all() -> void:
	SaveSession.enabled = false
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	(_world.get_node("Clock") as WorldClock).paused = true
	_world.streamer.set_load_distance(100.0)
	await wait_physics_frames(2)
	_planner = _world.streamer.sampler.planner
	_club = GameData.get_building("grundstueck_pfadiheim")
	_home = GameData.get_building("grundstueck_eigenheim")
	Server.player_notified.connect(func(_id: int, text: String) -> void: _messages.append(text))
	Server.get_state(ME).account_id = "ich"
	for id: String in ["holz", "bretter", "stein", "stoff", "naegel", "seil"]:
		Server.get_state(ME).inventory.add(id, 99)


func after_all() -> void:
	_main.free()
	Server.reset()
	SaveSession.enabled = true


func _village(number: int) -> SettlementPlan:
	var found: Array[SettlementPlan] = _planner.settlements_in(Rect2(-2560, -2560, 5120, 5120)).filter(
		func(plan: SettlementPlan) -> bool: return plan.founded_day == 0)
	return found[number]


func _go(place: Vector3) -> void:
	_player.restore_transform(_world.ground_position(place, 0.3), 0.0)
	await wait_physics_frames(5)
	for attempt: int in 100:
		await wait_physics_frames(5)
		if not _world.streamer.is_refreshing() and _world.streamer.loaded_zones().size() >= 4:
			break


# Sucht im Dorf einen erlaubten Platz (Bäume im Weg werden gefällt) und stellt die Figur dorthin.
func _find_site(plan: SettlementPlan, data: HomePlotData, moving: HomePlot = null) -> Transform3D:
	var reach: float = plan.radius + GameData.home_config.village_reach - 6.0
	var spots: Array[Vector2] = []
	for x: float in range(-reach, reach, 6.0):
		for z: float in range(-reach, reach, 6.0):
			if Vector2(x, z).length() < reach:
				spots.append(plan.center + Vector2(x, z))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(plan.center) < b.distance_squared_to(plan.center))
	await _go(Vector3(plan.center.x + 3.0, 0, plan.center.y + 4.0))
	for spot: Vector2 in spots:
		for turn: int in 4:
			var placement: Transform3D = HomeRules.snap_site(data, Vector3(spot.x, 0, spot.y), turn)
			var site := HomeRules.Site.new()
			HomeRules.check_land(_world.streamer.sampler, data, placement, site, [])
			var problem: String = HomeRules.check_site(get_tree(), data, placement, moving).problem
			if not site.path.is_empty() and (problem.is_empty() or problem.begins_with("Zuerst roden")):
				await _go(Vector3(spot.x, 0, spot.y))
				for tree: HarvestSpot in Server.harvest_field().spots_near(placement.origin, data.side()):
					Server.harvest_field()._set_state(tree.id, {"phase": HarvestField.Phase.CLEARED, "stage": 0, "time_left": 600.0, "yaw": 0.0, "position": WorldPosition.of(tree.place())})
				await wait_physics_frames(3)
				site = HomeRules.check_site(get_tree(), data, placement, moving)
				if site.problem.is_empty() and not site.path.is_empty():
					return placement
	return Transform3D()


func _found_department() -> Department:
	var department := Department.new()
	department.id = "abt1"
	department.name = "Abteilung Falkenstein"
	department.members = {"ich": {"name": "Ich", "role": "abteilungsleitung", "joined_at": 0}, "du": {"name": "Du", "role": "mitglied", "joined_at": 0}}
	department.cash = _club.cash_cost
	Server.departments.restore(department.to_dict())
	return Server.departments.get_department("abt1")


func test_1_needs_space_and_a_department() -> void:
	await _go(Vector3(0, 0, 0))
	assert_false(Server.request_build(ME, _home.id, Transform3D(Basis(), _player.global_position)).ok, "nicht auf dem Weg beim Falkennest")
	assert_false(Server.request_build(ME, _club.id, Transform3D(Basis(), _player.global_position)).ok, "ohne Abteilung kein Pfadiheim")


func test_2_stake_out_in_a_village() -> void:
	_found_department()
	var plan: SettlementPlan = _village(0)
	var placement: Transform3D = await _find_site(plan, _club)
	var wood: int = Server.get_state(ME).inventory.count("holz")
	Server.departments.get_department("abt1").cash = _club.cash_cost - 1
	assert_false(Server.request_build(ME, _club.id, placement).ok, "die Vereinskasse reicht nicht")
	assert_eq(Server.get_state(ME).inventory.count("holz"), wood, "dann wird auch kein Material genommen")
	Server.departments.get_department("abt1").cash = _club.cash_cost + 5
	var result: RequestResult = Server.request_build(ME, _club.id, placement)
	assert_true(result.ok, "abstecken: %s" % [_messages.slice(-2)])
	_plot = HomeService.plot_of(get_tree(), "department:abt1")
	assert_not_null(_plot)
	assert_eq(Server.departments.get_department("abt1").cash, 5, "bezahlt aus der Vereinskasse")
	assert_eq(_plot.cells(), _club.cells)
	assert_false(HomeRooms.has_storey(_plot, 0), "abgesteckt ist noch kein Erdgeschoss")
	assert_lt(Server.get_state(ME).inventory.count("holz"), wood, "kostet Holz")
	assert_eq(_plot.get_project().village, plan.id())
	await _go(_plot.global_position)
	for corner: Vector2 in [_plot.rect().position, _plot.rect().end, _plot.rect().get_center()]:
		assert_almost_eq(_world.streamer.height_at(corner.x, corner.y), _plot.global_position.y, 0.01, "eben")
	var path: PackedVector2Array = _world.streamer.sampler.lots.values()[0].path.points
	assert_lt(Vector2(_plot.gate_position().x, _plot.gate_position().z).distance_to(path[0]), 0.1, "der Weg beginnt am Gartentor")
	var halfway: Vector2 = path[0].lerp(path[1], 0.4)
	assert_gt(_world.path_lift_at(_world.ground_position(Vector3(halfway.x, 0, halfway.y))), 0.0, "ein Weg führt zur Strasse")
	assert_eq(Server.harvest_field().spots_near(_plot.global_position, 10.0).size(), 0, "auf dem Grundstück wächst nichts mehr")
	await wait_physics_frames(30)
	assert_true(_player.is_on_floor(), "steht auf dem Rasen")
	assert_almost_eq(_player.global_position.y, _plot.global_position.y, 0.1)


func test_3_several_homes_in_the_same_village() -> void:
	var plan: SettlementPlan = _village(0)
	var placement: Transform3D = await _find_site(plan, _home)
	assert_true(Server.request_build(ME, _home.id, placement).ok, "Eigenheim im gleichen Dorf: %s" % [_messages.slice(-2)])
	for account: String in ["du", "sie"]:  # zwei weitere Leute
		var spot: Transform3D = await _find_site(plan, _home)
		var site: HomeRules.Site = HomeRules.check_site(get_tree(), _home, spot)
		assert_eq(site.problem, "", account)
		spot.origin.y = site.height
		var other: HomePlot = Server._spawn_building(_plot.get_parent(), _home, spot, Uuid.v4(), "player:" + account)
		other.set_project({"stage": 1, "name": "Bei " + account, "village": plan.id(), "path": Array(site.path).map(func(point: Vector2) -> Array: return [point.x, point.y])})
		assert_ne(HomeRules.check_site(get_tree(), _home, spot).problem, "", "derselbe Platz ist jetzt besetzt")
	assert_eq(get_tree().get_nodes_in_group(HomePlot.GROUP).size(), 4)


func test_4_every_blueprint_piece_follows_the_rules() -> void:
	await _go(_plot.global_position + Vector3(12.5, 0, -12.5))
	Engine.physics_ticks_per_second = 400  # hier wird nur gewartet, bis die Physik jedes Möbel kennt
	Engine.max_physics_steps_per_frame = 1
	for id: String in GameData.homes.blueprints:
		var blueprint: Dictionary = GameData.homes.blueprints[id]
		_plot.get_project()["stage"] = int(blueprint.stage)
		var problems: Array[String] = []
		for entry: Array in blueprint.pieces:
			var element: HomeElementData = GameData.homes.get_element(entry[0])
			var place: Transform3D = HomeService.blueprint_place(_plot, entry)
			var problem: String = HomeRules.check_piece(_plot, element, place, false)
			if problem.is_empty() and not element.is_structure():
				await wait_physics_frames(1)
				problem = HomeRules.check_piece(_plot, element, place)
			if not problem.is_empty():
				problems.append("%s %s: %s" % [entry[0], entry.slice(1), problem])
			Server.homes._place(_plot, element, place)
		assert_eq(problems.size(), 0, "%s:\n%s" % [id, "\n".join(problems)])
		var kinds: Array[String] = HomeRooms.kinds_in(_plot)
		gut.p("%s: %d Teile, Räume %s" % [id, _plot.pieces.size(), kinds])
		if id == "pfadiheim":
			for kind: String in ["hoeck", "verkleiden", "essraum", "kueche", "bibliothek", "schlafraum", "bad", "estrich", "werkstatt", "vorratskeller"]:
				assert_has(kinds, kind)
		for piece: HomePiece in _plot.pieces.values():
			Server.homes._remove(piece)
		await wait_physics_frames(2)
		assert_eq(_plot.pieces.size(), 0)
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8


func test_5_blueprint_costs_material_from_the_storage() -> void:
	await _go(_plot.global_position + Vector3(12.5, 0, -12.5))
	_plot.set_project(_plot.get_project().merged({"stage": 1}, true))
	assert_false(Server.homes.request_action(ME, "blueprint", _plot, "pfadiheim").ok, "zu wenig Material")
	var department: Department = Server.departments.get_department("abt1")
	department.storage = GameData.homes.blueprint_costs("pfadiheim", 1, GameData.home_config, HomePlotData.Kind.CLUB).duplicate()
	department.cash = GameData.homes.blueprint_cash("pfadiheim", 1, GameData.home_config, HomePlotData.Kind.CLUB)
	assert_true(Server.homes.request_action(ME, "blueprint", _plot, "pfadiheim").ok, str(_messages.slice(-2)))
	assert_eq(_plot.pieces.size(), GameData.homes.blueprints["pfadiheim"].pieces.size())
	assert_eq(_plot.stage(), 4)
	assert_eq(department.cash, 0, "die Ausbaustufen zahlt die Vereinskasse")
	for level: int in GameData.home_config.stage_levels:
		assert_true(HomeRooms.has_storey(_plot, level), "Geschoss %d steht" % level)
	assert_true(_plot.get_project().rooms.has("verkleiden"), "Räume sind vermerkt")
	assert_true(department.chronicle.any(func(entry: Dictionary) -> bool: return "Pfadiheim" in str(entry)), "Chronik")
	await wait_physics_frames(5)


func test_6_walk_from_cellar_to_attic() -> void:
	for step: Array in [[-1, 6, 6], [0, 7, 6], [1, 6, 6]]:  # Geschoss und Feld vor der Treppe
		var turned := Basis(Vector3.UP, _plot.global_rotation.y)
		var start: Vector2 = HomeGrid.cell_center(14, Vector2i(step[1], step[2]))
		var from: Vector3 = _plot.from_grid(turned * Vector3(start.x, HomeGrid.floor_y(step[0]) + 0.05, start.y))
		_player.restore_transform(from, 0.0)
		await wait_physics_frames(20)
		assert_almost_eq(_player.global_position.y, _plot.global_position.y + HomeGrid.floor_y(step[0]), 0.1, "steht im Geschoss %d" % step[0])
		var way: Vector3 = turned * Vector3(0, 0, 1)
		for frame: int in 260:
			_player.velocity = Vector3(way.x * 3.0, _player.velocity.y, way.z * 3.0)
			_player.move_and_slide()
			await wait_physics_frames(1)
			if _player.global_position.y > _plot.global_position.y + HomeGrid.floor_y(step[0] + 1) - 0.02 and (_player.global_position - from).dot(way) > 5.2:
				break
		assert_almost_eq(_player.global_position.y, _plot.global_position.y + HomeGrid.floor_y(step[0] + 1), 0.12, "oben im Geschoss %d" % (step[0] + 1))


func test_7_use_things() -> void:
	var lamp: HomePiece = null
	var station: bool = false
	for piece: HomePiece in _plot.pieces.values():
		if piece.element.use == "lamp" and lamp == null:
			lamp = piece
		if piece.element.use == "craft:werkbank":
			_player.restore_transform(piece.global_position - piece.global_basis.z * 1.2, 0.0)
			await wait_physics_frames(3)
			station = Server._is_near_station(ME, "werkbank")
	assert_true(station, "an der Werkbank im Keller kann man herstellen")
	_player.restore_transform(lamp.global_position + Vector3.DOWN * 2.8, 0.0)
	Client.home("lamp", lamp)
	assert_true(bool(lamp.get_meta(&"project").off), "Licht aus")
	watch_signals(Events)
	for piece: HomePiece in _plot.pieces.values():
		if piece.element.use in ["look", "camp", "book:fuchs"]:
			piece._on_used(_player)
	assert_signal_emitted(Events, "look_requested")
	assert_signal_emitted(Events, "camp_requested")
	assert_signal_emitted_with_parameters(Events, "book_requested", ["fuchs"])
	(_main.get_node("HUD") as Hud).close_panel()


func test_8_build_and_dismantle_by_hand() -> void:
	var sofa: HomeElementData = GameData.homes.get_element("heim_sofa_rot")
	await _go(_plot.global_position + Vector3(11, 0, -11))
	# Quer zum Grundstück: Neben dem Sofa steht der Fahnenmast, egal wie das Grundstück gedreht ist.
	var place := Transform3D(_plot.global_basis.rotated(Vector3.UP, PI * 0.5), _plot.from_grid(Vector3(9.0, 0, -9.0)))
	Server._states[OTHER] = PlayerState.new(OTHER, 30)
	Server.get_state(OTHER).account_id = "fremd"
	Server._player_nodes[OTHER] = _player
	assert_false(Server.request_build(OTHER, sofa.id, place).ok, "Fremde bauen nicht")
	Server.get_state(OTHER).account_id = "du"
	Server.departments.get_department("abt1").storage = {"holz": 50, "bretter": 50, "stoff": 50, "naegel": 50}
	assert_true(Server.request_build(OTHER, sofa.id, place).ok, "jedes Mitglied baut, Material aus dem Lager: %s" % [_messages.slice(-1)])
	await wait_physics_frames(2)
	assert_false(Server.request_build(ME, sofa.id, place).ok, "da steht schon eines")
	var built: HomePiece = null
	for piece: HomePiece in _plot.pieces.values():
		if piece.element == sofa and piece.global_position.is_equal_approx(place.origin):
			built = piece
	var before: Dictionary = Server.departments.get_department("abt1").storage.duplicate()
	assert_true(Server.request_dismantle(ME, built).ok)
	assert_ne(Server.departments.get_department("abt1").storage, before, "Material zurück im Lager")
	assert_false(Server.request_dismantle(ME, _plot).ok, "ein Pfadiheim reisst man nicht ab")
	Server.remove_player(OTHER)


# Höckzimmer, Verkleidungsraum und Bilderbuch-Ecke gibt es nur im Verein.
func test_8b_club_rooms_only_for_clubs() -> void:
	var own: HomePlot = HomeService.plot_of(get_tree(), "player:ich")
	var table: HomeElementData = GameData.homes.get_element("heim_sitzungstisch_warm")
	assert_eq(HomeRules.check_piece(own, table, own.global_transform, false), "Das gibt es nur im Pfadiheim.")
	assert_ne(HomeRules.check_piece(_plot, table, _plot.global_transform, false), "Das gibt es nur im Pfadiheim.")
	var home_rooms: Array = GameData.homes.rooms_for(HomePlotData.Kind.HOME).map(func(room: Dictionary) -> String: return room.id)
	for id: String in ["hoeck", "verkleiden", "bibliothek"]:
		assert_does_not_have(home_rooms, id)
	assert_true(HomePanel.matching("sitzungstisch", 0, HomePlotData.Kind.HOME).is_empty(), "steht nicht im Katalog")
	assert_false(HomePanel.matching("sitzungstisch", 0, HomePlotData.Kind.CLUB).is_empty())


# Alle zahlen ein: bei der Kiste neben dem Gartentor, aber nur Mitglieder.
func test_8c_club_chest_takes_material_and_batzen() -> void:
	var state: PlayerState = Server.get_state(ME)
	var department: Department = Server.departments.get_department("abt1")
	var chest: ClubChest = _plot.get_children().filter(func(node: Node) -> bool: return node is ClubChest)[0]
	assert_true(chest.serves(department))
	assert_false(chest.serves(Department.new()), "andere Abteilungen nicht")
	await _go(chest.global_position + _plot.global_basis.z * 1.5)
	state.progression.add_batzen(30)
	var before: int = department.cash
	var own: int = state.progression.batzen
	assert_true(Server.departments.request_donate(ME, 20).ok, str(_messages.slice(-1)))
	department = Server.departments.get_department("abt1")
	assert_eq(department.cash, before + 20)
	assert_eq(state.progression.batzen, own - 20)
	assert_false(Server.departments.request_donate(ME, own).ok, "mehr als man hat")
	assert_false(Server.departments.request_donate(ME, -5).ok, "nichts herausnehmen")
	state.inventory.add("stein", 5)
	assert_true(Server.departments.request_deposit(ME, "stein", 5).ok, str(_messages.slice(-1)))
	state.inventory.add("sternenlaterne", 1)
	assert_false(Server.homes.request_action(ME, "deposit", _plot, "sternenlaterne").ok, "gehört nur dieser Person")
	assert_eq(state.inventory.count("sternenlaterne"), 1)
	state.inventory.add("stein", 1)
	assert_true(Server.homes.request_action(ME, "deposit", _plot, "stein").ok, "Baumaterial geht")
	await _go(_plot.global_position + Vector3(80, 0, 0))
	assert_false(Server.departments.request_donate(ME, 1).ok, "nicht aus der Ferne")


# Das Baumenü zeigt, was am Ort der Figur geht.
func test_8d_build_menu_depends_on_the_place() -> void:
	var tent: BuildingData = GameData.get_building("lagerzelt")
	var sewing: BuildingData = GameData.get_building("naehtisch")
	var bench: BuildingData = GameData.get_building("sitzbank")
	var camp := CampState.new()
	assert_eq(BuildPlace.at(get_tree(), Server.get_state(ME), _plot.global_position), BuildPlace.Kind.HOME)
	assert_eq(BuildPlace.at(get_tree(), Server.get_state(ME), _plot.global_position + Vector3(60, 0, 0)), BuildPlace.Kind.OPEN)
	for row: Array in [[BuildPlace.Kind.OPEN, false, false, false], [BuildPlace.Kind.CAMP, true, false, true], [BuildPlace.Kind.HOME, false, true, true]]:
		assert_eq(BuildPlace.offers(row[0], tent, camp), row[1], "Zelt: Ort %d" % row[0])
		assert_eq(BuildPlace.offers(row[0], sewing, camp), row[2], "Nähtisch: Ort %d" % row[0])
		assert_eq(BuildPlace.offers(row[0], bench, camp), row[3], "Bank: Ort %d" % row[0])
	var away := Transform3D(Basis(), _world.ground_position(_plot.global_position + Vector3(40, 0, 0)))
	assert_ne(BuildRules._check_owners(get_tree(), sewing, away, "ich", null), "", "der Server lehnt den Nähtisch im Freien ab")


func test_9_save_load_and_move() -> void:
	var saved: Array = JSON.parse_string(JSON.stringify(Server.get_buildings_data()))
	var count: int = _plot.pieces.size()
	var slot_count: int = _plot.slots.size()
	for entry: Dictionary in saved:
		Server.forget_building(entry.object_id)
	await wait_physics_frames(3)
	assert_eq(_world.streamer.sampler.lots.size(), 0, "Boden wieder frei")
	saved.reverse()  # Bauteile vor dem Grundstück: die Reihenfolge darf egal sein
	for entry: Dictionary in saved:
		Server.restore_building(entry)
	_plot = HomeService.plot_of(get_tree(), "department:abt1")
	assert_eq(_plot.pieces.size(), count, "alle Teile wieder da")
	assert_eq(_plot.slots.size(), slot_count)
	# Umzug in ein anderes Dorf
	var goal: SettlementPlan = _village(1)
	var placement: Transform3D = await _find_site(goal, _club, _plot)
	var piece: HomePiece = _plot.pieces.values()[0]
	var offset: Vector3 = piece.global_position - _plot.global_position
	assert_true(Server.request_build(ME, _club.id, placement).ok, "umziehen: %s" % [_messages.slice(-2)])
	assert_eq(_plot.get_project().village, goal.id())
	assert_true((piece.global_position - _plot.global_position).is_equal_approx(offset), "alles kommt mit")
	assert_eq(get_tree().get_nodes_in_group(HomePlot.GROUP).size(), 4, "kein zweites Pfadiheim")
	await _go(_plot.global_position + Vector3(12, 0, -12))
	assert_almost_eq(_player.global_position.y, _plot.global_position.y, 0.15)


func test_placer_and_panel() -> void:
	var hud := _main.get_node("HUD") as Hud
	await _go(_plot.global_position + Vector3(9, 0, -10))
	hud._open_build_menu()
	var panel := hud.get_open_panel() as HomePanel
	assert_not_null(panel, "auf dem eigenen Grundstück öffnet B das Heim-Fenster")
	for page: String in HomePanel.PAGES:
		panel.page = page
		panel.refresh()
		await wait_process_frames(2)
	panel.page = "build"
	panel.refresh()
	(panel.find_child("Objects", true, false) as Button).pressed.emit()
	assert_is(hud.get_open_panel(), BuildMenuPanel, "«Andere Bauten» öffnet das Baumenü")
	Events.home_requested.emit(_plot)
	assert_gt(HomePanel.matching("sofa", 0).size(), 3, "Suche")
	panel.element_chosen.emit(GameData.homes.get_element("heim_hecke"))
	var placer := _player.get_node("HomePlacer") as HomePlacer
	assert_true(_player.is_building())
	await wait_physics_frames(5)
	assert_ne(placer.prompt(), "")
	var minimap := hud.find_child("Minimap", true, false) as Minimap
	var zoom: int = minimap.zoom
	await _press_key(KEY_PAGEUP)
	assert_eq(placer.level, 1, "Bild hoch wechselt beim Bauen das Geschoss …")
	assert_eq(minimap.zoom, zoom, "… und zoomt nicht die Minikarte")
	placer.stop()
	assert_false(_player.is_building())
	await _press_key(KEY_PAGEUP)
	assert_eq(minimap.zoom, zoom - 1, "ohne Bauen zoomt dieselbe Taste")


func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_process_frames(2)


func test_build_menu_moves_an_existing_plot_for_free() -> void:
	var hud := _main.get_node("HUD") as Hud
	var menu := hud.get_node("Root/Menus/BuildMenuPanel") as BuildMenuPanel
	var data: BuildingData = GameData.get_building("grundstueck_pfadiheim")
	await _go(_plot.global_position + Vector3(45, 0, 0))  # auf dem Grundstück selbst zeigt das Baumenü keine Grundstücke
	for cost: ItemAmount in data.costs:
		var inventory: Inventory = Client.get_state().inventory
		inventory.remove(cost.item.id, inventory.count(cost.item.id))
	assert_true(menu.can_start(data), "Umziehen kostet nichts")
	hud.open_panel(menu)
	(menu.find_child("grundstueck_pfadiheim", true, false) as Button).pressed.emit()
	var placer := _player.get_node("HomePlacer") as HomePlacer
	assert_eq(placer.mode(), HomePlacer.Mode.STAKE)
	placer.stop()


## E-172: Mit einer gelöschten Abteilung verschwinden Pfadiheim und Bauten, alles andere bleibt.
## Steht zuletzt: Die anderen Tests brauchen das Pfadiheim.
func test_last_deleted_department_takes_its_home_along() -> void:
	var department: Department = Server.departments.get_department("abt1")
	var others: int = Server.get_buildings_data().filter(func(data: Dictionary) -> bool: return data.owner != "department:abt1").size()
	assert_gt(_plot.pieces.size(), 0)
	assert_gt(others, 0, "Eigenheime stehen noch")
	department.members.clear()
	Server.departments.now_override = Server.departments.now()
	Server.departments.tick()
	assert_not_null(HomeService.plot_of(get_tree(), "department:abt1"), "die Frist läuft erst")
	Server.departments.now_override += GameData.guilds.empty_delete_days * 86400
	Server.departments.tick()
	Server.departments.now_override = -1
	await wait_physics_frames(3)
	assert_null(Server.departments.get_department("abt1"))
	assert_null(HomeService.plot_of(get_tree(), "department:abt1"), "der Platz im Dorf ist frei")
	var left: Array[Dictionary] = Server.get_buildings_data()
	assert_eq(left.size(), others, "nur die Bauten der Abteilung sind weg")
	assert_eq(left.filter(func(data: Dictionary) -> bool: return data.owner == "department:abt1").size(), 0)
