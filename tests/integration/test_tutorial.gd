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


# Die Aufgaben der Leute im Tal, zwischen dem Feuer und dem Abschluss der Ausbildung (data/quests/start/).
func _start_tasks() -> Array:
	return TutorialBorder.CONFIG.get_quest_ids().filter(func(id: String) -> bool: return id.begins_with("start_"))


func _finish_training() -> void:
	_quests().load_from_dict({"completed": ["main_1_1", "main_1_weg", "main_1_2", "main_1_3", "main_1_5"] + _start_tasks()})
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


# Runde für Runde: Erst wenn alle fünf erledigt sind, kommen die nächsten. Die Meldung ist jedes Mal nur eine.
func test_the_valley_needs_help_before_the_world_opens() -> void:
	var tasks: Array = _start_tasks()
	assert_eq(tasks.size(), 25)
	var messages: Array[String] = []
	var collect := func(_id: int, title: String, _text: String) -> void: messages.append(title)
	Server.player_message.connect(collect)
	var done: Array = ["main_1_1", "main_1_weg", "main_1_2", "main_1_3", "main_1_5"]
	for round_index: int in 5:
		messages.clear()
		_quests().load_from_dict({"completed": done})
		Server.start_story(PLAYER_ID)
		var now: Array = tasks.slice(round_index * 5, round_index * 5 + 5)
		for id: String in tasks:
			assert_eq(_quests().is_active(id), id in now, "Runde %d: %s" % [round_index + 1, id])
		assert_eq(messages, ["5 neue Aufgaben"] as Array[String])
		assert_false(_quests().is_active("main_1_6"), "die Ausbildung ist noch nicht fertig")
		assert_true(TutorialBorder.CONFIG.holds(_quests()), "das Tal bleibt zu")
		for id: String in now:
			var quest: QuestData = GameData.get_quest(id)
			assert_false(quest.summary.is_empty(), id)
			for objective: QuestObjective in quest.objectives.slice(0, -1):
				assert_true(objective is TalkObjective or not objective.reminder.is_empty(), "%s: die Figur sagt, worum es geht" % id)
		done += now
	Server.player_message.disconnect(collect)
	_finish_training()
	assert_true(_quests().is_active("main_1_6"))


# Alles, was die Aufgaben brauchen, steht im Tannental: Man darf es noch nicht verlassen.
func test_every_start_task_can_be_done_in_the_valley() -> void:
	var markers: QuestMarkers = get_tree().get_first_node_in_group(QuestMarkers.GROUP)
	for id: String in _start_tasks():
		for objective: QuestObjective in GameData.get_quest(id).objectives:
			if objective is TalkObjective or objective is DeliverObjective or objective is InteractObjective or objective is GoToObjective:
				var targets: Array[Node3D] = markers.find_targets(objective)
				assert_gt(targets.size(), 0, "%s: %s" % [id, objective.description])
				for target: Node3D in targets:
					assert_lt(maxf(absf(target.global_position.x), absf(target.global_position.z)), TutorialBorder.CONFIG.limit, id)
			elif objective is CollectObjective:
				assert_false(ItemSources.hint((objective as CollectObjective).item).is_empty(), "%s: Fundort bekannt" % id)


func test_old_saves_skip_the_new_tasks() -> void:
	for state: Dictionary in [{"completed": ["main_1_5"], "active": {"main_1_6": {"step": 1, "progress": 0}}},
			{"completed": ["main_1_5", "main_1_6", "main_2_1", "main_2_2"]}]:
		_quests().load_from_dict(state)
		Server.start_story(PLAYER_ID)
		assert_false(_quests().get_active_ids().any(func(id: String) -> bool: return id.begins_with("start_")), "wer weiter ist, muss nicht zurück")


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


# Merkwörter zum Morsen: Silbe mit O = lang, ohne O = kurz. Das O ist immer fett und passt zum gesendeten Zeichen.
func test_morse_words_show_every_o_in_bold() -> void:
	var words := RegEx.create_from_string("(?:\\[/?b\\]|\\p{L})+(?:-(?:\\[/?b\\]|\\p{L})+)+")
	var found: int = 0
	for lesson: LessonData in GameData.get_lessons("uebermitteln"):
		for step: LessonStep in lesson.steps:
			var hit: RegExMatch = words.search(step.explanation)
			if hit == null or not ("[b]O" in hit.get_string() or step.explanation.begins_with("Merkhilfe")):
				continue
			var word: String = hit.get_string()
			var code: String = ""
			for syllable: String in word.split("-"):
				code += "-" if "[b]O[/b]" in syllable else "."
			assert_eq(code, step.picture.get_slice(":", 1) if step.kind == LessonStep.Kind.TEXT else step.answer, word)
			assert_false("o" in word.replace("[b]O[/b]", "").to_lower(), "jedes O ist fett: " + word)
			found += 1
	assert_eq(found, 3, "A und N, dazu A mit Flaggen")
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	var label: RichTextLabel = panel.make_rich_label("a-T[b]O[/b]M")
	add_child_autofree(label)
	assert_eq(label.get_parsed_text(), "a-TOM", "die Auszeichnung selbst sieht man nicht")


# Morsebaum: im Fenster zu sehen, und zum Drucken genau A6.
func test_morse_tree_is_shown_and_printed_in_a6() -> void:
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	var with_sheet: Array[LessonData] = GameData.get_lessons().filter(func(lesson: LessonData) -> bool: return not lesson.sheet.is_empty())
	assert_eq(with_sheet.size(), 5, "die fünf Morsekurse")
	for lesson: LessonData in with_sheet:
		panel.start(lesson)
		panel.show_sheet(true)
		assert_true(panel._card.visible, "beim Üben steht die Karte neben der Aufgabe")
		panel.give_answer(lesson.steps[0].right_answer())
		panel._show_step()
		assert_true(panel._card.visible, "sie bleibt bei der nächsten Aufgabe")
		panel.start(lesson, true)
		assert_false(panel._card.visible, "in der Prüfung nicht")
		panel.show_sheet(true)
		assert_false(panel._card.visible, "auch nicht auf Umwegen")
		for step: LessonStep in lesson.steps:
			if step.kind == LessonStep.Kind.MORSE:
				assert_does_not_match_code(step)
	panel.start(GameData.get_lesson("eh_notfall"), true)
	assert_false(panel.exam, "ohne Karte gibt es keine Prüfung")
	var texture: Texture2D = PrintSheet.texture("morsebaum")
	assert_almost_eq(texture.get_size().aspect(), 148.0 / 105.0, 0.01)
	var folder: String = "user://test_druck/"
	var page: String = PrintSheet.write_files("morsebaum", folder)
	var html: String = FileAccess.get_file_as_string(page)
	assert_string_contains(html, 'width="148mm" height="105mm"')
	assert_eq(FileAccess.get_file_as_string(folder + "morsebaum_a6.svg"), FileAccess.get_file_as_string("res://assets/print/morsebaum_a6.svg"))
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)


# In der Prüfung verrät die Aufgabe nicht, was kurz und was lang ist.
func assert_does_not_match_code(step: LessonStep) -> void:
	assert_false(step.exam_prompt.is_empty(), step.prompt)
	for hint: String in ["kurz", "lang", "Punkt", "Strich"]:
		assert_false(hint in step.exam_prompt, step.exam_prompt)


func test_exam_is_remembered_by_the_server() -> void:
	await _go_to((_main.get_node("World/Interactables/UebungspostenHeim") as Node3D).global_position + Vector3(1.0, 0, 0.6))
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	var progression: Progression = Server.get_state(PLAYER_ID).progression
	var lesson: LessonData = GameData.get_lesson("ue_morsen")
	var before: int = progression.get_stat("lesson:ue_morsen")  # ein früherer Test kann den Kurs schon gelöst haben
	for as_exam: bool in [false, true]:
		assert_eq(progression.get_stat("exam:ue_morsen"), 0)
		panel.start(lesson, as_exam)
		for step: LessonStep in lesson.steps:
			panel.give_answer(step.right_answer())
	assert_eq(progression.get_stat("exam:ue_morsen"), 1, "nur die Prüfung zählt als Prüfung")
	assert_eq(progression.get_stat("lesson:ue_morsen"), before + 2, "beides zählt als Kurs")
	var first_aid: LessonData = GameData.get_lesson("eh_notfall")
	Server.request_lesson(PLAYER_ID, first_aid.id, first_aid.right_answers(), true)
	assert_eq(progression.get_stat("exam:eh_notfall"), 0, "ohne Karte keine Prüfung")


# Vorspielen: Punkt und Strich dauern richtig lang, und der Weg auf der Karte führt zum gesendeten Zeichen.
func test_morse_is_played_and_lights_up_the_way() -> void:
	var parts: Array[Dictionary] = MorsePlayback.timeline(".- .", MorsePlayback.CONFIG)
	assert_eq(parts.map(func(part: Dictionary) -> String: return part["path"]), [".", ".", ".-", ".-", ".", "."])
	assert_almost_eq(parts[2]["seconds"] / parts[0]["seconds"], 3.0, 0.01, "Strich = drei Punkte")
	assert_true(parts[3]["done"], "nach dem Strich ist das A fertig")
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	var lesson: LessonData = GameData.get_lesson("ue_morsen_empfangen")
	panel.start(lesson)
	panel._show_step()  # nach der Theorie
	var playback: MorsePlayback = _playback(panel)
	panel.show()
	playback.start()
	panel.hide()
	assert_false(playback.is_playing(), "Fenster zu: Ton aus")
	playback.start()
	assert_true(playback.is_lit)
	assert_false(panel._card.visible, "beim Empfangen bleibt die Karte zu, sonst wäre die Lösung verraten")
	panel._toggle.pressed.emit()
	playback.start()
	assert_true(panel._card.visible, "ausser man öffnet sie selbst")
	assert_eq(panel._morse_card.path, "-", "dann leuchtet der Weg mit")
	for index: int in 40:
		playback._process(0.1)
	assert_false(playback.is_playing())
	assert_eq(panel._morse_card.path, "-.", "der Weg zum N bleibt stehen")
	assert_true(panel._morse_card.done)
	panel.start(lesson, true)
	_playback(panel).start()
	assert_false(panel._card.visible, "in der Prüfung nur Lampe und Ton")
	panel.start(GameData.get_lesson("ue_morsen_zahlen"), true)
	panel.give_answer(panel.current_step().right_answer())
	panel._show_step()
	assert_null(_playback(panel), "in der Prüfung wird nichts vorgemacht, was man senden soll")


# Beim Empfangen zeigt erst die Lösung den Weg: Karte auf, nochmals abspielen. Bei der nächsten Aufgabe ist sie wieder zu.
func test_received_signs_are_played_again_with_the_card_once_solved() -> void:
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	panel._wants_card = true
	panel.show_sheet(false)
	panel.show()
	for lesson_id: String in ["ue_morsen_empfangen", "ue_morsen_zahlen"]:
		panel.start(GameData.get_lesson(lesson_id))
		panel._show_step()
		while panel.current_step() != null:
			var step: LessonStep = panel.current_step()
			var is_received: bool = not step.received.is_empty()
			if is_received:
				assert_false(panel._card.visible, "%s: zuerst nur hören" % lesson_id)
			panel.give_answer(step.right_answer())
			if is_received:
				assert_true(panel._card.visible, "mit der Lösung geht die Karte auf")
				assert_true(_playback(panel).is_playing(), "und es wird nochmals abgespielt")
				assert_eq(panel._morse_card.path, step.received.left(1), "der Weg leuchtet mit")
			if panel.current_step() != null:
				panel._show_step()
				panel.show_sheet(panel._card.visible and panel.current_step().received.is_empty())
	panel.start(GameData.get_lesson("ue_morsen_empfangen"), true)
	panel.give_answer(panel.current_step().right_answer())
	assert_false(panel._card.visible, "in der Prüfung nie")
	panel.hide()


# Die ICAO-Tabelle braucht Platz: Jedes Wort steht in seiner Spalte, auch im schmalen Pfadibüchlein.
func test_icao_table_never_overlaps() -> void:
	var picture := LessonPicture.new()
	picture.picture = "icao:"
	add_child_autofree(picture)
	var font: Font = picture.get_theme_default_font()
	for width: float in [0.0, 420.0, 640.0, 900.0]:
		picture.size = Vector2(width, 0)
		await wait_process_frames(2)
		var column: float = picture.size.x / picture.icao_columns()
		assert_gte(picture.icao_columns(), 3)
		assert_gte(picture.icao_columns() * picture.icao_rows(), LessonPicture.ICAO.size(), "alle 26 haben Platz")
		assert_gte(picture.size.y, picture.icao_rows() * LessonPicture.ICAO_CELL.y)
		for word: String in LessonPicture.ICAO:
			assert_lt(24.0 + font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, column, "%s bei Breite %.0f" % [word, width])
	var book: HandbookPanel = _main.get_node("HUD/Root/Menus/HandbookPanel")
	book.show()
	book._page = GameData.get_handbook_page("ue_icao")
	book.refresh()
	await wait_process_frames(3)
	var found: Array[Node] = book.find_children("*", "LessonPicture", true, false)
	assert_eq(found.size(), 1)
	assert_gt((found[0] as Control).size.x, 500.0, "im Pfadibüchlein hat sie die ganze Breite")
	book.hide()


func _playback(panel: LessonPanel) -> MorsePlayback:
	for child: Node in panel._task.get_children():
		if child is MorsePlayback:
			return child
	return null


# Jedes Zeichen der Kurse steht auf der Karte, und beim Morsen wächst der Weg mit.
func test_every_sent_sign_has_its_place_on_the_card() -> void:
	for lesson: LessonData in GameData.get_lessons("uebermitteln"):
		for step: LessonStep in lesson.steps:
			for letter: String in step.morse_code().split(" ", false):
				assert_true(MorseTree.PLACES.has(letter), "%s: %s" % [lesson.id, letter])
			assert_true(step.received.is_empty() or step.shown.is_empty(), "abspielen oder anklicken")
			if step.kind != LessonStep.Kind.MORSE and not step.morse_code().is_empty():
				var read: String = ""
				for letter: String in step.morse_code().split(" "):
					read += MorseTree.PLACES[letter][0]
				assert_eq(read, step.answer, "gespielt wird, was die Lösung ist")
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	var sos: LessonData = GameData.get_lesson("ue_morsen")
	panel.start(sos)
	panel.show_sheet(true)
	for expected: Array in [[2, "..", false], [3, "...", true], [4, "-", false], [9, "...", true]]:
		panel._show_key_path(sos.steps[5], expected[0])
		assert_eq([panel._morse_card.path, panel._morse_card.done], [expected[1], expected[2]])


# Selber morsen: Die Karte ist beim Üben offen und leuchtet schon beim Drücken. Übersetzen: Zeichen und Figuren anklicken.
func test_card_follows_the_key_and_the_clicked_signs() -> void:
	var panel: LessonPanel = _main.get_node("HUD/Root/Menus/LessonPanel")
	var morse: LessonData = GameData.get_lesson("ue_morsen")
	panel.start(morse)
	assert_false(panel._card.visible, "am Anfang sieht man die Kursliste")
	for index: int in 3:
		panel.give_answer(morse.steps[index].right_answer())
	panel._show_step()
	assert_true(panel._card.visible, "zum Morsen geht die Karte von allein auf")
	var key: MorseKey = _task_child(panel, func(child: Node) -> bool: return child is MorseKey)
	key.add_sign(".")
	assert_eq(panel._morse_card.path, ".")
	key.button_down.emit()
	assert_eq([panel._morse_card.path, panel._morse_card.lit], ["..", true], "kurz gedrückt: Punkt")
	key._process(MorseKey.DASH_SECONDS + 0.01)
	assert_eq([panel._morse_card.path, panel._morse_card.lit], [".-", true], "lang gedrückt: Strich")
	panel._toggle.pressed.emit()
	panel._show_step()
	assert_false(panel._card.visible, "selbst ausgeblendet bleibt ausgeblendet")
	panel._toggle.pressed.emit()
	panel.start(GameData.get_lesson("ue_morsen_2"))
	panel._show_step()
	assert_null(_playback(panel), "beim Übersetzen wird nicht abgespielt")
	var signs: MorseSigns = _task_child(panel, func(child: Node) -> bool: return child is MorseSigns)
	signs.pick(4)  # «-- --- -- ---»: zweiter Strich des O
	assert_eq([panel._morse_card.path, panel._morse_card.done], ["--", false])
	signs.pick(5)
	assert_eq([panel._morse_card.path, panel._morse_card.done], ["---", true])
	var flags: LessonData = GameData.get_lesson("ue_flaggen")
	panel.start(flags)
	for index: int in 4:
		panel.give_answer(flags.steps[index].right_answer())
	panel._show_step()
	var picture: LessonPicture = _task_child(panel, func(child: Node) -> bool: return child is LessonPicture)
	picture.pick(5)  # «- . .- --»: Strich des A
	assert_eq([panel._morse_card.path, panel._morse_card.done], [".-", true])


func _task_child(panel: LessonPanel, matches: Callable) -> Node:
	return panel._task.get_children().filter(matches).front()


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
