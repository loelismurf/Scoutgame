# Ausbildung in Lindwil: Grenze des Übungsgeländes, Anleitung, Abschluss, und das Vereinsleben in den Dörfern.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = 1

var _main: Node
var _player: Player
var _world: GameWorld


func before_each() -> void:
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_world = _main.get_node("World")
	await wait_physics_frames(5)


func after_each() -> void:
	_main.free()
	Server.reset()


func _quests() -> QuestLog:
	return Server.get_state(PLAYER_ID).quest_log


func _finish_training() -> void:
	_quests().load_from_dict({"completed": ["main_1_1", "main_1_weg", "main_1_2", "main_1_3", "main_1_4", "main_1_5"]})
	Server.start_story(PLAYER_ID)


func _go_to(position: Vector3) -> void:
	_player.global_position = _world.ground_position(position, 0.2)
	_player.velocity = Vector3.ZERO
	await wait_physics_frames(3)


func test_the_valley_is_closed_until_the_training_is_done() -> void:
	var border := _world.get_node("TutorialBorder") as TutorialBorder
	assert_true(border.visible, "Absperrungen stehen")
	watch_signals(Events)
	await _go_to(Vector3(506, 0, -92))
	assert_almost_eq(_player.global_position.x, TutorialBorder.CONFIG.limit, 0.5, "hier geht es noch nicht weiter")
	assert_signal_emit_count(Events, "system_message", 1, "ein Hinweis, nicht in jedem Bild einer")
	_quests().load_from_dict({"completed": ["main_1_5", "main_1_6"], "active": {"main_2_1": {"step": 0, "progress": 0}}})
	border.refresh()
	assert_false(border.visible)
	await _go_to(Vector3(506, 0, -92))
	assert_gt(_player.global_position.x, 505.0, "die Welt ist offen")


func test_who_is_far_away_already_is_not_pulled_back() -> void:
	await _go_to(Vector3(700, 0, 0))
	assert_gt(_player.global_position.x, 690.0)


func test_every_gate_lies_inside_the_border() -> void:
	for gate: Vector2 in TutorialBorder.CONFIG.gates:
		assert_lt(maxf(absf(gate.x), absf(gate.y)), TutorialBorder.CONFIG.limit)


func test_training_ends_with_a_knot_a_lesson_and_the_owl() -> void:
	_finish_training()
	assert_true(_quests().is_active("main_1_6"))
	assert_false(_quests().is_active("main_2_1"), "Kapitel 2 wartet")
	await _go_to((_main.get_node("World/Interactables/KnotTableHeim") as Node3D).global_position + Vector3(0, 0, 1.2))
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.MINIGAME_DONE, "knot:samariterknoten"))
	var lesson: LessonData = GameData.get_lesson("eh_notfall")
	await _go_to(Vector3(60, 0, 60))
	assert_false(Server.request_lesson(PLAYER_ID, lesson.id, lesson.right_answers()).ok, "nur am Übungsposten")
	await _go_to((_main.get_node("World/Interactables/UebungspostenHeim") as Node3D).global_position + Vector3(1.0, 0, 0.6))
	var wrong: PackedStringArray = lesson.right_answers()
	wrong[2] = "117"
	assert_false(Server.request_lesson(PLAYER_ID, lesson.id, wrong).ok, "der Server prüft die Antworten")
	assert_true(Server.request_lesson(PLAYER_ID, lesson.id, lesson.right_answers()).ok)
	assert_eq(Server.get_state(PLAYER_ID).progression.get_stat("lessons_erste_hilfe"), 1)
	assert_eq(_quests().get_step("main_1_6"), 2)
	var owl := _main.get_node("World/Interactables/Eule") as Npc
	await _go_to(owl.global_position + Vector3(0, 0, 1.2))
	Server.request_talk(PLAYER_ID, owl)
	assert_true(_quests().is_completed("main_1_6"))
	assert_eq(Server.get_state(PLAYER_ID).progression.get_stat("story_chapter"), 1, "Kapitel 1 abgeschlossen")
	assert_true(_quests().is_active("main_2_1"))
	assert_true(_quests().is_active("side_erste_reise"), "auf ins nächste Dorf")
	assert_eq(GameData.guilds.found_after_chapter, 1, "jetzt darf man eine Abteilung gründen")


func test_lesson_window_solves_a_whole_course() -> void:
	await _go_to((_main.get_node("World/Interactables/UebungspostenHeim") as Node3D).global_position + Vector3(1.0, 0, 0.6))
	Events.lessons_requested.emit("uebermitteln")
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	assert_true(panel.visible)
	for lesson: LessonData in GameData.get_lessons():
		panel.open_topic(lesson.topic)
		panel.start(lesson)
		assert_false(panel.give_answer("falsch"), lesson.id)
		for step: LessonStep in lesson.steps:
			assert_true(panel.give_answer(step.right_answer()), "%s: %s" % [lesson.id, step.prompt])
		assert_null(panel.current_step())
	var progression: Progression = Server.get_state(PLAYER_ID).progression
	assert_eq(progression.get_stat("lessons_learned"), GameData.get_lessons().size())
	for badge: String in ["kurse_erste_hilfe", "kurse_uebermitteln", "kurse_draussen"]:
		assert_true(progression.has_badge(badge), badge)


func test_guide_opens_after_the_intro_and_from_the_pause_menu() -> void:
	var hud := _main.get_node("HUD") as Hud
	hud.open_guide()
	var guide: GuidePanel = _main.get_node("HUD/Root/Menus/GuidePanel")
	assert_true(guide.visible)
	for index: int in GuidePanel.DATA.pages.size():
		guide.show_page(index)
		assert_eq(guide.page(), index)
		assert_false(InputNames.fill(GuidePanel.DATA.pages[index].text).contains("?\n"), "alle Tasten gibt es")
	guide.close_requested.emit()
	assert_false(guide.visible)


func test_every_village_has_a_scout_corner() -> void:
	var planner: WildPlanner = _world.streamer.sampler.planner
	var seen: Dictionary[int, int] = {}
	for plan: SettlementPlan in planner.settlements_in(Rect2(-6000, -6000, 12000, 12000)):
		if plan.founded_day > 0 or seen.get(plan.kind, 0) >= 6:
			continue
		seen[plan.kind] = seen.get(plan.kind, 0) + 1
		var village: Settlement = Settlement.create(plan, planner.config)
		add_child(village)
		village.grow(0)
		assert_not_null(village.get_node_or_null("Dorffeuer"), plan.name)
		assert_not_null(village.get_node_or_null("Uebungsposten"), plan.name)
		var things: Array[Vector2] = []
		for child: Node in village.get_children():
			if child is GuildBoard or child is KnotTable or child is LessonPost or child is Campfire or child is CampBoard:
				var spot := Vector2((child as Node3D).position.x, (child as Node3D).position.z)
				assert_gt(village._road_distance(spot), planner.config.road_width * 0.5, "%s: %s steht nicht auf der Strasse" % [plan.name, child.name])
				assert_gt(village._wall_distance(spot), 1.5, "%s: %s steht nicht am Haus" % [plan.name, child.name])
				for other: Vector2 in things:
					assert_gt(other.distance_to(spot), 2.0, "%s: %s hat Platz" % [plan.name, child.name])
				things.append(spot)
		assert_gte(things.size(), 4, plan.name)
		village.free()
	assert_eq(seen.size(), 3, "Dorf, Weiler und Alpdorf geprüft")
