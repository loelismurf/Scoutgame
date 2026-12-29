# Die Fuchsenrüti und ihre offenen Lager (E-145, E-146): Player-NPCs mit Tagesplan, mitmachen ohne Abteilung, Abschluss.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const HOST: String = "fuchsenrueti"
const PEOPLE: Array[String] = ["npc_zimt", "npc_moos", "npc_pixel", "npc_kiwi", "npc_tinte", "npc_lio"]

var _main: Node
var _player: Player


func before_each() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_state().account_id = "aaaaaaaa-0000-4000-8000-000000000001"
	_state().pfadiname = "Kompass"  # sonst käme noch die Taufe (eigener Test unten)
	_quests().load_from_dict({"completed": ["main_1_6"]})
	await wait_physics_frames(6)


func after_each() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _quests() -> QuestLog:
	return _state().quest_log


func _world() -> GameWorld:
	return _main.get_node("World")


func _village() -> Node3D:
	return _world().get_node("Fuchsenrueti")


func _site() -> CampSite:
	return get_tree().get_first_node_in_group(CampSite.GROUP)


func _go_to(target: Node3D) -> void:
	_player.stand_up()
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _talk(npc: Npc) -> TalkResult:
	await _go_to(npc)
	return Server.request_talk(PLAYER_ID, npc)


func _use(name: String) -> void:
	var target: Node3D = _site().get_node(name)
	await _go_to(target)
	assert_true(Server.request_interact(PLAYER_ID, target.get_node("Interactable") as Interactable).ok, name)


func _reach(location: String) -> void:
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.LOCATION_REACHED, location))


# Alle Programmpunkte der Fuchsennacht.
func _play_fuchsennacht() -> void:
	_reach("camp_posten_wald")
	await _use("Posten")
	await _use("Fahne")
	await _talk(_site().get_node("Kiwi"))
	assert_eq(_state().camp.block_index, 1, "Geländespiel geschafft")
	await _use("Kochstelle")
	await _talk(_site().get_node("Hilfe"))
	assert_eq(_state().camp.block_index, 2, "gekocht")
	_reach("camp_aussicht")
	await _talk(_site().get_node("Tinte"))


func test_the_village_people_look_and_live_like_players() -> void:
	var names: Array[String] = GameData.pfadinamen.names
	for id: String in PEOPLE:
		var npc := _village().get_node(id.trim_prefix("npc_").capitalize()) as Npc
		assert_eq(npc.data.id, id)
		var figure := npc.get_node("Visual").get_child(0) as PlayerVisual
		assert_not_null(figure, "%s sieht aus wie eine Spielfigur" % id)
		assert_eq(figure.look, npc.data.look)
		for garment: String in npc.data.look.garments.values():
			assert_not_null(GameData.get_garment(garment), "%s trägt %s" % [id, garment])
		assert_false(npc.data.display_name in names, "%s kann nicht noch jemand anders heissen" % npc.data.display_name)
		assert_not_null(npc.data.schedule)
		for route: PackedVector2Array in npc.daily_routes():
			for point: Vector2 in route:
				assert_lt(point.distance_to(Vector2(-122, 60)), 60.0, "%s bleibt in der Gegend" % id)


func test_a_day_in_the_village() -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
	clock.force_weather("sonnig")
	var fire: Vector3 = (_village().get_node("Feuerstelle") as Node3D).global_position
	clock.set_time(2, 21.0)
	await wait_physics_frames(4)
	for id: String in PEOPLE:
		var npc := _village().get_node(id.trim_prefix("npc_").capitalize()) as Npc
		assert_lt(npc.global_position.distance_to(fire), 4.0, "%s sitzt am Abend am Feuer" % id)
	Server.fires.tick(1.0)
	var campfire: Campfire = _village().get_node("Feuerstelle")
	assert_true(Server.fires.is_burning(campfire) and campfire.is_lit, "und das Feuer brennt")
	await _go_to(campfire)
	assert_false(Server.fires.request_douse(PLAYER_ID, campfire).ok, "Moos passt darauf auf")
	assert_eq(campfire.side_actions().size(), 0)
	clock.set_time(2, 10.5)
	await wait_physics_frames(4)
	assert_gt((_village().get_node("Pixel") as Npc).global_position.distance_to(fire), 8.0, "Pixel baut")
	Server.fires.tick(1.0)
	assert_false(Server.fires.is_burning(campfire), "am Morgen ist es aus")


func test_nobody_builds_in_the_village() -> void:
	var bench: BuildingData = GameData.get_building("sitzbank")
	var container := get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP) as Node3D
	for spot: Vector2 in [Vector2(-122, 66), Vector2(-172, 70), Vector2(-217, 68)]:
		var place := Transform3D(Basis(), _world().ground_position(Vector3(spot.x, 0, spot.y)))
		assert_ne(BuildRules.check_ground(container, bench, place), "", "bei %s" % spot)


func test_join_only_there_and_only_without_a_department() -> void:
	assert_false(Server.camps.request_join(PLAYER_ID, "schnupperlager").ok, "zu weit weg")
	await _go_to(_village().get_node("Lagertafel"))
	assert_false(Server.camps.request_join(PLAYER_ID, "wochenendlager_falkennest").ok, "das ist kein offenes Lager")
	assert_false(Server.camps.request_select(PLAYER_ID, "schnupperlager").ok, "offene Lager plant man nicht selbst")
	_quests().load_from_dict({})
	assert_false(Server.camps.request_join(PLAYER_ID, "schnupperlager").ok, "zuerst die Ausbildung")
	_quests().load_from_dict({"completed": ["main_1_6"]})
	var host: CampHostData = GameData.get_camp_host(HOST)
	assert_eq(CampService.join_problem(_state(), host, true), host.has_department, "wer eine Abteilung hat, plant dort ein Lager")
	assert_true(Server.camps.request_join(PLAYER_ID, "schnupperlager").ok)
	assert_false(Server.camps.request_join(PLAYER_ID, "werklager").ok, "eines nach dem anderen")
	assert_false(GameData.get_offline_camp_templates().any(func(t: CampTemplate) -> bool: return t.host_id == HOST), "nicht an der Planungstafel")


func test_a_whole_open_camp() -> void:
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	_quests().accept(GameData.get_quest("side_fuchsenrueti"))
	_reach(HOST)
	var zimt: Npc = _village().get_node("Zimt")
	var talk: TalkResult = await _talk(zimt)
	assert_eq(talk.host_id, HOST, "Zimt zeigt die offenen Lager")
	assert_eq(_quests().get_step("side_fuchsenrueti"), 2)
	assert_true(Server.camps.request_join(PLAYER_ID, "fuchsennacht").ok, "auch direkt bei Zimt")
	await wait_physics_frames(3)
	var site: CampSite = _site()
	assert_true(site.is_mine() and site.visible)
	assert_almost_eq(site.global_position.x, -172.0, 0.1)
	assert_almost_eq(site.global_position.z, 62.0, 0.1)
	assert_gt(-site.global_basis.z.x, 0.99, "das Tor zeigt zum Dorf")
	assert_false(zimt.visible, "Zimt ist jetzt im Lager")
	assert_true((site.get_node("Leitung") as Npc).data.id == "npc_zimt")
	assert_true(_quests().is_active("camp_fuchsennacht_spiel"), "es geht sofort los")
	assert_false(_quests().is_active("camp_platz"), "einen Platz suchen muss man nicht")
	assert_ne(CampGround.build_problem(_state().camp, GameData.get_building("lagerplatz"), Transform3D()), "")
	var batzen: int = _state().progression.batzen

	await _play_fuchsennacht()
	assert_eq(_state().camp.phase, CampState.TEARDOWN)
	assert_true(_quests().is_active("offen_abschluss"))
	await _use("Zelte")
	assert_false(site.get_node("Tents").visible, "die Zelte sind abgebaut")
	await _use("Aufraeumen")
	await _talk(site.get_node("Leitung"))
	await wait_process_frames(3)
	assert_eq(_state().camp.phase, "", "fertig")
	assert_null(_site(), "der Platz ist wieder leer")
	assert_true(zimt.visible, "Zimt ist zurück im Dorf")
	assert_eq(_state().camp.chronicle.size(), 1)
	assert_has(_state().camp.chronicle[0]["participants"], "Zimt")
	assert_gt(_state().progression.batzen, batzen)
	assert_true(_quests().is_completed("side_fuchsenrueti"), "die Einladung ist eingelöst")
	assert_eq(_state().progression.get_stat("camps_done"), 1, "zählt wie jedes Lager")
	await _go_to(_village().get_node("Lagertafel"))
	assert_true(Server.camps.request_join(PLAYER_ID, "fuchsennacht").ok, "nochmals geht immer")


func test_the_baptism_belongs_to_open_camps_too() -> void:
	_state().pfadiname = ""
	await _go_to(_village().get_node("Lagertafel"))
	assert_true(Server.camps.request_join(PLAYER_ID, "fuchsennacht").ok)
	await wait_physics_frames(3)
	await _play_fuchsennacht()
	assert_true(_quests().is_active("camp_taufe"))
	var place: BaptismSite = get_tree().get_first_node_in_group(BaptismSite.GROUP)
	var way: Vector3 = place.global_position - _site().global_position
	assert_almost_eq(Vector2(way.x, way.z).length(), GameData.camp_rules.baptism_distance, 0.1, "der Fackelweg passt genau")
	assert_gt(place.global_basis.z.normalized().dot(-way.normalized()), 0.99, "+Z zeigt zum Lager")
	assert_eq((place.get_node("BeiMut/Kiwi") as Npc).data.id, "npc_kiwi", "die Leute der Fuchsenrüti sind dabei")
	assert_not_null(place.get_node("Runde/Eule"), "und die Eule kommt zu Besuch")
	for step: int in 5:
		_quests().load_from_dict({"active": {"camp_taufe": {"step": 5, "progress": 0}}, "completed": ["main_1_6"]})
	get_tree().call_group(StoryPresence.GROUP, &"refresh")
	await wait_process_frames(2)
	var talk: TalkResult = await _talk(place.get_node("Runde/Eule"))
	assert_true(talk.choose_pfadiname)
	assert_true(Server.request_choose_pfadiname(PLAYER_ID, "Luchs").ok)


func test_leaving_early_costs_nothing() -> void:
	_state().pfadiname = ""
	await _go_to(_village().get_node("Lagertafel"))
	var batzen: int = _state().progression.batzen
	assert_true(Server.camps.request_join(PLAYER_ID, "schnupperlager").ok)
	await wait_physics_frames(2)
	assert_true(Server.camps.request_quit(PLAYER_ID).ok)
	await wait_process_frames(2)
	assert_eq(_state().camp.phase, "")
	assert_null(_site())
	assert_false(_quests().get_active_ids().any(func(id: String) -> bool: return id.begins_with("camp_")), "keine Lageraufgabe bleibt übrig")
	assert_eq(_state().progression.batzen, batzen)
	assert_false(Server.camps.request_quit(PLAYER_ID).ok)
	assert_true(Server.camps.request_join(PLAYER_ID, "schnupperlager").ok, "wieder mitmachen geht")


func test_saving_and_other_guests() -> void:
	await _go_to(_village().get_node("Lagertafel"))
	assert_true(Server.camps.request_join(PLAYER_ID, "werklager").ok)
	await wait_physics_frames(2)
	var saved: Dictionary = _state().to_dict()
	Server.camps.leave(PLAYER_ID)
	await wait_process_frames(2)
	assert_null(_site())
	Server.restore_player(PLAYER_ID, _state().account_id, saved)
	await wait_process_frames(2)
	assert_not_null(_site(), "nach dem Laden steht das Lager wieder da")
	assert_eq(_state().camp.host().id, HOST)
	assert_true(_quests().is_active("camp_werklager_aufbau"))
	_site().set_meta(&"owner", Permissions.camp_owner("jemand-anderes"))
	Client.needs_changed.emit()
	assert_false(_site().visible, "das Lager einer anderen Person sieht man nicht")
	assert_true((_village().get_node("Zimt") as Npc).visible)


func test_the_window() -> void:
	var panel: OpenCampPanel = _main.get_node("HUD/Root/Menus/OpenCampPanel")
	await _go_to(_village().get_node("Lagertafel"))
	(_village().get_node("Lagertafel/Interactable") as Interactable).interact(_player)
	assert_true(panel.visible)
	var buttons: Array[Node] = panel.find_children("Join*", "Button", true, false)
	assert_eq(buttons.size(), 3, "drei Lager zur Auswahl")
	(buttons[0] as Button).pressed.emit()
	await wait_physics_frames(2)
	assert_eq(_state().camp.phase, CampState.RUNNING)
	assert_false(panel.visible)
	Events.open_camps_requested.emit(HOST)
	assert_true(panel.visible)
	for click: int in 2:
		(panel.find_children("Quit*", "Button", true, false).back() as Button).pressed.emit()
		await wait_process_frames(2)
	assert_eq(_state().camp.phase, "", "erst nach dem zweiten Klick")
