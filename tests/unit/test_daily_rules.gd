# Regeln der Alltagssysteme ohne Spielwelt: Gute-Tat-Brett, Job-Stufen, Wiederholungs-Abschwächung.
extends GutTest


func _pool(count: int) -> Array[QuestData]:
	var pool: Array[QuestData] = []
	for index: int in count:
		var quest := QuestData.new()
		quest.id = "deed_%d" % index
		pool.append(quest)
	return pool


func _config() -> GoodDeedConfig:
	var config := GoodDeedConfig.new()
	config.start_count = 3
	config.per_day = 3
	config.max_count = 6
	return config


func test_board_fills_without_streaks() -> void:
	var board := GoodDeedBoard.new()
	board.refill(100, _pool(10), [], _config(), 1)
	assert_eq(board.offered.size(), 3, "erster Besuch")
	board.refill(100, _pool(10), [], _config(), 1)
	assert_eq(board.offered.size(), 3, "gleicher Tag: nichts Neues")
	board.refill(101, _pool(10), [], _config(), 1)
	assert_eq(board.offered.size(), 6, "neuer Tag: drei dazu")
	board.take(board.offered[0])
	board.refill(130, _pool(10), [], _config(), 1)
	assert_eq(board.offered.size(), 6, "lange weg: voll, nie mehr als 6 – nichts verfällt")


func test_board_skips_active_and_offered() -> void:
	var board := GoodDeedBoard.new()
	board.refill(1, _pool(4), ["deed_0", "deed_1"], _config(), 7)
	assert_eq(board.offered.size(), 2, "nur die zwei freien Aufgaben")
	assert_false("deed_0" in board.offered)


func test_job_levels_and_hours() -> void:
	var job := JobData.new()
	job.level_thresholds = [0, 3, 8]
	job.wages = [40, 50, 60]
	job.open_from_hour = 5
	job.open_to_hour = 14
	assert_eq(job.wage_for(0), 40)
	assert_eq(job.wage_for(3), 50)
	assert_eq(job.wage_for(20), 60)
	assert_true(job.is_open_at(5.0))
	assert_false(job.is_open_at(14.0))
	job.open_from_hour = 22
	job.open_to_hour = 2
	assert_true(job.is_open_at(23.5), "über Mitternacht")
	assert_true(job.is_open_at(1.0))
	assert_false(job.is_open_at(12.0))


func test_repeat_xp_follows_concept_7_2() -> void:
	var config := ProgressionConfig.new()
	config.repeat_xp_factors = [1.0, 1.0, 0.75, 0.5]
	config.discovery_bonus = 0.5
	var progression := Progression.new(config)
	assert_eq(progression.repeat_xp("job", 40, 10, true), 60, "Entdeckerbonus +50 %")
	assert_eq(progression.repeat_xp("job", 40, 10, false), 40)
	assert_eq(progression.repeat_xp("job", 40, 10, false), 30, "3. Mal: 75 %")
	assert_eq(progression.repeat_xp("job", 40, 10, false), 20, "ab 4. Mal: 50 %")
	assert_eq(progression.repeat_xp("job", 40, 10, false), 20)
	assert_eq(progression.repeat_xp("job", 40, 11, false), 40, "neue Woche: wieder voll")
