# Regeln des Fangtests ohne Welt: Puste, Wahl der Richtung und ob die Werte in data/balancing/chase.tres zusammenpassen.
extends GutTest

const CONFIG: ChaseConfig = preload("res://data/balancing/chase.tres")
const PLAYER: PlayerConfig = preload("res://data/balancing/player.tres")
const DT: float = 0.05


func _run(stamina: Stamina, wants: bool, seconds: float) -> float:
	var ran: float = 0.0
	for step: int in roundi(seconds / DT):
		if stamina.sprint(wants, DT):
			ran += DT
	return ran


func test_breath_lasts_as_long_as_configured() -> void:
	var stamina := Stamina.new(CONFIG)
	watch_signals(stamina)
	assert_almost_eq(_run(stamina, true, CONFIG.sprint_seconds + 0.5), CONFIG.sprint_seconds, DT * 2.0)
	assert_true(stamina.is_out)
	assert_signal_emit_count(stamina, "ran_out", 1)


func test_out_of_breath_needs_a_pause() -> void:
	var stamina := Stamina.new(CONFIG)
	_run(stamina, true, CONFIG.sprint_seconds + DT)
	assert_eq(_run(stamina, true, CONFIG.recover_seconds * CONFIG.needed_share * 0.8), 0.0, "Taste gedrückt halten hilft nicht")
	assert_gt(_run(stamina, true, CONFIG.recover_seconds * 0.5), 0.0, "danach geht es wieder")


func test_breath_comes_back_and_never_overflows() -> void:
	var stamina := Stamina.new(CONFIG)
	_run(stamina, true, 3.0)
	assert_lt(stamina.share, 1.0)
	_run(stamina, false, CONFIG.recover_seconds * 2.0)
	assert_eq(stamina.share, 1.0)
	_run(stamina, true, CONFIG.sprint_seconds + DT)
	stamina.refill()
	assert_eq(stamina.share, 1.0)
	assert_false(stamina.is_out)


func _choose(wanted: Vector3, is_free: Callable) -> Vector3:
	return ChaseSteering.choose(wanted, Vector3.ZERO, func(direction: Vector3) -> float: return wanted.dot(direction), is_free)


func test_free_field_goes_straight() -> void:
	var wanted: Vector3 = Vector3(1.0, 0.0, 0.3).normalized()
	assert_almost_eq(_choose(wanted, func(_direction: Vector3) -> float: return 1.0), wanted, Vector3.ONE * 0.001)


func test_wall_ahead_goes_around() -> void:
	var wall := func(direction: Vector3) -> float: return 0.1 if direction.dot(Vector3.FORWARD) > 0.85 else 1.0
	var chosen: Vector3 = _choose(Vector3.FORWARD, wall)
	assert_lt(chosen.dot(Vector3.FORWARD), 0.85, "nicht in die Wand")
	assert_gt(chosen.dot(Vector3.FORWARD), 0.3, "aber weiterhin vorwärts")


func test_closed_in_stands_still() -> void:
	assert_eq(_choose(Vector3.FORWARD, func(_direction: Vector3) -> float: return 0.0), Vector3.ZERO)


# Das ganze Spiel lebt von diesen Abständen: Werte, die das umkehren, machen eine Runde langweilig oder unmöglich.
func test_speeds_fit_together() -> void:
	assert_gt(CONFIG.hare_speed, PLAYER.sprint_speed, "frisch ist Kiwi schneller")
	assert_lt(CONFIG.hare_tired_speed + CONFIG.hare_faster_per_catch * (CONFIG.hare_catches - 1), PLAYER.sprint_speed, "müde holt man Kiwi auch am Schluss ein")
	assert_gt(CONFIG.officer_chase_speed, PLAYER.walk_speed, "Traben reicht nicht")
	assert_lt(CONFIG.officer_chase_speed, PLAYER.sprint_speed, "Sprinten schon")
	assert_lt(CONFIG.hare_hears_walking, CONFIG.hare_hears_running, "Anschleichen lohnt sich")
	assert_lt(CONFIG.relaxed_speed, 1.0)


func test_drums_get_faster() -> void:
	assert_eq(ChaseFeel.drum_tempo(CONFIG, 0), 0.0, "ohne Gefahr still")
	assert_gt(ChaseFeel.drum_tempo(CONFIG, 1), 0.0)
	assert_gt(ChaseFeel.drum_tempo(CONFIG, 2), ChaseFeel.drum_tempo(CONFIG, 1))
	assert_eq(ChaseFeel.drum_tempo(CONFIG, 9), ChaseFeel.drum_tempo(CONFIG, 2), "mehr Gefahr als Stufen")


func test_time_text() -> void:
	assert_eq(RoundDisplay.time_text(0.0), "0:00")
	assert_eq(RoundDisplay.time_text(59.2), "1:00")
	assert_eq(RoundDisplay.time_text(125.0), "2:05")
