# Regeln, die der Server bei Mitspielern anwendet: Namensfilter und Bewegungsprüfung.
extends GutTest

var _config: NetworkConfig


func before_each() -> void:
	_config = NetworkConfig.new()
	_config.speed_tolerance_factor = 1.5
	_config.distance_tolerance = 2.0


func test_name_filter_keeps_normal_names() -> void:
	assert_eq(NameFilter.clean("Fuchs", 1), "Fuchs")
	assert_eq(NameFilter.clean("  Grüne  Eule ", 1), "Grüne Eule")
	assert_eq(NameFilter.clean("Bär_2", 1), "Bär_2")


func test_name_filter_removes_contact_data() -> void:
	assert_eq(NameFilter.clean("anna@mail.ch", 7), "annamailch", "@ und Punkt fliegen raus")
	assert_eq(NameFilter.clean("0791234567", 7), "Pfadi 7", "Telefonnummern sind keine Namen")
	assert_eq(NameFilter.clean("Tom 1234", 7), "Pfadi 7")


func test_name_filter_replaces_too_short_or_empty() -> void:
	assert_eq(NameFilter.clean("", 3), "Pfadi 3")
	assert_eq(NameFilter.clean("!!", 3), "Pfadi 3")


func test_name_filter_shortens_long_names() -> void:
	var cleaned: String = NameFilter.clean("Ein sehr sehr langer Name", 1)
	assert_true(cleaned.length() <= NameFilter.MAX_LENGTH)


func test_movement_within_speed_is_plausible() -> void:
	# 6 m/s Renn-Tempo, 1 s vergangen: erlaubt sind 6 × 1.5 + 2 = 11 m.
	assert_true(MovementCheck.is_plausible(Vector3.ZERO, Vector3(10, 0, 0), 1.0, 6.0, _config))


func test_teleport_is_not_plausible() -> void:
	assert_false(MovementCheck.is_plausible(Vector3.ZERO, Vector3(40, 0, 0), 1.0, 6.0, _config))
	assert_false(MovementCheck.is_plausible(Vector3.ZERO, Vector3(0, 30, 0), 1.0, 6.0, _config),
		"nach oben schweben geht nicht")


func test_falling_is_always_plausible() -> void:
	assert_true(MovementCheck.is_plausible(Vector3(0, 50, 0), Vector3(0, 0, 0), 0.1, 6.0, _config))
