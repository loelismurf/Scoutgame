# Dörfer im offenen Land, im laufenden Spiel: aufgestellt, bewohnt, entdeckbar und jeden Tag etwas grösser.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node
var _world: GameWorld
var _player: Player
var _clock: WorldClock
var _planner: WildPlanner


func before_all() -> void:
	SaveSession.enabled = false
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	_clock = _world.get_node("Clock")
	_clock.paused = true
	_world.streamer.set_load_distance(100.0)
	await wait_physics_frames(2)
	_planner = _world.streamer.sampler.planner


func after_all() -> void:
	_main.free()
	SaveSession.enabled = true


func _find(kind: SettlementPlan.Kind, founded_now: bool) -> SettlementPlan:
	for plan: SettlementPlan in _planner.settlements_in(Rect2(-2560, -2560, 5120, 5120)):
		if plan.kind == kind and (plan.founded_day == 0) == founded_now:
			return plan
	return null


func _visit(plan: SettlementPlan) -> Settlement:
	_player.restore_transform(_world.ground_position(Vector3(plan.center.x + 3.0, 0, plan.center.y + 4.0), 0.3), 0.0)
	for attempt: int in 60:  # die Zone der Dorfmitte lädt vielleicht erst im Hintergrund
		await wait_physics_frames(10)
		for village: Settlement in get_tree().get_nodes_in_group(Settlement.GROUP):
			if village.plan.id() == plan.id():
				# Pro gezeichnetem Bild entsteht ein Haus. Ist der Computer ausgelastet, gibt es davon viel weniger als Physik-Schritte.
				for wait: int in 60:
					await wait_physics_frames(10)
					if village._steps.is_empty() and village.house_count() >= plan.houses_on(_clock.day(), _planner.config):
						break
				await wait_physics_frames(20)
				# Ein Haus pro gezeichnetem Bild: Auf einem ausgelasteten PC sind das weniger als Physik-Schritte.
				await wait_until(func() -> bool: return village.house_count() >= plan.houses_on(_clock.day(), _planner.config), 5.0)
				return village
	gut.p("%s bei %s: geladen %s, Figur bei %s" % [plan.name, plan.center, _world.streamer.loaded_zones(), _player.global_position])
	return null


func test_village_stands_with_people_and_is_discovered() -> void:
	_clock.set_time(1, 10.0)
	var before: int = Server.get_state(Server.LOCAL_PLAYER_ID).progression.get_stat("villages")
	var quests: QuestLog = Server.get_state(Server.LOCAL_PLAYER_ID).quest_log
	quests.load_from_dict({"active": {"scout_talrand": {"step": 0, "progress": 0}}})
	for kind: SettlementPlan.Kind in [SettlementPlan.Kind.VILLAGE, SettlementPlan.Kind.HAMLET, SettlementPlan.Kind.ALP]:
		var plan: SettlementPlan = _find(kind, true)
		var village: Settlement = await _visit(plan)
		assert_not_null(village, plan.name)
		assert_true(_player.is_on_floor(), "%s: fester Boden" % plan.name)
		assert_eq(village.house_count(), plan.houses_on(_clock.day(), _planner.config), "%s: Häuser stehen" % plan.name)
		var people: int = 0
		for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
			if village.is_ancestor_of(npc):
				people += 1
				assert_false(npc.data.greeting.contains("%s"), "Gruss mit Dorfname: " + npc.data.greeting)
				assert_almost_eq(npc.global_position.y, plan.height, 0.4, "steht auf dem Boden")
		assert_gte(people, 2, "%s: Leute" % plan.name)
		var bench := village.get_node("Werkbank") as CraftingStation
		assert_almost_eq(bench.global_position.y, plan.height, 0.2, "%s: Werkbank im Dorfkern" % plan.name)
		assert_gt(village._wall_distance(Vector2(bench.position.x, bench.position.z)), 1.0, "%s: nicht in einem Haus" % plan.name)
		var stable: HorseStable = village.get_node("Stall")
		assert_eq(stable.stable_id, plan.id(), "%s: Pferdestall" % plan.name)
		assert_almost_eq(_world.ground_position(stable.global_position).y, stable.global_position.y, 0.1, "%s: Stall steht auf dem Boden" % plan.name)
	assert_eq(Server.get_state(Server.LOCAL_PLAYER_ID).progression.get_stat("villages") - before, 3, "drei Dörfer entdeckt")
	assert_eq(quests.get_step("scout_talrand"), 1, "Aufgabe «Über den Talrand»: Dorf besucht")


func _stand_at(node: Node3D) -> void:
	_player.global_position = node.global_position + node.global_basis.z * 1.2 + Vector3.UP * 0.1
	await wait_physics_frames(3)


func test_every_village_trades_and_pays_more_for_what_it_wants() -> void:
	_clock.set_time(1, 10.0)
	var state: PlayerState = Server.get_state(Server.LOCAL_PLAYER_ID)
	for kind: SettlementPlan.Kind in [SettlementPlan.Kind.VILLAGE, SettlementPlan.Kind.HAMLET, SettlementPlan.Kind.ALP]:
		var village: Settlement = await _visit(_find(kind, true))
		var trader: Npc = village.get_node("Marktperson")
		await _stand_at(trader)
		var talk: TalkResult = Server.request_talk(Server.LOCAL_PLAYER_ID, trader)
		assert_false(talk.shop_id.is_empty(), "%s: hat einen Laden" % village.plan.name)
		assert_gt(talk.offers.size(), 0, "%s: hat schon für Anfänger eine Aufgabe" % village.plan.name)
		var all_quests: Array = GameData.get_all_quests().filter(
			func(quest: QuestData) -> bool: return quest.giver_npc_id == trader.data.id)
		assert_gt(all_quests.size(), 1, "%s: mit höheren Stufen gibt es mehr" % village.plan.name)
		var wanted: ItemData = Settlement.wanted_item(village.plan, village.config)
		state.inventory.add(wanted.id, 1)
		var before: int = state.progression.batzen
		assert_true(Server.request_sell(Server.LOCAL_PLAYER_ID, talk.shop_id, wanted.id, 1).ok, wanted.id)
		assert_gt(state.progression.batzen - before, wanted.sell_price, "%s: mehr als anderswo" % wanted.id)
		state.progression.batzen = 100
		assert_true(Server.request_buy(Server.LOCAL_PLAYER_ID, talk.shop_id, "mehl", 1).ok)


## Streiche (E-174): In jedem Dorf gibt es eine Haustür, und dahinter wohnt jemand.
func test_homes_have_a_door_for_pranks() -> void:
	_clock.set_time(1, 10.0)
	for kind: SettlementPlan.Kind in [SettlementPlan.Kind.VILLAGE, SettlementPlan.Kind.HAMLET, SettlementPlan.Kind.ALP]:
		var village: Settlement = await _visit(_find(kind, true))
		var doors: Array[PrankDoor] = []
		for door: PrankDoor in get_tree().get_nodes_in_group(PrankDoor.PRANK_DOORS):
			if village.is_ancestor_of(door):
				doors.append(door)
		assert_gt(doors.size(), 0, "%s: eine Haustür" % village.plan.name)
		if doors.is_empty():
			continue
		Server.pranks.clear()
		await _stand_at(doors[0])
		assert_true(Server.pranks.request_play(Server.LOCAL_PLAYER_ID, doors[0], "klingeln").ok, "%s: klingeln" % village.plan.name)
		var world: PrankWorld = _main.get_node("PrankWorld")
		assert_true(await wait_until(func() -> bool: return world._bodies.size() == 1, 8.0), "%s: jemand kommt heraus" % village.plan.name)
		var resident: PrankResident = world._bodies.values()[0]
		await wait_physics_frames(20)
		assert_true(resident.is_on_floor(), "%s: und steht auf festem Boden" % village.plan.name)
	Server.pranks.clear()


func test_letters_go_to_another_village() -> void:
	_clock.set_time(1, 10.0)
	var quests: QuestLog = Server.get_state(Server.LOCAL_PLAYER_ID).quest_log
	var home: Settlement = await _visit(_find(SettlementPlan.Kind.VILLAGE, true))
	await _stand_at(home.get_node("Marktperson"))
	assert_true(Server.request_accept_quest(Server.LOCAL_PLAYER_ID, "dorf_post").ok)
	Server.request_discover(Server.LOCAL_PLAYER_ID, home.get_node("Entdeckung") as DiscoverySpot)
	assert_eq(quests.get_step("dorf_post"), 0, "das eigene Dorf zählt nicht")
	var other: Settlement = await _visit(_find(SettlementPlan.Kind.HAMLET, true))
	assert_eq(quests.get_step("dorf_post"), 1, "im anderen Dorf angekommen")
	var mailbox: TaskSpot = other.get_node("dorf_briefkasten")
	assert_true(mailbox.visible)
	await _stand_at(mailbox)
	Client.interact(mailbox.get_node("Interactable") as Interactable)
	assert_false(quests.is_active("dorf_post"), "Briefe eingeworfen")
	assert_eq(Server.get_state(Server.LOCAL_PLAYER_ID).progression.get_stat("quest:dorf_post"), 1)


func test_new_village_is_founded_and_grows() -> void:
	var plan: SettlementPlan = _find(SettlementPlan.Kind.VILLAGE, false)
	_clock.set_time(plan.founded_day - 1, 10.0)
	var village: Settlement = await _visit(plan)
	assert_eq(village.house_count(), 0, "noch kein Dorf")
	assert_not_null(village.get_node_or_null("Bauplatz"), "aber eine Tafel")
	_clock.set_time(plan.founded_day, 10.0)
	village.grow(plan.founded_day)
	await wait_physics_frames(2)
	assert_null(village.get_node_or_null("Bauplatz"), "Bauplatz geräumt")
	_player.restore_transform(_world.ground_position(Vector3(plan.center.x, 0, plan.center.y), 0.3), 0.0)
	for step: int in 40:
		village.grow(plan.founded_day + 100)
	assert_eq(village.house_count(), plan.lots.size(), "am Ende steht das ganze Dorf")


func test_no_house_appears_on_top_of_a_player() -> void:
	var plan: SettlementPlan = _find(SettlementPlan.Kind.HAMLET, false)
	_clock.set_time(plan.founded_day - 1, 10.0)
	var village: Settlement = await _visit(plan)
	village.grow(plan.founded_day)  # gegründet
	var lot: SettlementPlan.Lot = plan.lots[0]
	_player.global_position = Vector3(lot.place.x, plan.height + 0.1, lot.place.y)
	assert_false(village.grow(plan.founded_day), "wartet, bis der Platz frei ist")
	_player.global_position.x += 40.0
	assert_true(village.grow(plan.founded_day), "jetzt wird gebaut")


func test_villagers_stroll() -> void:
	var stroll := VillageStroll.new()
	var npc: Npc = (load("res://scenes/npc/npc.tscn") as PackedScene).instantiate()
	npc.data = load("res://data/npcs/dorf_bauer.tres")
	npc.use_schedule = false
	add_child_autofree(npc)
	npc.add_child(stroll)
	stroll.setup(npc, 8.0, 0.0, 5)
	stroll.set_physics_process(false)
	var walked: int = 0
	var last: Vector3 = npc.position
	for second: int in 200:
		stroll.show_at(second)
		assert_lt(npc.position.distance_to(last), 1.6, "geht, springt nicht")
		last = npc.position
		walked += int(npc.is_walking)
	assert_between(walked, 20, 180, "geht und bleibt auch einmal stehen")


func test_world_map_shows_visited_villages_by_name() -> void:
	var panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	var plan: SettlementPlan = _find(SettlementPlan.Kind.ALP, true)
	Server.get_state(Server.LOCAL_PLAYER_ID).progression.raise_stat("discovery:" + plan.id(), 1)
	panel.show_view(MapPanel.View.LAND)
	panel._follows = false
	panel._center = plan.center
	var hidden: int = panel.village_marks().size()
	Server.exploration.reveal(Server.LOCAL_PLAYER_ID, plan.center, 2000.0)
	var marks: Array[Dictionary] = panel.village_marks()
	assert_lt(hidden, 8, "nur die besuchten, der Rest liegt im Nebel")
	assert_gt(marks.size(), 30, "aufgedeckte Dörfer auf der Karte")
	var known: Array[Dictionary] = marks.filter(func(mark: Dictionary) -> bool: return mark["known"])
	assert_true(known.any(func(mark: Dictionary) -> bool: return mark["label"] == plan.name), "besuchtes Dorf mit Namen")
	assert_lt(known.size(), marks.size(), "die anderen noch ohne Namen")
