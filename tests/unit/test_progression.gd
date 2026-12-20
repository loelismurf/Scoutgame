# Pfadi-Rang, Fähigkeiten, Batzen und Abzeichen (scripts/progression/progression.gd, Konzept 8.2–8.3).
extends GutTest

var _config: ProgressionConfig


func before_each() -> void:
	_config = ProgressionConfig.new()
	_config.rank_xp_base = 100
	_config.rank_xp_step = 75
	_config.rank_xp_max = 2000
	_config.rank_title_every = 5
	_config.rank_titles = ["Wegfinder/in", "Hüttenwart/in"]
	_config.skill_xp_base = 60
	_config.skill_xp_step = 40
	_config.skill_max_level = 10
	_config.start_batzen = 20


func test_rank_formula_matches_concept() -> void:
	var progression := Progression.new(_config)
	assert_eq(progression.rank(), 1)
	assert_eq(progression.xp_for_rank(1), 100)
	assert_eq(progression.xp_for_rank(2), 175)
	assert_eq(progression.xp_for_rank(100), 2000, "höchstens 2000 XP pro Rang")
	progression.add_xp(99, [])
	assert_eq(progression.rank(), 1)
	var result: Dictionary = progression.add_xp(1 + 175, [])
	assert_eq(progression.rank(), 3)
	assert_eq(result.ranks, [2, 3], "beide Aufstiege werden gemeldet")
	assert_eq(progression.rank_progress(), Vector2i(0, 250))


func test_titles_every_five_ranks() -> void:
	var progression := Progression.new(_config)
	assert_eq(progression.title(), "")
	progression.xp_total = 100 + 175 + 250 + 325  # Rang 5
	assert_eq(progression.rank(), 5)
	assert_eq(progression.title(), "Wegfinder/in")
	progression.xp_total = 1_000_000
	assert_eq(progression.title(), "Hüttenwart/in", "danach bleibt der letzte Titel")


func test_skill_levels_and_cap() -> void:
	var progression := Progression.new(_config)
	assert_eq(progression.skill_level("natur"), 1, "jede Fähigkeit beginnt auf Stufe 1")
	assert_eq(progression.xp_for_skill_level(1), 100)
	var result: Dictionary = progression.add_xp(100, ["natur"])
	assert_eq(progression.skill_level("natur"), 2)
	assert_eq(result.skills, [["natur", 2]])
	progression.add_xp(100_000, ["natur"])
	assert_eq(progression.skill_level("natur"), 10, "höchstens Stufe 10")
	assert_eq(progression.skill_progress("natur"), Vector2i.ZERO)


func test_xp_is_split_between_skills_without_loss() -> void:
	var progression := Progression.new(_config)
	progression.add_xp(51, ["natur", "team"])
	assert_eq(progression.skill_xp["natur"], 26, "Rest geht an die erste Fähigkeit")
	assert_eq(progression.skill_xp["team"], 25)
	assert_eq(progression.xp_total, 51, "dieselbe XP zählt auch zum Rang")


func test_batzen_never_go_negative() -> void:
	var progression := Progression.new(_config)
	assert_eq(progression.batzen, 20, "Startgeld")
	assert_false(progression.spend_batzen(21))
	assert_eq(progression.batzen, 20)
	assert_true(progression.spend_batzen(20))
	assert_eq(progression.batzen, 0)
	progression.add_batzen(15)
	assert_eq(progression.get_stat("batzen_earned"), 15)


func test_badges_follow_stats() -> void:
	var progression := Progression.new(_config)
	var badge := BadgeData.new()
	badge.id = "test_badge"
	badge.stat = "good_deeds"
	badge.amount = 2
	progression.add_stat("good_deeds")
	assert_eq(progression.award_badges([badge]).size(), 0)
	progression.add_stat("good_deeds")
	assert_eq(progression.award_badges([badge]).size(), 1)
	assert_eq(progression.award_badges([badge]).size(), 0, "nur einmal")
	assert_true(progression.has_badge("test_badge"))


func test_save_round_trip() -> void:
	var progression := Progression.new(_config)
	progression.add_xp(300, ["natur", "baukunst"])
	progression.add_batzen(40)
	progression.add_stat("good_deeds", 3)
	progression.badges.append("ankunft")
	var copy := Progression.new(_config)
	copy.load_from_dict(JSON.parse_string(JSON.stringify(progression.to_dict())))
	assert_eq(copy.xp_total, 300)
	assert_eq(copy.batzen, 60)
	assert_eq(copy.skill_xp["baukunst"], 150)
	assert_eq(copy.get_stat("good_deeds"), 3)
	assert_eq(copy.badges, ["ankunft"] as Array[String])
