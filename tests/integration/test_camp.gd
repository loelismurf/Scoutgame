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


func _go_to(target: Node3D) -> void:
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _use(target: Node3D) -> RequestResult:
	await _go_to(target)
	return Server.request_interact(PLAYER_ID, target.get_node("Interactable") as Interactable)


func _talk(npc_name: String) -> void:
	var npc := _node("Interactables/" + npc_name) as Npc
	await _go_to(npc)
	Server.request_talk(PLAYER_ID, npc)


func test_0_template_matches_ecamp_format() -> void:
	var template: CampTemplate = GameData.get_camp_template(TEMPLATE)
	assert_not_null(template, "Vorlage aus data/camps/templates/ geladen")
	assert_eq(template.days, 2)
	assert_eq(template.activities.size(), 5)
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
	assert_true(Server.camps.request_start(PLAYER_ID).ok)
	assert_eq(_camp().phase, CampState.RUNNING)
	assert_eq(_state().inventory.count("brot"), 0, "Lebensmittel in die Lagerküche")
	assert_eq(_state().inventory.count("seil"), 2, "Seile bleiben im Rucksack")
	assert_true(_state().quest_log.is_active("camp_%s_zmittag" % TEMPLATE), "erster Block ist eine Mission")
	await wait_process_frames(2)
	assert_true((_node("CampSite") as CampSite).visible, "Zelte stehen auf der Lagerwiese")


func test_5_do_activities() -> void:
	assert_true((await _use(_node("CampSite/Kochstelle"))).ok)
	await _talk("Ayla")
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
	var location: Node3D = _node("CampSite/PostenLocation")
	_player.global_position = location.global_position + Vector3(0, 0.5, 0)
	_player.reset_physics_interpolation()
	await wait_physics_frames(6)
	assert_true((await _use(_node("CampSite/Posten"))).ok)
	assert_true((await _use(_node("CampSite/Fahne"))).ok)
	assert_eq(_camp().block_index, 2, "Geländespiel geschafft")
	# Knotenkurs: zwei Knoten an der Knotentafel, dann zu Luca
	await _go_to(_node("Interactables/KnotTableHeim"))
	var knot: KnotData = GameData.get_knot("samariterknoten")
	assert_true(Server.request_tie_knot(PLAYER_ID, knot.id, knot.order).ok)
	assert_true(Server.request_tie_knot(PLAYER_ID, knot.id, knot.order).ok)
	await _talk("Luca")
	assert_eq(_camp().phase, CampState.TEARDOWN, "alle Blöcke geschafft → Abbau")
	assert_true(_state().quest_log.is_active("camp_abbau"))
	var batzen: int = _state().progression.batzen
	assert_true((await _use(_node("CampSite/Zelte"))).ok)
	assert_true((await _use(_node("CampSite/Aufraeumen"))).ok)
	await _talk("Luca")
	assert_eq(_camp().phase, "", "Lager abgeschlossen")
	assert_eq(_camp().chronicle.size(), 1, "Eintrag in der Lagerchronik")
	assert_eq(_camp().chronicle[0]["activities"].size(), 3)
	assert_gt(_state().progression.batzen, batzen, "Belohnung")
	assert_true(_state().progression.has_badge("erstes_lager"))
	assert_true(_state().progression.has_badge("lager_wochenende_falkennest"), "Lagerabzeichen")
	await wait_process_frames(2)
	assert_false((_node("CampSite") as CampSite).visible, "Lagerwiese wieder leer")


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
