# Lager-Durchstich (Konzept 10.8, Meilenstein M5): die 7 Schritte im echten Spiel, alles über Anfragen.
#   1. Lager auswählen  2. Programm festlegen  3. Material  4. Start  5. Aktivität  6. Abschluss  7. Speichern
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const TEMPLATE: String = "wochenendlager_falkennest"

var _main: Node
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_state().pfadiname = "Kompass"  # sonst käme noch die Taufe (test_camp_baptism.gd)
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _camp() -> CampState:
	return _state().camp


func _node(path: String) -> Node3D:
	return _main.get_node("World/" + path)


# Etwas auf dem eigenen Lagerplatz.
func _camp_node(path: String) -> Node3D:
	return get_tree().get_first_node_in_group(CampSite.GROUP).get_node(path)


func _go_to(target: Node3D) -> void:
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _use(target: Node3D) -> RequestResult:
	await _go_to(target)
	return Server.request_interact(PLAYER_ID, target.get_node("Interactable") as Interactable)


func _talk(npc_name: String) -> void:
	var npc := _camp_node(npc_name) as Npc
	await _go_to(npc)
	Server.request_talk(PLAYER_ID, npc)


func test_0_template_matches_ecamp_format() -> void:
	var template: CampTemplate = GameData.get_camp_template(TEMPLATE)
	assert_not_null(template, "Vorlage aus data/camps/templates/ geladen")
	assert_eq(template.days, 2)
	assert_eq(template.activities.size(), 6)
	for activity: Dictionary in template.activities:
		assert_not_null(GameData.get_camp_activity_type(activity["activity_type"]), "Typ für %s" % activity["id"])
		var mission: QuestData = GameData.get_quest(template.mission_id(activity["id"]))
		assert_not_null(mission, "aus jeder Aktivität wird eine Mission")
		assert_eq(mission.category, "camp")
	assert_eq(template.get_activity("zmittag")["activity_type"], "kochen", "Kategorie ES → Kochen (Zuordnung)")


func test_1_select_camp() -> void:
	assert_false(Server.camps.request_select(PLAYER_ID, TEMPLATE).ok, "nur an der Lagerplanungs-Tafel")
	await _go_to(_node("Interactables/CampBoardHeim"))
	assert_true(Server.camps.request_select(PLAYER_ID, TEMPLATE).ok)
	assert_eq(_camp().phase, CampState.PLANNING)


func test_2_plan_program() -> void:
	assert_true(Server.camps.request_set_block(PLAYER_ID, "zmittag", 1, 1).ok)
	assert_true(Server.camps.request_set_block(PLAYER_ID, "gelaendespiel", 1, 2).ok)
	assert_false(_camp().program_problem(GameData.camp_rules).is_empty(), "2 Blöcke an einem Tag reichen nicht")
	assert_false(Server.camps.request_set_block(PLAYER_ID, "zmittag", 3, 0).ok, "Tag 3 gibt es nicht")
	assert_false(Server.camps.request_set_block(PLAYER_ID, "kino", 2, 0).ok, "unbekannte Aktivität")
	assert_true(Server.camps.request_set_block(PLAYER_ID, "knotenkurs", 2, 0).ok)
	assert_eq(_camp().program_problem(GameData.camp_rules), "", "3 Blöcke auf 2 Tage: gültig")
	assert_true(Server.camps.request_set_block(PLAYER_ID, "knotenkurs", 2, 1).ok, "verschieben")
	assert_eq(_camp().program.size(), 3, "eine Aktivität steht nur einmal im Programm")


func test_3_and_4_material_and_start() -> void:
	var missing: Dictionary = CampService.missing_material(_state())
	assert_eq(missing.get("brot", 0), 2, "Brot fehlt")
	assert_eq(missing.get("seil", 0), 2, "Seil: Geländespiel + Knotenkurs")
	assert_false(Server.camps.request_start(PLAYER_ID).ok, "ohne Material kein Lagerstart")
	_state().inventory.add("brot", 2)
	_state().inventory.add("apfel", 2)
	_state().inventory.add("seil", 2)
	assert_true(CampService.missing_material(_state()).is_empty())
	var batzen: int = _state().progression.batzen
	var budget: Dictionary = CampService.current_budget(_state())
	assert_true(Server.camps.request_start(PLAYER_ID).ok)
	assert_eq(_state().progression.batzen, batzen - _camp().contribution + int(budget["food"]),
		"Lagerbeitrag bezahlt, Lebensmittel aus der Lagerkasse zurück")
	assert_eq(int(_camp().budget["balance"]), int(budget["balance"]), "Budget beim Start festgehalten")
	assert_true(_state().quest_log.is_active("camp_platz"), "zuerst einen Platz suchen")
	var middle: Vector3 = (_main.get_node("World") as GameWorld).ground_position(Vector3(23.5, 0, 47))
	_player.global_position = middle + Vector3(0, 0.1, -13)
	await wait_physics_frames(3)
	assert_true(Server.request_build(PLAYER_ID, "lagerplatz", Transform3D(Basis(), middle)).ok)
	assert_true(_state().quest_log.is_active("aemtli_material"), "eigenes Ämtli wird eine Aufgabe")
	assert_false(_state().quest_log.is_active("aemtli_kueche"), "Küche macht Ayla")
	assert_eq(_camp().phase, CampState.RUNNING)
	assert_eq(_state().inventory.count("brot"), 0, "Lebensmittel in die Lagerküche")
	assert_eq(_state().inventory.count("seil"), 2, "Seile bleiben im Rucksack")
	assert_true(_state().quest_log.is_active("camp_%s_zmittag" % TEMPLATE), "erster Block ist eine Mission")
	await wait_process_frames(2)
	assert_true(_camp_node("Tents").visible, "Zelte stehen")
	assert_true(_camp_node("Gate").can_process(), "das Lagertor hat eine Kollision")


func test_5_do_activities() -> void:
	assert_true((await _use(_camp_node("Kochstelle"))).ok)
	await _talk("Hilfe")
	assert_true(_state().quest_log.is_completed("camp_%s_zmittag" % TEMPLATE) \
		or _camp().block_index == 1, "Zmittag geschafft")
	assert_eq(_camp().block_index, 1)
	assert_true(_state().quest_log.is_active("camp_%s_gelaendespiel" % TEMPLATE), "nächster Block beginnt")


func test_7a_save_in_the_middle_of_the_camp() -> void:
	var saved: Dictionary = _state().to_dict()
	var restored := PlayerState.new(99, 10)
	restored.load_from_dict(saved)
	assert_eq(restored.camp.phase, CampState.RUNNING, "Lager läuft nach dem Laden weiter")
	assert_eq(restored.camp.block_index, 1, "an derselben Stelle")
	# Spielstand ohne laufende Mission (z. B. alter Stand): resume trägt sie wieder ein.
	saved["quests"] = {"active": {}, "completed": []}
	Server.restore_player(PLAYER_ID, _state().account_id, saved)
	assert_true(_state().quest_log.is_active("camp_%s_gelaendespiel" % TEMPLATE), "Mission wieder im Tagebuch")


func test_6_finish_camp() -> void:
	# Geländespiel
	var location: Node3D = _camp_node("PostenLocation")
	_player.global_position = location.global_position + Vector3(0, 0.5, 0)
	_player.reset_physics_interpolation()
	await wait_physics_frames(6)
	assert_true((await _use(_camp_node("Posten"))).ok)
	assert_true((await _use(_camp_node("Fahne"))).ok)
	assert_eq(_camp().block_index, 2, "Geländespiel geschafft")
	# Ämtli Material: Materialzelt ordnen, dann Luca Bescheid geben (zusammen mit dem Knotenkurs)
	assert_true((await _use(_camp_node("Materialzelt"))).ok)
	# Knotenkurs: zwei Knoten an der Knotentafel, dann zu Luca
	await _go_to(_camp_node("KnotTable"))
	var knot: KnotData = GameData.get_knot("samariterknoten")
	assert_true(Server.request_tie_knot(PLAYER_ID, knot.id, knot.order).ok)
	assert_true(Server.request_tie_knot(PLAYER_ID, knot.id, knot.order).ok)
	await _talk("Leitung")
	assert_eq(_camp().phase, CampState.TEARDOWN, "alle Blöcke geschafft → Abbau")
	assert_has(_camp().duties_done, "material", "Ämtli erledigt")
	assert_false(_state().quest_log.is_active("aemtli_material"))
	assert_true(_state().quest_log.is_active("camp_abbau"))
	var batzen: int = _state().progression.batzen
	assert_true((await _use(_camp_node("Zelte"))).ok)
	assert_true((await _use(_camp_node("Aufraeumen"))).ok)
	await _talk("Leitung")
	assert_eq(_camp().phase, "", "Lager abgeschlossen")
	assert_eq(_camp().chronicle.size(), 1, "Eintrag in der Lagerchronik")
	assert_eq(_camp().chronicle[0]["activities"].size(), 3)
	assert_eq(_camp().chronicle[0]["duties"].size(), GameData.get_camp_duties().size(), "Ämtli in der Chronik")
	assert_true(_camp().chronicle[0].has("surplus"), "Lagerkasse in der Chronik")
	assert_gt(_state().progression.batzen, batzen, "Belohnung")
	assert_true(_state().progression.has_badge("erstes_lager"))
	assert_true(_state().progression.has_badge("lager_wochenende_falkennest"), "Lagerabzeichen")
	await wait_process_frames(2)
	assert_eq(get_tree().get_nodes_in_group(CampSite.GROUP).size(), 0, "Platz geräumt")


func test_7b_chronicle_and_badges_survive_saving() -> void:
	var restored := PlayerState.new(99, 10)
	restored.load_from_dict(_state().to_dict())
	assert_eq(restored.camp.chronicle.size(), 1, "Lagerchronik gespeichert")
	assert_true(restored.progression.has_badge("lager_wochenende_falkennest"), "Abzeichen gespeichert")


func test_8_camp_panel_shows_each_phase() -> void:
	var panel: CampPanel = _main.get_node("HUD/Root/Menus/CampPanel")
	await _go_to(_node("Interactables/CampBoardHeim"))
	Events.camp_requested.emit()
	await wait_process_frames(2)
	assert_true(panel.visible, "Tafel öffnet das Lagerfenster")
	assert_false(_camp().ecamp_online, "ohne Docker: Lagerplaner offline gemeldet, Vorlagen gehen trotzdem")
	assert_true(Server.camps.request_select(PLAYER_ID, TEMPLATE).ok)
	assert_true(Server.camps.request_suggest(PLAYER_ID).ok)
	assert_eq(_camp().program.size(), GameData.get_camp_template(TEMPLATE).suggested_program.size())
	for tab: String in [CampPanel.TAB_CALENDAR, CampPanel.TAB_PLANNER, CampPanel.TAB_PROGRAM]:
		panel.show_tab(tab)
		await wait_process_frames(1)
	panel.show_tab(CampPanel.TAB_CALENDAR)
	var calendar: CampCalendar = panel.find_children("*", "CampCalendar", true, false)[0]
	assert_eq(calendar.get_child_count(), GameData.get_camp_template(TEMPLATE).days, "eine Spalte pro Lagertag")
	assert_false(Server.camps.request_ecamp(PLAYER_ID, "save").ok, "Speichern im Lagerplaner nur, wenn er läuft")
	assert_true(Server.camps.request_cancel(PLAYER_ID).ok)
	assert_eq(_camp().phase, "")
	(_main.get_node("HUD") as Hud).close_panel()


func test_9_duties_and_budget() -> void:
	await _go_to(_node("Interactables/CampBoardHeim"))
	assert_true(Server.camps.request_select(PLAYER_ID, TEMPLATE).ok)
	assert_true(Server.camps.request_suggest(PLAYER_ID).ok)
	assert_eq(_camp().duties.get("material"), CampState.ME, "Startverteilung aus data/camps/duties/")
	assert_eq(_camp().contribution, GameData.camp_rules.contribution_default)
	assert_false(Server.camps.request_duty(PLAYER_ID, "material", "Fremder").ok, "nur Leute aus dem Lager")
	assert_false(Server.camps.request_duty(PLAYER_ID, "zauberei", CampState.ME).ok, "unbekanntes Ämtli")
	assert_true(Server.camps.request_duty(PLAYER_ID, "kueche", CampState.ME).ok)
	assert_false(Server.camps.request_duty(PLAYER_ID, "feuer", CampState.ME).ok, "höchstens 2 Ämtli pro Person")
	assert_true(Server.camps.request_duty(PLAYER_ID, "kueche", "Ayla").ok)
	assert_true(Server.camps.request_duty(PLAYER_ID, "material", "Luca").ok)
	assert_false(_camp().duties_problem(GameData.camp_rules).is_empty(), "ohne eigenes Ämtli kein Lager")
	assert_false(CampService.start_problem(_state()).is_empty())
	assert_true(Server.camps.request_duty(PLAYER_ID, "material", CampState.ME).ok)
	assert_false(Server.camps.request_contribution(PLAYER_ID, GameData.camp_rules.contribution_max + 1).ok)
	assert_true(Server.camps.request_contribution(PLAYER_ID, GameData.camp_rules.contribution_min).ok)
	assert_lt(int(CampService.current_budget(_state())["balance"]), 0, "zu tiefer Beitrag: Budget geht nicht auf")
	assert_false(Server.camps.request_start(PLAYER_ID).ok, "Lager startet nur mit aufgehendem Budget")
	var panel: CampPanel = _main.get_node("HUD/Root/Menus/CampPanel")
	Events.camp_requested.emit()
	for tab: String in [CampPanel.TAB_DUTIES, CampPanel.TAB_BUDGET, CampPanel.TAB_PROGRAM]:
		panel.show_tab(tab)
		await wait_process_frames(1)
	(_main.get_node("HUD") as Hud).close_panel()
	assert_true(Server.camps.request_cancel(PLAYER_ID).ok)


func test_10_export_as_template() -> void:
	var dir_path: String = "user://test_camp_exports/"
	await _go_to(_node("Interactables/CampBoardHeim"))
	assert_true(Server.camps.request_select(PLAYER_ID, TEMPLATE).ok)
	assert_true(Server.camps.request_set_block(PLAYER_ID, "zmittag", 1, 0).ok)
	assert_true(Server.camps.request_set_block(PLAYER_ID, "knotenkurs", 2, 2).ok)
	var exported: CampTemplate = CampExport.export_plan(_camp().template(), _camp().program, false, dir_path)
	assert_not_null(exported)
	assert_eq(exported.source, CampTemplate.SOURCE_EXPORT)
	assert_true(exported.id.begins_with(CampExport.ID_PREFIX))
	assert_eq(exported.suggested_program.size(), 2, "mein Programm wird der Vorschlag")
	var loaded: CampTemplate = CampTemplate.load_from_file(dir_path + exported.id + ".json", GameData.camp_mapping)
	assert_eq(loaded.title, exported.title, "Datei im eCamp-Format lesbar")
	assert_eq(loaded.material_items.size(), GameData.get_camp_template(TEMPLATE).material_items.size())
	var second: CampTemplate = CampExport.export_plan(_camp().template(), _camp().program, false, dir_path)
	assert_ne(second.id, exported.id, "zweiter Export überschreibt nichts")
	assert_true(Server.camps.request_cancel(PLAYER_ID).ok)
	for file_name: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path + file_name)
	DirAccess.remove_absolute(dir_path)
