# Abzeichen der vier Stufen: Aufgabenlisten, Wissensfragen und die Zähler dahinter.
extends GutTest

const PLAYER: int = 1

# Zähler ohne Zusatz, die irgendwo im Spiel erhöht werden.
const PLAIN_STATS: Array[String] = ["gathered", "recipes_made", "built", "projects_built", "community_contributions",
	"knots_learned", "knots_tied", "songs_learned", "songs_played", "archery_rounds", "archery_best", "fish_caught",
	"fish_species", "discoveries", "villages", "people_met", "stories_completed", "story_chapter", "good_deeds", "jobs_done",
	"quests_completed", "camps_done", "camps_planned", "coop_missions", "emotes_sent", "emotes_used", "walked_m", "swum_m",
	"dived_s", "snow_m", "stars_min", "rain_min", "fire_night_min", "weathers_seen", "animals_seen", "rests", "meals", "sold",
	"pfadiname", "location:aussichtspunkt"]


func before_each() -> void:
	Server.reset()
	Server.register_player(PLAYER, null)


func after_each() -> void:
	Server.reset()


func _stage_badges() -> Array[BadgeData]:
	return GameData.get_all_badges().filter(func(badge: BadgeData) -> bool: return badge.stage != "")


func _of(stage: String, path: String) -> int:
	return _stage_badges().filter(func(badge: BadgeData) -> bool: return badge.stage == stage and badge.path == path).size()


func test_every_stage_has_both_paths() -> void:
	for stage: String in BadgeData.STAGES:
		assert_eq(_of(stage, "etappe"), 3, stage)
	assert_eq(_of("wolf", "spez"), 24)
	for stage: String in ["pfadi", "pio", "rover"]:
		assert_eq(_of(stage, "spez"), 25, stage)


func test_every_task_can_be_fulfilled() -> void:
	for badge: BadgeData in _stage_badges():
		assert_gt(badge.tasks.size(), 1, badge.id)
		for task: BadgeTask in badge.tasks:
			assert_ne(task.text, "", badge.id)
			assert_gt(task.amount, 0, badge.id)
			assert_true(_is_possible(task), "%s: %s × %d" % [badge.id, task.stat, task.amount])


# Gibt es im Spiel, was der Zähler zählt – und oft genug?
func _is_possible(task: BadgeTask) -> bool:
	var limits: Dictionary[String, int] = {"recipes_made": GameData.get_all_recipes().size(), "knots_learned": GameData.get_all_knots().size(),
		"fish_species": GameData.get_all_fish().size(), "emotes_used": GameData.chat.emotes.size(),
		"archery_best": GameData.leisure.arrows * GameData.leisure.ring_points[0],
		"songs_learned": GameData.get_all_songs().size(), "story_chapter": 7,
		"discoveries": GameData.list_resource_files("res://data/discoveries/").size(),
		"weathers_seen": GameData.list_resource_files("res://data/weather/").size(),
		"animals_photographed": GameData.list_resource_files("res://data/animals/").size(),
		"animals_seen": GameData.list_resource_files("res://data/animals/").size(),
		"people_met": GameData.get_all_npcs().size()}
	for topic: String in LessonData.TOPICS:
		limits[LessonData.TOPIC_COUNTER + topic] = GameData.get_lessons(topic).size()
	if limits.has(task.stat):
		return task.amount <= limits[task.stat]
	if task.stat in PLAIN_STATS:
		return true
	var parts: PackedStringArray = task.stat.split(":")
	var id: String = parts[1]
	match parts[0]:
		"wissen": return GameData.get_knowledge(id) != null and task.amount == 1
		"gathered": return GameData.get_item(id) != null
		"crafted": return GameData.get_all_recipes().any(func(recipe: RecipeData) -> bool: return recipe.result.item.id == id)
		"crafted_at": return not GameData.get_recipes_for_station(id).is_empty()
		"built": return GameData.get_building(id) != null
		"knot": return GameData.get_knot(id) != null
		"job": return GameData.get_all_jobs().any(func(job: JobData) -> bool: return job.id == id)
		"emote": return GameData.chat.emotes.has(id)
		"quest": return GameData.get_quest(id) != null and (task.amount == 1 or GameData.get_quest(id).repeatable)
		"discovery": return ResourceLoader.exists("res://data/discoveries/%s.tres" % id)
		"badge": return GameData.get_badge(id) != null
		"spez": return task.amount <= _of(id, "spez")
	return false


func test_questions_are_complete() -> void:
	var files: PackedStringArray = GameData.list_resource_files("res://data/knowledge/")
	assert_gt(files.size(), 100)
	for file: String in files:
		var knowledge := load(file) as KnowledgeData
		assert_eq(knowledge.id, file.get_file().get_basename())
		assert_eq(knowledge.answers.size(), 3, file)
		assert_between(knowledge.correct, 0, 2, file)
		assert_ne(knowledge.explanation, "", file)
		var examiner: NpcData = GameData.get_npc(knowledge.examiner)
		assert_not_null(examiner, "%s: Wer unterschreibt?" % file)
		assert_ne(examiner.place_text, "", "%s: Wo findet man %s?" % [file, knowledge.examiner])


func test_badge_needs_all_tasks() -> void:
	var badge: BadgeData = GameData.get_badge("wolf_umweltschutz")
	var progression: Progression = Server.get_state(PLAYER).progression
	for index: int in badge.tasks.size():
		assert_false(progression.has_badge(badge.id), "nach %d Aufgaben" % index)
		Server.raise_stat(PLAYER, badge.tasks[index].stat, badge.tasks[index].amount)
	assert_true(progression.has_badge(badge.id))
	assert_eq(progression.get_stat("spez:wolf"), 1, "zählt für die Etappe")


func test_spez_badges_lead_to_the_step() -> void:
	var progression := Progression.new(GameData.progression)
	for badge: BadgeData in _stage_badges():
		for task: BadgeTask in badge.tasks:
			if not task.stat.begins_with("spez:") and not task.stat.begins_with("badge:"):
				progression.raise_stat(task.stat, task.amount)
	var earned: Array[BadgeData] = progression.award_badges(GameData.get_all_badges())
	for stage: String in BadgeData.STAGES.slice(1):
		assert_true(progression.can_rise(GameData.get_all_badges()), "bereit für %s" % stage)
		progression.rise()
		assert_eq(progression.stage, stage)
		earned.append_array(progression.award_badges(GameData.get_all_badges()))
	for badge: BadgeData in _stage_badges():
		assert_has(earned, badge, "%s in einem Durchgang verdient" % badge.id)
	assert_eq(progression.get_stat("spez:rover"), 25)
	assert_true(progression.award_badges(GameData.get_all_badges()).is_empty(), "nichts doppelt")


# E-157: Man beginnt als Wölfli und verdient nur Abzeichen der eigenen Stufe.
func test_badges_only_in_the_own_stage() -> void:
	var progression: Progression = Server.get_state(PLAYER).progression
	assert_eq(progression.stage, "wolf", "alle beginnen in der Wolfstufe")
	for task: BadgeTask in GameData.get_badge("pfadi_umwelt").tasks:
		Server.raise_stat(PLAYER, task.stat, task.amount)
	assert_false(progression.has_badge("pfadi_umwelt"), "als Wölfli noch nicht")
	assert_false(Server.request_rise_stage(PLAYER).ok, "zu früh")
	assert_eq(progression.stage, "wolf")
	for badge: BadgeData in _stage_badges():
		if badge.stage == "wolf" and badge.id != "wolf_feuer":
			progression.badges.append(badge.id)
	assert_false(Server.request_rise_stage(PLAYER).ok, "eines fehlt noch")
	progression.badges.append("wolf_feuer")
	assert_true(Server.request_rise_stage(PLAYER).ok)
	assert_eq(progression.stage, "pfadi")
	assert_true(progression.has_badge("pfadi_umwelt"), "was schon getan ist, zählt nach dem Aufstieg sofort")
	var copy := Progression.new(GameData.progression)
	copy.load_from_dict(JSON.parse_string(JSON.stringify(progression.to_dict())))
	assert_eq(copy.stage, "pfadi", "übersteht das Speichern")
	copy.load_from_dict({"badges": ["pio_kueche"]})
	assert_eq(copy.stage, "wolf", "alter Spielstand")
	assert_true(copy.has_badge("pio_kueche"), "Verdientes bleibt")
	progression.stage = "rover"
	assert_false(Server.request_rise_stage(PLAYER).ok, "höher geht es nicht")


func test_open_questions_follow_the_stage() -> void:
	var progression := Progression.new(GameData.progression)
	var all: Array[KnowledgeData] = PassExam.open_questions(progression)
	assert_gt(all.size(), 40)
	assert_does_not_have(all, GameData.get_knowledge("azimut"), "kommt erst später dran")
	var of_eule: Array[KnowledgeData] = PassExam.open_questions(progression, "npc_eule")
	assert_has(of_eule, GameData.get_knowledge("wolfsgesetz"))
	progression.raise_stat("wissen:wolfsgesetz", 1)
	assert_eq(PassExam.open_questions(progression, "npc_eule").size(), of_eule.size() - 1)


func test_first_time_counts_once() -> void:
	Server.count_first(PLAYER, "talked:npc_a", "people_met")
	Server.count_first(PLAYER, "talked:npc_a", "people_met")
	Server.count_first(PLAYER, "talked:npc_b", "people_met")
	assert_eq(Server.get_state(PLAYER).progression.get_stat("people_met"), 2)


func test_tracker_keeps_fractions_and_flushes_whole_numbers() -> void:
	var progression: Progression = Server.get_state(PLAYER).progression
	Server.activity._add(PLAYER, "walked_m", 2.75)
	Server.activity.flush(PLAYER)
	assert_eq(progression.get_stat("walked_m"), 2)
	Server.activity._add(PLAYER, "walked_m", 0.5)
	Server.activity.flush(PLAYER)
	assert_eq(progression.get_stat("walked_m"), 3, "der angefangene Meter ging nicht verloren")


func test_progress_survives_saving() -> void:
	Server.raise_stat(PLAYER, "wissen:sos", 1)
	var copy := Progression.new(GameData.progression)
	copy.load_from_dict(Server.get_state(PLAYER).progression.to_dict())
	assert_eq(copy.get_stat("wissen:sos"), 1)


func test_pass_shows_tasks_and_questions() -> void:
	var panel := ProfilePanel.new()
	add_child_autofree(panel)
	panel.show()
	for stage: String in BadgeData.STAGES:
		panel.show_stage(stage)
		assert_eq(panel.find_children("Open", "Button", true, false).size(), _of(stage, "etappe") + _of(stage, "spez"), stage)
	panel.show_badge("pfadi_samariterei")
	assert_eq(panel.find_children("Task_*", "", true, false).size(), GameData.get_badge("pfadi_samariterei").tasks.size())
	assert_true(panel.find_children("Ask", "Button", true, false).is_empty(), "spätere Stufe: noch nichts zu holen")
	panel.show_badge("wolf_samariter")
	(panel.find_children("Ask", "Button", true, false).front() as Button).pressed.emit()
	assert_eq(panel.find_children("Question", "", true, false).size(), 1)
