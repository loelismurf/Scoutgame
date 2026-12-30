# Die Geschichte rund um das Freischalten der Welt, wirklich durchgespielt: alle 25 Start-Quests, der Abschluss der Ausbildung,
# Kapitel 2 und Kapitel 3. (Kapitel 1 bis zum Feuer: test_story.gd, Kapitel 4 bis 7: test_story_late.gd.)
extends QuestPlayTest


func test_1_all_start_quests() -> void:
	_start_after("main_1_5")
	var tasks: Array = GameData.get_chapter_of_quest("main_1_5").quest_ids.filter(func(id: String) -> bool: return id.begins_with("start_"))
	assert_eq(tasks.size(), 25)
	for id: String in tasks:
		assert_true(TutorialBorder.CONFIG.holds(_quests()), "bis zum Schluss bleibt das Tal zu")
		if not _quests().is_completed(id):
			assert_true(await _play(id), id)
	assert_true(_quests().is_active("main_1_6"), "alle geholfen: Es geht weiter")


func test_2_the_training_opens_the_world() -> void:
	_start_after("start_steinring")
	assert_true(await _play("main_1_6"))
	assert_false(TutorialBorder.CONFIG.holds(_quests()), "die Strassen sind offen")
	assert_eq(_state().progression.get_stat("story_chapter"), 1)
	for id: String in ["main_2_1", "side_erste_reise", "side_fuchsenrueti"]:
		assert_true(_quests().is_active(id), "%s beginnt" % id)


func test_3_chapter_2() -> void:
	_start_after("main_1_6")
	assert_true(await _play("main_2_1"))
	assert_true(await _play("main_2_2"))
	assert_eq(_state().progression.get_stat("story_chapter"), 2)


func test_4_chapter_3() -> void:
	_start_after("main_2_2")
	assert_true(await _play("main_3_1"))
	assert_eq(_state().inventory.count("kompass"), 1, "den braucht man für den nächsten Schritt")
	for id: String in ["main_3_2", "main_3_3", "main_3_4", "main_3_5"]:
		assert_true(await _play(id), id)
	assert_eq(_state().progression.get_stat("story_chapter"), 3)
	assert_true(_quests().is_active("main_4_1"), "weiter mit dem Rudel")


# Wer die Geschichte liegen lässt, hat trotzdem etwas zu tun: Diese Aufgaben brauchen nur die fertige Ausbildung.
func test_5_side_quests_do_not_need_the_story() -> void:
	_start_after("main_1_6")
	_state().inventory.add("angelrute", 1)
	for id: String in ["side_feuerholz", "scout_aussicht", "side_knotenkunde", "side_stallhilfe", "side_ferkel", "side_nero", "side_wolle",
			"side_tierfotos", "side_rehfoto", "side_ruhige_hand", "side_lagerlied", "side_kanurunde", "side_erster_fang", "side_seeglocke"]:
		var quest: QuestData = GameData.get_quest(id)
		assert_true(await _accept(quest), "%s: %s bietet die Aufgabe an" % [id, quest.giver_npc_id])
		if _quests().is_active(id):
			assert_true(await _play(id), id)
