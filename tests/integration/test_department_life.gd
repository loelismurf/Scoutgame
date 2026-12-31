# Vereinsleben einer Abteilung: Kleingruppen, Kalender, Abstimmungen, Kasse, zweite Zustimmung (DepartmentLife).
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const HEAD: int = Server.LOCAL_PLAYER_ID
const HOUR: int = 3600
const DAY: int = 86400
const START_TIME: int = 1_800_000_000

var _main: Node
var _others: Dictionary = {}
var _department: Department
var _life: DepartmentLife


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await wait_physics_frames(5)


func after_all() -> void:
	SaveSession.enabled = true
	Server.departments.now_override = -1
	remove_child(_main)
	_main.free()
	Server.reset()


# Fuchs = Abteilungsleitung, Biber = Stufenleitung, Dachs = Materialverantwortung, Eule = Mitglied
func before_each() -> void:
	Server.departments.clear()
	Server.departments.now_override = START_TIME
	_life = Server.departments.life
	_setup(HEAD, _main.get_node("Player"), "Fuchs")
	for player_id: int in [2, 3, 4]:
		if not _others.has(player_id):
			_others[player_id] = Node3D.new()
			_main.add_child(_others[player_id])
		_setup(player_id, _others[player_id], ["", "", "Biber", "Dachs", "Eule"][player_id])
	Server.departments.request_found(HEAD, {"name": "Pfadi Bergfalken", "description": "",
		"logo": {"shape": 1, "pattern": 2, "symbol": 0, "colors": [0, 4, 3]}, "tie_colors": [0, 4], "focus": "Abenteuer", "open": true})
	_department = Server.departments.of_account("acc_1")
	for player_id: int in [2, 3, 4]:
		Server.departments.request_join(player_id, _department.id)
	_role(2, "stufenleitung")
	_role(3, "materialverantwortung")


func _setup(player_id: int, figure: Node3D, name: String) -> void:
	Server.register_player(player_id, figure)
	var state: PlayerState = Server.get_state(player_id)
	state.account_id = "acc_%d" % player_id
	state.pfadiname = name
	Server.raise_stat(player_id, "story_chapter", 3)


func _role(player_id: int, role: String) -> void:
	assert_true(Server.departments.request_set_role(HEAD, _department.version, "acc_%d" % player_id, role).ok)


func _found_group(player_id: int = 2, name: String = "Adler") -> String:
	assert_true(_life.request_found_subgroup(player_id, {"name": name, "term": "Fähnli", "symbol": 1, "color": 2}).ok)
	return _department.subgroup_of("acc_%d" % player_id)


func test_subgroup_rules() -> void:
	assert_false(_life.request_found_subgroup(4, {"name": "Adler", "term": "Fähnli", "symbol": 1, "color": 2}).ok, "nur Leitungen gründen")
	assert_false(_life.request_found_subgroup(2, {"name": "Idiot", "term": "Fähnli", "symbol": 1, "color": 2}).ok, "Namensfilter")
	assert_false(_life.request_found_subgroup(2, {"name": "Adler", "term": "Bande", "symbol": 1, "color": 2}).ok, "nur bekannte Arten")
	var id: String = _found_group()
	assert_true(_life.request_join_subgroup(4, id).ok)
	assert_false(_life.request_join_subgroup(4, id).ok, "höchstens eine Kleingruppe")
	assert_false(_life.request_goal(4, id, "gute_taten").ok, "das Ziel wählt die Leitung")
	assert_eq(_life.online_subgroup(4).size(), 2, "Chat der Kleingruppe")
	assert_eq(Server.chat.recipients_for(4, "subgroup"), [4, 2] as Array[int])
	assert_true(_life.request_leave_subgroup(2).ok)
	assert_eq(_department.subgroups[id]["lead"], "", "niemand sonst darf leiten")
	Server.departments.request_leave(4)
	assert_true(_department.subgroups.is_empty(), "leere Kleingruppen verschwinden")


func test_goal_counts_together_and_pays() -> void:
	var id: String = _found_group()
	_life.request_join_subgroup(4, id)
	_life.request_goal(2, id, "gute_taten")
	var goal: SubgroupGoal = GameData.get_goal("gute_taten")
	var version: int = _department.version
	Server.count_stat(2, "good_deeds", goal.amount - 1)
	Server.count_stat(3, "good_deeds", 5)
	assert_eq(int(_department.subgroups[id]["goal"]["progress"]), goal.amount - 1, "nur die Kleingruppe zählt")
	assert_eq(_department.version, version, "Fortschritt macht offene Fenster nicht ungültig")
	Server.count_stat(4, "good_deeds")
	assert_true(_department.subgroups[id]["goal"].is_empty(), "erreicht")
	assert_eq(_department.cash, goal.cash_reward)
	assert_string_contains(_department.subgroups[id]["book"].back()["text"], "Biber, Eule")


func test_every_goal_can_be_counted() -> void:
	var sources: String = ""
	for path: String in ["res://scripts/multiplayer/server.gd", "res://scripts/progression/activity_tracker.gd",
			"res://scripts/leisure/leisure_service.gd", "res://scripts/camp/camp_service.gd"]:
		sources += FileAccess.get_file_as_string(path)
	for goal: SubgroupGoal in GameData.get_all_goals():
		assert_gt(goal.amount, 0, goal.id)
		assert_true(sources.contains("\"%s\"" % goal.stat), "Zähler «%s» gibt es" % goal.stat)


func test_group_chest_goes_to_storage_when_dissolved() -> void:
	var id: String = _found_group()
	var storage := _main.get_node("World/Interactables/DepartmentStorage") as Node3D
	_others[2].global_position = Vector3(500, 0, 500)
	Server.get_state(2).inventory.add("holz", 5)
	assert_false(_life.request_chest(2, "holz", 5).ok, "nur beim Materiallager")
	_others[2].global_position = storage.global_position
	assert_true(_life.request_chest(2, "holz", 5).ok)
	assert_false(_life.request_chest(2, "holz", -6).ok)
	assert_true(_life.request_chest(2, "holz", -1).ok)
	assert_eq(int(_department.subgroups[id]["chest"]["holz"]), 4)
	assert_false(_life.request_dissolve_subgroup(4, id).ok)
	assert_true(_life.request_dissolve_subgroup(HEAD, id).ok)
	assert_eq(int(_department.storage["holz"]), 4, "nichts geht verloren")


func test_personal_items_stay_out_of_the_group_chest() -> void:
	var id: String = _found_group()
	_others[2].global_position = (_main.get_node("World/Interactables/DepartmentStorage") as Node3D).global_position
	Server.get_state(2).inventory.add("sternenlaterne", 1)
	assert_false(_life.request_chest(2, "sternenlaterne", 1).ok)
	assert_eq(Server.get_state(2).inventory.count("sternenlaterne"), 1, "bleibt im Rucksack")
	assert_true((_department.subgroups[id]["chest"] as Dictionary).is_empty())


func test_calendar() -> void:
	assert_false(_life.request_event(2, "Singabend", START_TIME - 1).ok, "nicht in der Vergangenheit")
	assert_false(_life.request_event(2, "ruf 079 123 45 67 an", START_TIME + DAY).ok, "keine persönlichen Daten")
	assert_true(_life.request_event(4, "Singabend", START_TIME + 2 * HOUR).ok)
	assert_true(_department.events[0]["proposed"], "Mitglieder schlagen vor")
	assert_true(_life.request_event(3, "Bautag", START_TIME + HOUR).ok)
	assert_eq(_department.events[0]["title"], "Bautag", "nach Zeit sortiert")
	var proposal: String = _department.events[1]["id"]
	assert_false(_life.request_answer_event(4, proposal, true).ok)
	assert_true(_life.request_answer_event(2, proposal, true).ok)
	assert_true(_life.request_going(HEAD, proposal, true).ok)
	assert_eq(_department.events[1]["going"], ["acc_4", "acc_1"])
	assert_false(_life.request_remove_event(3, proposal).ok, "fremden Termin streicht nur eine Leitung")
	watch_signals(Server)
	Server.departments.now_override = START_TIME + 50 * 60
	Server.departments.tick()
	assert_signal_emit_count(Server, "player_notified", 4, "alle vier werden an den Bautag erinnert")
	Server.departments.tick()
	assert_signal_emit_count(Server, "player_notified", 4, "nur einmal")
	Server.departments.now_override = START_TIME + DAY
	Server.departments.tick()
	assert_true(_department.events.is_empty(), "Vergangenes räumt sich weg")


func test_free_poll() -> void:
	assert_false(_life.request_poll(4, "Wohin?", ["Alp"]).ok, "eine Antwort ist keine Wahl")
	assert_true(_life.request_poll(4, "Wohin?", ["Alp", "See"]).ok)
	assert_false(_life.request_poll(3, "wohin?", []).ok, "ein Thema, eine Abstimmung")
	var poll: Dictionary = _department.polls[0]
	_life.request_poll_vote(4, poll["id"], 1)
	_life.request_poll_vote(4, poll["id"], 0)
	_life.request_poll_vote(2, poll["id"], 1)
	_life.request_poll_vote(3, poll["id"], 1)
	assert_eq(DepartmentLife.count_votes(poll), [1, 2] as Array[int], "umentscheiden geht")
	Server.departments.now_override = START_TIME + 3 * DAY
	Server.departments.tick()
	assert_eq(poll["result"], 1, "wer nicht stimmt, zählt nicht")
	assert_false(_life.request_poll_vote(HEAD, poll["id"], 0).ok, "vorbei")


func test_members_decide_to_build() -> void:
	assert_false(_life.may_build(_department, "sitzbank"))
	assert_true(_life.request_build_poll(4, "sitzbank").ok)
	assert_true(_life.request_build_poll(3, "sitzbank").ok, "zweiter Vorschlag = Ja-Stimme")
	assert_eq(_department.polls.size(), 1)
	var id: String = _department.polls[0]["id"]
	_life.request_poll_vote(2, id, 0)
	_life.request_poll_vote(HEAD, id, 1)
	assert_true(_life.may_build(_department, "sitzbank"), "3 zu 1")
	_life.use_approval(_department.id, "sitzbank")
	assert_false(_life.may_build(_department, "sitzbank"), "gilt für einen Bau")
	assert_false(_life.request_build_poll(4, "lagerplatz").ok, "Lagerplätze gehören zum Lager")


func test_spending_needs_two_people() -> void:
	var item: ItemData = DepartmentLife.items_to_buy()[0]
	assert_false(_life.request_spend(HEAD, item.id, 1).ok, "leere Kasse")
	_department.cash = 1000
	assert_false(_life.request_spend(4, item.id, 1).ok, "Mitglieder kaufen nicht ein")
	assert_true(_life.request_spend(HEAD, item.id, 2).ok)
	assert_eq(_department.cash, 1000, "noch nicht gekauft")
	var id: String = _department.consents[0]["id"]
	assert_false(_life.request_consent(HEAD, id, true).ok, "nicht sich selbst zustimmen")
	assert_false(_life.request_consent(4, id, true).ok)
	assert_true(_life.request_consent(2, id, true).ok)
	assert_eq(_department.cash, 1000 - 2 * item.buy_price)
	assert_eq(int(_department.storage[item.id]), 2)
	assert_true(_life.request_spend(3, item.id, 1).ok)
	assert_eq(int(_department.storage[item.id]), 3, "Materialbudget ohne Rückfrage")
	var budget: int = GameData.get_role("materialverantwortung").weekly_budget
	_life.request_spend(3, item.id, ceili(float(budget) / item.buy_price))
	assert_eq(_department.consents.size(), 1, "über dem Budget braucht es Zustimmung")


func test_alone_after_waiting() -> void:
	_department.cash = 1000
	Server.departments.now_override = START_TIME + 40 * DAY
	Server.departments.touch("acc_1")
	_life.request_spend(HEAD, DepartmentLife.items_to_buy()[0].id, 1)
	var id: String = _department.consents[0]["id"]
	assert_false(_life.request_consent(HEAD, id, true).ok, "zuerst warten")
	Server.departments.now_override += 24 * HOUR
	assert_true(_life.request_consent(HEAD, id, true).ok, "niemand sonst da: nach 24 Stunden")


func test_removal_with_two_people() -> void:
	assert_true(Server.departments.request_remove(2, "acc_4", "War nie dabei, bitte neu anfragen.").ok)
	assert_true(_department.has_member("acc_4"), "Stufenleitung schlägt nur vor")
	assert_false(_life.request_consent(3, _department.consents[0]["id"], true).ok)
	assert_true(_life.request_consent(HEAD, _department.consents[0]["id"], true).ok)
	assert_false(_department.has_member("acc_4"))
	assert_true(Server.departments.request_remove(HEAD, "acc_3", "War nie dabei, bitte neu anfragen.").ok)
	assert_true(_department.has_member("acc_3"), "das zweite Entfernen in einer Woche braucht eine zweite Person")
	assert_true(_life.request_consent(2, _department.consents[0]["id"], true).ok)
	assert_false(_department.has_member("acc_3"))
	assert_false(Server.departments.request_remove(2, "acc_1", "Die Leitung soll gehen.").ok, "Leitung wird gewählt")


func test_dissolve_needs_majority_of_all() -> void:
	_department.storage["holz"] = 1
	assert_false(_life.request_dissolve_poll(HEAD).ok, "zuerst das Lager leeren")
	_department.storage.clear()
	assert_true(_life.request_dissolve_poll(HEAD).ok)
	var id: String = _department.polls[0]["id"]
	_life.request_poll_vote(HEAD, id, 0)
	_life.request_poll_vote(2, id, 0)
	Server.departments.now_override = START_TIME + 3 * DAY
	Server.departments.tick()
	assert_false(_department.dissolved, "2 von 4 ist keine Mehrheit")
	_life.request_dissolve_poll(HEAD)
	id = _department.polls.back()["id"]
	for player_id: int in [HEAD, 2, 3, 4]:
		_life.request_poll_vote(player_id, id, 0)
	assert_true(_department.dissolved)
	assert_null(Server.departments.of_account("acc_1"))
	assert_false(Server.departments.is_name_taken("Pfadi Bergfalken"), "der Name ist wieder frei")
	assert_false(Server.departments.request_join(4, _department.id).ok)


func test_survives_saving() -> void:
	var id: String = _found_group()
	_life.request_goal(2, id, "gute_taten")
	_life.request_event(2, "Bautag", START_TIME + HOUR)
	_life.request_poll(4, "Wohin?", ["Alp", "See"])
	_department.cash = 1000
	_life.request_spend(HEAD, DepartmentLife.items_to_buy()[0].id, 1)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_department.to_dict()))
	Server.departments.clear()
	Server.departments.restore(data)
	_department = Server.departments.of_account("acc_1")
	Server.count_stat(2, "good_deeds", 3)
	assert_eq(int(_department.subgroups[id]["goal"]["progress"]), 3)
	for player_id: int in [HEAD, 2, 3, 4]:
		assert_true(_life.request_poll_vote(player_id, _department.polls[0]["id"], 1).ok)
	assert_eq(int(_department.polls[0]["result"]), 1)
	assert_true(_life.request_consent(2, _department.consents[0]["id"], true).ok)
	Server.departments.tick()


func test_pages_show_and_client_checks_types() -> void:
	_found_group(HEAD)
	_life.request_event(4, "Singabend", START_TIME + 2 * HOUR)
	_life.request_poll(4, "Wohin?", ["Alp", "See"])
	_department.cash = 1000
	_life.request_spend(HEAD, DepartmentLife.items_to_buy()[0].id, 1)
	Events.guild_requested.emit("")
	await wait_process_frames(1)
	var panel: GuildPanel = _main.get_node("HUD").get_open_panel() as GuildPanel
	for page: String in [GuildPanel.PAGE_GROUPS, GuildPanel.PAGE_CALENDAR, GuildPanel.PAGE_POLLS]:
		panel.show_page(page)
		await wait_process_frames(2)
		assert_eq(panel.page, page)
		assert_gt(panel.find_children("*", "Button", true, false).size(), 9, "Knöpfe auf %s" % page)
	_main.get_node("HUD").close_panel()
	assert_false(Client._run_guild_action(HEAD, "poll_vote", ["x", "keine Zahl"]).ok)
	assert_true(Client._run_guild_action(4, "event", ["Höck", START_TIME + 5 * HOUR]).ok)


func test_time_of_day_round_trip() -> void:
	var at: int = GuildLifePages.unix_for(2, 19)
	assert_string_ends_with(GuildLifePages.local_time(at), "19:00")
	assert_between(at - int(Time.get_unix_time_from_system()), DAY - HOUR, 3 * DAY)
