# Schwimmen und Tauchen: Auftrieb, Atemvorrat und was passiert, wenn die Luft ausgeht (scripts/player/swimmer.gd).
extends GutTest

var _config: PlayerConfig = load("res://data/balancing/player.tres") as PlayerConfig
var _swimmer: Swimmer


func before_each() -> void:
	_swimmer = Swimmer.new(_config)


func test_values_make_sense() -> void:
	assert_gt(_config.breath_seconds, 10.0, "genug Atem, um den Grund des Birkensees zu erreichen")
	assert_lt(_config.breath_recovery_seconds, _config.breath_seconds, "Luft holen geht schneller als sie verbrauchen")
	assert_lt(_config.swim_speed, _config.walk_speed, "schwimmen ist langsamer als gehen")
	assert_lt(_config.dive_vertical_speed, 3.0, "sonst sieht Auftauchen wie ein Sprung aus")


func test_floats_only_where_it_is_deep() -> void:
	assert_false(_swimmer.can_float(0.5), "im Seichten geht die Figur")
	assert_true(_swimmer.can_float(_config.float_depth))
	assert_eq(_swimmer.vertical_speed(_config.float_depth, false, false), 0.0, "liegt ruhig an der Oberfläche")
	assert_gt(_swimmer.vertical_speed(_config.float_depth + 1.0, false, false), 0.0, "nach einem Sprung ins Wasser: wieder hoch")


func test_dives_and_surfaces() -> void:
	assert_lt(_swimmer.vertical_speed(_config.float_depth, true, false), 0.0)
	assert_true(_swimmer.is_diving)
	assert_almost_eq(_swimmer.vertical_speed(5.0, false, false), _config.buoyancy, 0.001, "ohne Taste steigt sie langsam")
	assert_gt(_swimmer.vertical_speed(5.0, false, true), _config.buoyancy, "mit Taste schneller")
	_swimmer.vertical_speed(_config.float_depth, false, true)
	assert_false(_swimmer.is_diving, "oben angekommen")


func test_breath_runs_out_and_comes_back() -> void:
	watch_signals(_swimmer)
	_swimmer.breathe(_config.float_depth, 5.0)
	assert_eq(_swimmer.breath_share(), 1.0, "an der Oberfläche kostet es nichts")
	_swimmer.vertical_speed(_config.float_depth, true, false)
	_swimmer.breathe(5.0, _config.breath_seconds * 0.5)
	assert_almost_eq(_swimmer.breath_share(), 0.5, 0.01)
	_swimmer.breathe(5.0, _config.breath_seconds)
	assert_eq(_swimmer.breath_share(), 0.0)
	assert_signal_emit_count(_swimmer, "breath_ran_out", 1)
	assert_gt(_swimmer.vertical_speed(5.0, true, false), 0.0, "ohne Luft geht es nur noch nach oben")
	_swimmer.vertical_speed(_config.float_depth, false, false)
	_swimmer.breathe(_config.float_depth, 0.1)
	_swimmer.vertical_speed(_config.float_depth, true, false)
	assert_false(_swimmer.is_diving, "erst Luft holen")
	_swimmer.breathe(_config.float_depth, _config.breath_recovery_seconds)
	_swimmer.vertical_speed(_config.float_depth, true, false)
	assert_true(_swimmer.is_diving, "dann geht es wieder hinunter")
