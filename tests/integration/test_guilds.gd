# Spielerabteilungen (Block D, Konzept 5.2/5.5): Gründen, Beitreten, Rollen, Materiallager, Lagerplatz,
# Regeln für inaktive Abteilungen und der Text-/Datenfilter. Alles über Server-Anfragen.
extends GutTest

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const LEADER: int = Server.LOCAL_PLAYER_ID
const DAY: int = 86400
const START_TIME: int = 1_800_000_000

var _main: Node
var _player: Player
var _others: Dictionary = {}


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	Server.departments.now_override = -1
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	Server.departments.clear()
	Server.departments.now_override = START_TIME
	_setup(LEADER, _player, "acc_leader", "Fuchs")
	for player_id: int in [2, 3, 4]:
		if not _others.has(player_id):
			var figure := Node3D.new()
			_main.add_child(figure)
			_others[player_id] = figure
		_setup(player_id, _others[player_id], "acc_%d" % player_id, ["", "", "Biber", "Dachs", "Eule"][player_id])


func _setup(player_id: int, figure: Node3D, account_id: String, name: String) -> void:
	Server.register_player(player_id, figure)
	var state: PlayerState = Server.get_state(player_id)
	state.account_id = account_id
	state.pfadiname = name
	Server.raise_stat(player_id, "story_chapter", 3)


func _settings(name: String, open: bool = true) -> Dictionary:
	return {"name": name, "description": "Wir lieben Geländespiele.",
		"logo": {"shape": 1, "pattern": 2, "symbol": 0, "colors": [0, 4, 3]}, "tie_colors": [0, 4],
		"focus": "Abenteuer", "open": open}


func _found(name: String = "Pfadi Bergfalken", open: bool = true) -> Department:
	assert_true(Server.departments.request_found(LEADER, _settings(name, open)).ok, "gegründet")
	return Server.departments.of_account("acc_leader")


func _at_storage(player_id: int) -> void:
	var storage := _main.get_node("World/Interactables/DepartmentStorage") as Node3D
	var figure: Node3D = Server.get_player_node(player_id)
	figure.global_position = storage.global_position + storage.global_basis.z * 2.0
	if figure is Player:
		(figure as Player).velocity = Vector3.ZERO
		(figure as Player).reset_physics_interpolation()
		await wait_physics_frames(3)


## E-172: Ist 90 Tage lang niemand mehr Mitglied, verschwindet die Abteilung, und Name und Platz sind wieder frei.
func test_empty_department_is_deleted_after_the_deadline() -> void:
	var department: Department = _found()
	assert_true(Server.departments.request_choose_plot(LEADER, "platz_fuchs").ok)
	Server.departments.tick()
	assert_eq(department.empty_since, 0, "es gibt Mitglieder")
	Server.departments.request_leave(LEADER)
	Server.departments.tick()
	var left_at: int = Server.departments.now()
	assert_eq(department.empty_since, left_at)
	assert_eq(Department.from_dict(department.to_dict()).empty_since, left_at, "wird gespeichert")
	var deadline: int = GameData.guilds.empty_delete_days * 86400
	Server.departments.now_override = left_at + deadline - 1
	Server.departments.tick()
	assert_not_null(Server.departments.get_department(department.id), "noch nicht")
	assert_eq(department.empty_since, left_at, "die Frist beginnt nicht neu")
	Server.departments.now_override = left_at + deadline
	Server.departments.tick()
	assert_null(Server.departments.get_department(department.id))
	assert_true(Server.departments.request_found(2, _settings("Pfadi Bergfalken")).ok, "der Name ist frei")
	assert_true(Server.departments.request_choose_plot(2, "platz_fuchs").ok, "der Platz ist frei")


## Wer nur lange nicht da war, verliert nichts. Eine aufgelöste Abteilung bleibt als Datei liegen.
func test_only_empty_departments_are_deleted() -> void:
	var department: Department = _found()
	Server.departments.now_override = Server.departments.now() + 400 * 86400
	Server.departments.tick()
	assert_not_null(Server.departments.get_department(department.id), "ruht nur")
	department.members.clear()
	department.dissolved = true
	Server.departments.tick()
	Server.departments.now_override += 400 * 86400
	Server.departments.tick()
	assert_not_null(Server.departments.get_department(department.id), "aufgelöst")


func test_text_filter() -> void:
	assert_eq(TextFilter.text_problem("Wir gehen auf den Abmarsch!"), "", "«Marsch» ist harmlos")
	assert_ne(TextFilter.text_problem("Du Idiot"), "", "Schimpfwort")
	assert_ne(TextFilter.text_problem("du 1d10t"), "", "mit Ersatzzeichen")
	assert_ne(TextFilter.text_problem("i d i o t"), "", "auseinandergezogen")
	assert_eq(TextFilter.text_problem("Schuh redet"), "", "keine Treffer über Wortgrenzen")
	for personal: String in ["schreib mir: max@example.ch", "079 123 45 67", "www.beispiel.ch", "folg mir auf insta",
			"meine seite pfadi.ch"]:
		assert_ne(TextFilter.text_problem(personal), "", "persönliche Daten: %s" % personal)
	for snippet: String in GameData.logo_parts.description_snippets:
		assert_eq(TextFilter.text_problem(snippet), "", "Baustein erlaubt: %s" % snippet)
	assert_ne(TextFilter.name_problem("A", 3, 24), "", "zu kurz")
	assert_ne(TextFilter.name_problem("Pfadi <3", 3, 24), "", "Sonderzeichen")


func test_found_rules() -> void:
	Server.get_state(LEADER).progression.load_from_dict({})
	assert_false(Server.departments.request_found(LEADER, _settings("Pfadi Bergfalken")).ok, "erst nach Kapitel 2")
	Server.raise_stat(LEADER, "story_chapter", 2)
	assert_false(Server.departments.request_found(LEADER, _settings("Pfadi Idiot")).ok, "Namensfilter")
	var bad_logo: Dictionary = _settings("Pfadi Bergfalken")
	bad_logo["logo"]["symbol"] = 99
	assert_false(Server.departments.request_found(LEADER, bad_logo).ok, "nur Bausteine aus der Bibliothek")
	var department: Department = _found()
	assert_eq(department.role_of("acc_leader"), Department.ROLE_LEADER, "Gründer = Abteilungsleitung")
	assert_eq(department.founder_name, "Fuchs")
	assert_eq(department.chronicle.size(), 1, "Gründung in der Chronik")
	assert_false(Server.departments.request_found(2, _settings("pfadi bergfalken")).ok, "Name eindeutig")
	assert_false(Server.departments.request_found(LEADER, _settings("Zweite")).ok, "nur eine Abteilung pro Person")


# Eine veränderte App kann alles schicken. Der Server lehnt es ab, statt mittendrin abzubrechen.
func test_settings_of_the_wrong_type_are_refused() -> void:
	for wrong: Dictionary in [{"name": 5}, {"name": ["a"]}, {"description": 7}, {"focus": {}}, {"open": []}, {"logo": 1}, {"tie_colors": "a"}]:
		assert_false(Server.departments.request_found(LEADER, _settings("Pfadi Bergfalken").merged(wrong, true)).ok, str(wrong))
	var department: Department = _found()
	for wrong: Dictionary in [{"description": 7}, {"focus": 1}, {"open": []}]:
		assert_false(Server.departments.request_update_settings(LEADER, department.version, wrong).ok, str(wrong))
	for wrong: Dictionary in [{"name": 5}, {"term": []}, {"symbol": "x"}]:
		var settings: Dictionary = {"name": "Adler", "term": "Fähnli", "symbol": 1, "color": 2}
		assert_false(Server.departments.life.request_found_subgroup(LEADER, settings.merged(wrong, true)).ok, str(wrong))


func test_join_open_and_on_request() -> void:
	var department: Department = _found("Pfadi Wolfsberg", false)
	assert_true(Server.departments.request_join(2, department.id).ok)
	assert_false(department.has_member("acc_2"), "auf Anfrage: noch nicht dabei")
	assert_true(department.join_requests.has("acc_2"))
	assert_true(Server.departments.request_join(3, department.id).ok)
	assert_true(Server.departments.request_answer_join(LEADER, "acc_2", true).ok)
	assert_true(department.has_member("acc_2"))
	assert_false(Server.departments.request_answer_join(2, "acc_3", true).ok, "Mitglieder nehmen nicht auf")
	assert_true(Server.departments.request_answer_join(LEADER, "acc_3", false).ok, "ablehnen")
	assert_false(department.has_member("acc_3"))
	assert_true(Server.departments.request_update_settings(LEADER, department.version, {"open": true}).ok)
	assert_true(Server.departments.request_join(3, department.id).ok)
	assert_true(department.has_member("acc_3"), "offen: direkt dabei")
	assert_false(Server.departments.request_join(3, department.id).ok, "genau eine Abteilung")
	assert_true(Server.departments.request_leave(3).ok, "austreten jederzeit")
	assert_null(Server.departments.of_account("acc_3"))


func test_roles_and_versions() -> void:
	var department: Department = _found()
	Server.departments.request_join(2, department.id)
	Server.departments.request_join(3, department.id)
	var seen: int = department.version
	assert_true(Server.departments.request_set_role(LEADER, seen, "acc_2", "materialverantwortung").ok)
	assert_eq(department.role_of("acc_2"), "materialverantwortung")
	assert_false(Server.departments.request_set_role(LEADER, seen, "acc_3", "stufenleitung").ok,
		"veraltete Versionsnummer → abgelehnt")
	assert_false(Server.departments.request_set_role(LEADER, department.version, "acc_3", Department.ROLE_LEADER).ok,
		"Abteilungsleitung wird gewählt")
	assert_false(Server.departments.request_set_role(2, department.version, "acc_3", "stufenleitung").ok,
		"nur die Abteilungsleitung vergibt Rollen")
	assert_false(Server.departments.request_remove(LEADER, "acc_3", "").ok, "Entfernen nur mit Begründung")
	assert_true(Server.departments.request_remove(LEADER, "acc_3", "War nie dabei, bitte neu anfragen.").ok)
	assert_false(department.has_member("acc_3"))
	assert_string_contains(String(department.log.back()["text"]), "Begründung", "Entfernen steht im Protokoll")


func test_storage_with_daily_limit() -> void:
	var department: Department = _found()
	Server.departments.request_join(2, department.id)
	Server.departments.request_join(3, department.id)
	Server.departments.request_set_role(LEADER, department.version, "acc_3", "materialverantwortung")
	Server.get_state(2).inventory.add("holz", 20)
	Server.get_player_node(2).global_position = Vector3(500, 0, 500)
	assert_false(Server.departments.request_deposit(2, "holz", 5).ok, "nur beim Materiallager")
	await _at_storage(2)
	await _at_storage(3)
	assert_true(Server.departments.request_deposit(2, "holz", 20).ok)
	assert_eq(int(department.storage["holz"]), 20)
	assert_eq(Server.get_state(2).inventory.count("holz"), 0)
	assert_false(Server.departments.request_deposit(2, "holz", 1).ok, "nicht mehr im Rucksack")
	var limit: int = GameData.guilds.withdraw_daily_limit
	assert_true(Server.departments.request_withdraw(2, "holz", limit).ok)
	assert_false(Server.departments.request_withdraw(2, "holz", 1).ok, "Tageslimit erreicht")
	assert_true(Server.departments.request_withdraw(3, "holz", 20 - limit).ok, "Materialverantwortung unbegrenzt")
	assert_false(department.storage.has("holz"), "Lager leer")
	Server.departments.now_override = START_TIME + DAY
	await _at_storage(3)
	Server.departments.request_deposit(3, "holz", 5)
	assert_true(Server.departments.request_withdraw(2, "holz", 1).ok, "neuer Tag, neues Limit")
	var texts: Array = department.log.map(func(entry: Dictionary) -> String: return entry["text"])
	assert_true(texts.any(func(text: String) -> bool: return text.contains("entnimmt")), "Entnahmen im Protokoll")


# Dinge der Geschichte gehören einer Person: Auch über das Materiallager gibt man sie nicht weiter.
func test_personal_items_stay_out_of_the_storage() -> void:
	var department: Department = _found()
	Server.departments.request_join(2, department.id)
	Server.get_state(2).inventory.add("sternenlaterne", 1)
	await _at_storage(2)
	assert_false(Server.departments.request_deposit(2, "sternenlaterne", 1).ok)
	assert_eq(Server.get_state(2).inventory.count("sternenlaterne"), 1, "bleibt im Rucksack")
	assert_true(department.storage.is_empty())


func test_plot_choice_and_world_sign() -> void:
	var department: Department = _found()
	Server.departments.request_join(2, department.id)
	assert_false(Server.departments.request_choose_plot(2, "platz_fuchs").ok, "Mitglieder wählen keinen Platz")
	assert_false(Server.departments.request_choose_plot(LEADER, "platz_gibtsnicht").ok)
	assert_true(Server.departments.request_choose_plot(LEADER, "platz_fuchs").ok)
	assert_eq(department.plot_id, "platz_fuchs")
	assert_true(Server.departments.request_found(3, _settings("Pfadi Seesterne")).ok)
	assert_false(Server.departments.request_choose_plot(3, "platz_fuchs").ok, "Platz schon vergeben")
	await wait_process_frames(2)
	var plot := _main.get_node("World/Interactables/PlotFuchs") as GuildPlot
	assert_string_contains((plot.get_node("Sign/Label") as Label3D).text, "Pfadi Bergfalken", "Schild zeigt die Abteilung")
	assert_true((plot.get_node("Mast/Model/FlagTop") as Node3D).visible, "Fahne weht")
	assert_eq((plot.get_node("Mast/Model/FlagTop") as PaletteMesh).swatch, GameData.logo_parts.swatch_at(0))


# E-156: Mit dem Pfadiheim zieht der Materiallagerplatz dorthin um.
func test_storage_place_moves_to_the_home() -> void:
	var department: Department = _found()
	department.storage = {"holz": 7}
	assert_true(Server.departments.request_choose_plot(LEADER, "platz_reh").ok)
	var meadow := _main.get_node("World/Interactables/PlotReh") as GuildPlot
	var bench: Node3D = Server._spawn_building(_main.get_node("World/Buildings"), GameData.get_building("sitzbank"),
		meadow.get_node("BuildZone").global_transform, Uuid.v4(), Permissions.department_owner(department.id))
	await _at_storage(LEADER)
	assert_true(Server.departments.is_at_storage(LEADER, department), "ohne Pfadiheim: Lager auf der Wiese")
	Server.departments.tick()
	assert_eq(department.plot_id, "platz_reh", "ohne Pfadiheim bleibt der Platz")

	var home: HomePlot = TestPlot.place(get_tree(), Permissions.department_owner(department.id), Vector3(-86, 0, 46), 8, 1, "grundstueck_pfadiheim")
	Server.departments.tick()
	assert_eq(department.plot_id, "", "der Platz auf der Wiese ist frei")
	assert_eq(department.storage, {"holz": 7}, "das Material ist noch da")
	assert_false(Server.departments.is_at_storage(LEADER, department), "das Lager auf der Wiese gilt nicht mehr")
	var chest: ClubChest = home.get_children().filter(func(node: Node) -> bool: return node is ClubChest)[0]
	_player.global_position = chest.global_position + Vector3(0, 0.1, 1.2)
	await wait_physics_frames(3)
	assert_true(Server.departments.is_at_storage(LEADER, department), "dafür die Vereinskiste am Gartentor")
	assert_false(Server.departments.request_choose_plot(LEADER, "platz_reh").ok, "kein zweiter Platz neben dem Pfadiheim")

	assert_true(is_instance_valid(bench), "alte Bauten bleiben stehen …")
	assert_true(Server.departments.request_found(3, _settings("Pfadi Seesterne")).ok)
	assert_false(Server.departments.request_choose_plot(3, "platz_reh").ok, "… und halten den Platz besetzt")
	Server.forget_building(bench.get_meta(&"object_id"))
	await wait_physics_frames(2)
	assert_true(Server.departments.request_choose_plot(3, "platz_reh").ok, "abgeräumt: jetzt ist er frei")
	Server.forget_building(home.object_id())


func test_tie_shows_the_department_pattern() -> void:
	var visual := _player.get_node("Visual") as PlayerVisual
	Client.department_changed.emit()                      # die Abteilung des vorigen Tests ist weg
	assert_eq(visual.tie_pattern, {}, "ohne Abteilung: Standard")
	var department: Department = _found()
	await wait_process_frames(2)
	assert_eq(visual.tie_pattern, Department.ties_from_colors(department.tie_colors)["members"], "ohne eigenes Muster: Farben der Fahne")
	Server.departments.request_leave(LEADER)
	await wait_process_frames(2)
	assert_eq(visual.tie_pattern, {}, "ausgetreten: wieder Standard")


func test_leaders_can_wear_their_own_tie() -> void:
	var members: Dictionary = TiePattern.plain(Color.RED)
	var leaders: Dictionary = TiePattern.plain(Color.BLUE)
	var settings: Dictionary = _settings("Pfadi Bergfalken")
	settings["ties"] = {"members": members, "leaders": leaders}
	assert_true(Server.departments.request_found(LEADER, settings).ok)
	var department: Department = Server.departments.of_account("acc_leader")
	Server.departments.request_join(2, department.id)
	assert_eq(department.tie_of("acc_leader"), leaders)
	assert_eq(department.tie_of("acc_2"), members)
	settings["ties"] = {"members": members, "leaders": {}}
	assert_true(Server.departments.request_update_settings(LEADER, department.version, settings).ok)
	assert_eq(department.tie_of("acc_leader"), members, "nur ein Muster: alle tragen dasselbe")
	assert_eq(Department.from_dict(JSON.parse_string(JSON.stringify(department.to_dict()))).ties, department.ties, "übersteht Speichern und Laden")
	for wrong: Variant in [{}, "rot", {"members": {}}, {"members": members, "leaders": {"layout": 99}}]:
		settings["ties"] = wrong
		assert_false(Server.departments.request_update_settings(LEADER, department.version, settings).ok, "abgelehnt: %s" % str(wrong))
	settings["ties"] = {"members": leaders, "leaders": {}}
	assert_false(Server.departments.request_update_settings(2, department.version, settings).ok, "Mitglieder gestalten keine Krawatte")


func test_inactive_leader_election() -> void:
	var department: Department = _found()
	for player_id: int in [2, 3, 4]:
		Server.departments.request_join(player_id, department.id)
	Server.departments.request_set_role(LEADER, department.version, "acc_2", "stufenleitung")
	Server.departments.request_set_role(LEADER, department.version, "acc_3", "gruppenleitung")
	assert_false(Server.departments.request_start_election(2).ok, "Leitung aktiv → keine Wahl")
	# Die anderen waren nach 20 Tagen noch da, die Abteilungsleitung nicht mehr – nach 31 Tagen:
	Server.departments.now_override = START_TIME + 20 * DAY
	for account_id: String in ["acc_2", "acc_3", "acc_4"]:
		Server.departments.touch(account_id)
	Server.departments.now_override = START_TIME + 31 * DAY
	Server.departments.touch("acc_2")
	assert_false(Server.departments.request_start_election(4).ok, "die aktiven Leitenden starten die Wahl")
	assert_true(Server.departments.request_start_election(2).ok)
	assert_eq(department.election["voters"], ["acc_2", "acc_3"], "Stufen- und Gruppenleitung stimmen ab")
	assert_true(Server.departments.request_vote(2, "acc_3").ok)
	assert_true(Server.departments.request_vote(3, "acc_3").ok)
	assert_true(department.election.is_empty(), "alle haben gestimmt → ausgewertet")
	assert_eq(department.role_of("acc_3"), Department.ROLE_LEADER, "neue Abteilungsleitung")
	assert_eq(department.role_of("acc_leader"), Department.ROLE_MEMBER, "keine Strafe: normales Mitglied")
	assert_true(department.has_member("acc_leader"), "bleibt dabei")


# Drei aktive Leitende (Biber, Dachs, Eule) wählen, weil Fuchs seit 31 Tagen fehlt.
func _start_election_of_three() -> Department:
	var department: Department = _found()
	for player_id: int in [2, 3, 4]:
		Server.departments.request_join(player_id, department.id)
		Server.departments.request_set_role(LEADER, department.version, "acc_%d" % player_id, "stufenleitung")
	Server.departments.now_override = START_TIME + 20 * DAY
	for account_id: String in ["acc_2", "acc_3", "acc_4"]:
		Server.departments.touch(account_id)
	Server.departments.now_override = START_TIME + 31 * DAY
	assert_true(Server.departments.request_start_election(2).ok)
	assert_eq(department.election["voters"], ["acc_2", "acc_3", "acc_4"])
	return department


func test_election_waits_for_everyone_when_a_voter_leaves() -> void:
	var department: Department = _start_election_of_three()
	assert_true(Server.departments.request_vote(2, "acc_3").ok)
	assert_true(Server.departments.request_leave(2).ok)
	assert_true(Server.departments.request_vote(3, "acc_4").ok)
	assert_false(department.election.is_empty(), "Eule hat noch nicht abgestimmt")
	assert_eq(department.election["votes"], {"acc_3": "acc_4"}, "die Stimme von Biber zählt nicht mehr")
	assert_true(Server.departments.request_vote(4, "acc_4").ok)
	assert_eq(department.role_of("acc_4"), Department.ROLE_LEADER)


func test_election_ends_when_the_last_missing_voter_is_removed() -> void:
	var department: Department = _start_election_of_three()
	Server.departments.request_vote(2, "acc_3")
	Server.departments.request_vote(3, "acc_3")
	Server.departments.remove_member(department, "acc_4", "Testet nur")
	assert_true(department.election.is_empty(), "alle, die noch dabei sind, haben abgestimmt")
	assert_eq(department.role_of("acc_3"), Department.ROLE_LEADER)


func test_last_active_member_and_dormancy() -> void:
	var department: Department = _found()
	Server.departments.request_join(2, department.id)
	Server.get_state(LEADER).inventory.add("holz", 3)
	await _at_storage(LEADER)
	Server.departments.request_deposit(LEADER, "holz", 3)
	Server.departments.request_choose_plot(LEADER, "platz_dachs")
	Server.departments.now_override = START_TIME + 31 * DAY
	Server.departments.touch("acc_2")
	assert_eq(department.role_of("acc_2"), Department.ROLE_LEADER, "einziges aktives Mitglied wird Leitung")
	Server.departments.now_override = START_TIME + 200 * DAY
	Server.departments.tick()
	assert_true(department.is_dormant(Server.departments.now(), GameData.guilds.dormant_days), "ruht")
	assert_false(Server.departments.directory().has(department), "nicht im Verzeichnis")
	assert_false(Server.departments.request_join(3, department.id).ok, "nimmt niemanden auf")
	assert_eq(int(department.storage["holz"]), 3, "nichts gelöscht: Material")
	assert_eq(department.plot_id, "platz_dachs", "nichts gelöscht: Lagerplatz")
	Server.departments.touch("acc_leader")
	assert_true(Server.departments.directory().has(department), "wieder aktiv, sobald jemand kommt")


func test_save_round_trip() -> void:
	var department: Department = _found()
	Server.departments.request_join(2, department.id)
	department.storage["holz"] = 4
	Server.departments.add_cash(department, 22, "Überschuss aus dem Lager")
	Server.departments.add_cash(department, -5, "nie abziehen über diesen Weg")
	assert_eq(department.cash, 22, "Abteilungskasse: nur Einzahlungen")
	assert_eq(department.log[-1]["text"], "Überschuss aus dem Lager", "steht im Protokoll")
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(department.to_dict()))
	Server.departments.clear()
	Server.departments.restore(parsed)
	var loaded: Department = Server.departments.of_account("acc_2")
	assert_not_null(loaded, "aus JSON geladen")
	assert_eq(loaded.name, "Pfadi Bergfalken")
	assert_eq(loaded.role_of("acc_leader"), Department.ROLE_LEADER)
	assert_eq(int(loaded.storage["holz"]), 4)
	assert_eq(loaded.cash, 22, "Kasse gespeichert")
	assert_eq(loaded.version, department.version)
	assert_true(Server.departments.request_set_role(LEADER, loaded.version, "acc_2", "gruppenleitung").ok,
		"Zahlen aus JSON funktionieren weiter")


func test_chronicle_writes_itself() -> void:
	var cfg: GuildConfig = GameData.guilds
	var milestones: Array[int] = cfg.member_milestones.duplicate()
	var camp_milestones: Array[int] = cfg.camp_milestones.duplicate()
	cfg.member_milestones = [3]
	cfg.camp_milestones = [2]
	var department: Department = _found()
	assert_eq(department.chronicle[0]["kind"], DepartmentRegistry.CHRONICLE_FOUNDING, "Gründung steht drin")
	Server.departments.request_join(2, department.id)
	Server.departments.request_join(3, department.id)
	var kinds: Array = department.chronicle.map(func(entry: Dictionary) -> String: return entry["kind"])
	assert_has(kinds, DepartmentRegistry.CHRONICLE_MILESTONE, "3 Mitglieder: Meilenstein")
	Server.departments.request_leave(3)
	Server.departments.request_join(3, department.id)
	var milestone_count: int = department.chronicle.filter(func(entry: Dictionary) -> bool:
		return entry["kind"] == DepartmentRegistry.CHRONICLE_MILESTONE).size()
	assert_eq(milestone_count, 1, "Austreten und Wiederkommen zählt nicht doppelt")
	Server.departments.record_camp("acc_2", "Pfingstlager", "Ritter vom Gratspitz")
	assert_string_contains(String(department.chronicle[-1]["text"]), "Biber", "Lager mit Lagerleitung")
	Server.departments.record_camp("acc_leader", "Sommerlager", "Die verschollene Expedition")
	assert_eq(department.chronicle[-1]["kind"], DepartmentRegistry.CHRONICLE_MILESTONE, "2. Lager: Meilenstein")
	assert_eq(int(department.stats["camps"]), 2)
	var names: Array[String] = ["Fuchs", "Biber"]
	Server.departments.record_building(department.id, "Waldhütte", names)
	assert_eq(department.chronicle[-1]["kind"], DepartmentRegistry.CHRONICLE_BUILDING)
	var restored: Department = Department.from_dict(JSON.parse_string(JSON.stringify(department.to_dict())))
	assert_eq(int(restored.stats["camps"]), 2, "Zähler gespeichert")
	assert_eq(restored.chronicle.size(), department.chronicle.size(), "Chronik gespeichert")
	cfg.member_milestones = milestones
	cfg.camp_milestones = camp_milestones


func test_panel_pages() -> void:
	var hud: Node = _main.get_node("HUD")
	Events.guild_requested.emit("")
	await wait_process_frames(1)
	var panel: GuildPanel = hud.get_open_panel() as GuildPanel
	assert_not_null(panel, "Fenster offen")
	assert_eq(panel.page, GuildPanel.PAGE_DIRECTORY, "ohne Abteilung: Verzeichnis")
	panel.show_page(GuildPanel.PAGE_FOUND)
	_found()
	await wait_process_frames(1)
	assert_eq(panel.page, GuildPanel.PAGE_OVERVIEW, "nach dem Gründen: Übersicht")
	var shown: String = "\n".join(panel.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
	assert_string_contains(shown, "Du bist das letzte Mitglied.")
	for page: String in [GuildPanel.PAGE_MEMBERS, GuildPanel.PAGE_STORAGE, GuildPanel.PAGE_LOG, GuildPanel.PAGE_SETTINGS]:
		panel.show_page(page)
		assert_eq(panel.page, page, "Seite %s" % page)
	Server.get_state(LEADER).inventory.add("sternenlaterne", 1)
	Server.get_state(LEADER).inventory.add("holz", 1)
	panel.show_page(GuildPanel.PAGE_STORAGE)
	var texts: String = "\n".join(panel.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
	assert_string_contains(texts, "1 × Holz")
	assert_false(texts.contains("Sternenlaterne"), "was einem gehört, steht nicht zum Einlagern da")
	hud.close_panel()
