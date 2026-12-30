# Quests zu den Etappen der Wolf- und Pfadistufe (E-167): Für jede Etappe gibt es welche, sie hängen nicht an der Hauptgeschichte,
# und jede lässt sich im echten Spiel zu Ende spielen.
extends QuestPlayTest

const STEPS: Array[String] = ["wolf_etappe_1", "wolf_etappe_2", "wolf_etappe_3", "pfadi_etappe_1", "pfadi_etappe_2", "pfadi_etappe_3"]
const FREE_AFTER: String = "main_1_6"
## Zähler, die jedes Mal steigen. Andere (z. B. «people_met») zählen eine Sache nur einmal und wären irgendwann nicht mehr zu schaffen.
const REPEATABLE_COUNTERS: Array[String] = ["emotes_sent", "walked_m", "good_deeds", "crafted_at:feuerstelle"]


func _quests_of(badge_id: String) -> Array:
	return GameData.get_all_quests().filter(func(quest: QuestData) -> bool: return quest.step_badge == badge_id)


# So weit sein, dass diese Etappe an der Reihe ist: Ausbildung fertig, Etappen davor verdient, von der Geschichte sonst nichts.
func _arrive_at(badge_id: String) -> void:
	_quests().load_from_dict({"completed": [FREE_AFTER]})
	var progression: Progression = _state().progression
	progression.load_from_dict({"stage": GameData.get_badge(badge_id).stage})
	for earlier: String in STEPS.slice(0, STEPS.find(badge_id)):
		progression.badges.append(earlier)
		progression.stats["badge:" + earlier] = 1


# Braucht diese Quest etwas aus der Hauptgeschichte nach dem Freischalten?
func _needs_story(quest_id: String) -> bool:
	if quest_id == FREE_AFTER:
		return false
	var quest: QuestData = GameData.get_quest(quest_id)
	if quest.category == "main" and FREE_AFTER in _all_before(quest_id):
		return true
	return quest.required_quests.any(_needs_story)


func _all_before(quest_id: String) -> Array[String]:
	var result: Array[String] = []
	for required_id: String in GameData.get_quest(quest_id).required_quests:
		result.append(required_id)
		result.append_array(_all_before(required_id))
	return result


func test_every_step_has_quests_without_the_story() -> void:
	for badge_id: String in STEPS:
		var quests: Array = _quests_of(badge_id)
		assert_eq(quests.size(), 4, badge_id)
		var questions: Array = GameData.get_badge(badge_id).tasks.map(func(task: BadgeTask) -> String: return task.question_id())
		for quest: QuestData in quests:
			assert_eq(quest.required_quests, [FREE_AFTER] as Array[String], "%s: nur die Ausbildung" % quest.id)
			for objective: QuestObjective in quest.objectives:
				if objective is SignatureObjective:
					for question_id: String in (objective as SignatureObjective).question_ids:
						assert_has(questions, question_id, "%s: Die Frage gehört zur Etappe, sonst stellt sie niemand" % quest.id)
				elif objective is CountObjective:
					assert_has(REPEATABLE_COUNTERS, (objective as CountObjective).counter, quest.id)


func test_no_step_waits_for_the_story() -> void:
	assert_true(_needs_story("main_3_1"), "Gegenprobe")
	assert_true(_needs_story("side_rudelsamstag"), "Gegenprobe")
	assert_false(_needs_story("main_1_5"), "Gegenprobe")
	for badge_id: String in STEPS:
		for task: BadgeTask in GameData.get_badge(badge_id).tasks:
			var ways: Array[String] = [task.stat]
			ways.append_array(task.also)
			assert_true(ways.any(func(stat: String) -> bool: return not stat.begins_with("quest:") or not _needs_story(stat.trim_prefix("quest:"))),
				"%s: «%s» geht auch ohne die Geschichte" % [badge_id, task.text])


func test_quests_wait_for_their_step() -> void:
	_arrive_at("wolf_etappe_1")
	assert_eq(_offered_steps(), ["wolf_etappe_1"])
	_quests().load_from_dict({})
	assert_eq(_offered_steps(), [], "zuerst die Ausbildung")
	_arrive_at("wolf_etappe_3")
	assert_eq(_offered_steps(), ["wolf_etappe_1", "wolf_etappe_2", "wolf_etappe_3"], "Früheres darf man nachholen")
	_arrive_at("pfadi_etappe_1")
	assert_has(_offered_steps(), "pfadi_etappe_1")
	assert_does_not_have(_offered_steps(), "pfadi_etappe_2")
	_state().progression.stage = "wolf"
	assert_does_not_have(_offered_steps(), "pfadi_etappe_1", "erst in der Pfadistufe")


func _offered_steps() -> Array:
	return STEPS.filter(func(badge_id: String) -> bool:
		return _quests_of(badge_id).all(func(quest: QuestData) -> bool: return HomeService.can_accept(get_tree(), _state(), quest)))


func test_wolf_quests_can_be_played() -> void:
	for badge_id: String in STEPS.slice(0, 3):
		await _play_step(badge_id)


func test_pfadi_quests_can_be_played() -> void:
	for badge_id: String in STEPS.slice(3):
		await _play_step(badge_id)


func _play_step(badge_id: String) -> void:
	_arrive_at(badge_id)
	for quest: QuestData in _quests_of(badge_id):
		_state().inventory.load_from_dict({})
		assert_true(await _accept(quest), "%s: %s bietet sie an" % [quest.id, quest.giver_npc_id])
		if _quests().is_active(quest.id):
			assert_true(await _play(quest.id), quest.id)
	for task: BadgeTask in GameData.get_badge(badge_id).tasks:
		if not task.also.is_empty():
			assert_true(task.is_done(_state().progression), "%s: «%s» ist mit der Quest erfüllt" % [badge_id, task.text])


func test_counting_starts_when_the_goal_does() -> void:
	_arrive_at("wolf_etappe_2")
	var quest: QuestData = GameData.get_quest("step_wolf2_stock")
	Server.count_stat(PLAYER_ID, "walked_m", 5000)
	_quests().load_from_dict({"completed": [FREE_AFTER], "active": {quest.id: {"step": 1, "progress": 0}}})
	Server.count_stat(PLAYER_ID, "walked_m", 400)
	assert_eq(_quests().get_progress(quest.id), 400, "frühere Kilometer zählen nicht")
	Server.count_stat(PLAYER_ID, "walked_m", 700)
	assert_eq(_quests().get_step(quest.id), 2)


func test_signatures_that_are_there_count_at_once() -> void:
	_arrive_at("wolf_etappe_1")
	Server.raise_stat(PLAYER_ID, "wissen:sos", 1)
	_quests().load_from_dict({"completed": [FREE_AFTER], "active": {"step_wolf1_botschaft": {"step": 0, "progress": 0}}})
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.MINIGAME_DONE, "lesson:ue_geheimschrift"))
	assert_eq(_quests().get_step("step_wolf1_botschaft"), 1)
	assert_eq(_quests().get_progress("step_wolf1_botschaft"), 1)
	var goal := _quests().get_current_objective("step_wolf1_botschaft") as SignatureObjective
	assert_eq(goal.open_examiners(_state().progression), ["npc_eule"] as Array[String], "der Zeiger führt zu dem, was fehlt")
	assert_string_contains(goal.get_status(_state()), "Eule")


func test_pass_and_journal_show_the_quests() -> void:
	_arrive_at("wolf_etappe_1")
	_quests().load_from_dict({"completed": [FREE_AFTER, "step_wolf1_knoten"], "active": {"step_wolf1_helfen": {"step": 0, "progress": 0}}})
	var hud: Hud = _main.get_node("HUD")
	var pass_panel: ProfilePanel = hud.get_node("%ProfilePanel")
	hud.open_panel(pass_panel)
	pass_panel.show_stage("wolf")
	pass_panel.show_badge("wolf_etappe_1")
	assert_string_contains(_text_of(pass_panel, "Quest_step_wolf1_knoten"), "✓")
	assert_string_contains(_text_of(pass_panel, "Quest_step_wolf1_helfen"), "→")
	assert_string_contains(_text_of(pass_panel, "Quest_step_wolf1_znueni"), "○")
	hud.open_panel(hud.get_node("%JournalPanel"))
	var texts: Array = hud.get_node("%JournalPanel").find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	assert_has(texts, "Für deine Etappe")
	hud.close_panel()


func _text_of(panel: Control, row: String) -> String:
	return (panel.find_child(row, true, false).get_child(0) as Label).text
