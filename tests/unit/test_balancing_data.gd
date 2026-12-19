# Datenprüfung: Sind die Werte in data/balancing/ vollständig und in sich stimmig?
#
# Fängt Tippfehler beim Bearbeiten der .tres-Dateien ab (z. B. Rennen langsamer als Gehen,
# vergessener Wert = 0, kleinster Zoom grösser als grösster).
extends GutTest

const PLAYER_CONFIG_PATH: String = "res://data/balancing/player.tres"
const CAMERA_CONFIG_PATH: String = "res://data/balancing/camera.tres"


func test_player_config_loads() -> void:
	assert_not_null(load(PLAYER_CONFIG_PATH) as PlayerConfig, "player.tres ist eine PlayerConfig")


func test_player_values_are_set() -> void:
	var config := load(PLAYER_CONFIG_PATH) as PlayerConfig
	# Alle diese Werte müssen grösser als 0 sein, sonst bewegt sich die Figur nicht richtig.
	for value_name: String in ["walk_speed", "sprint_speed", "ground_acceleration",
			"ground_deceleration", "air_acceleration", "turn_speed", "jump_velocity",
			"interaction_radius"]:
		assert_gt(config.get(value_name) as float, 0.0, "%s ist gesetzt" % value_name)


func test_player_values_are_consistent() -> void:
	var config := load(PLAYER_CONFIG_PATH) as PlayerConfig
	assert_gt(config.sprint_speed, config.walk_speed, "Rennen ist schneller als Gehen")
	assert_lt(config.fall_reset_height, -1.0, "Rücksetzhöhe liegt unter dem Boden")


func test_camera_config_loads() -> void:
	assert_not_null(load(CAMERA_CONFIG_PATH) as CameraConfig, "camera.tres ist eine CameraConfig")


func test_camera_values_are_consistent() -> void:
	var config := load(CAMERA_CONFIG_PATH) as CameraConfig
	assert_gt(config.min_distance, 0.0, "kleinster Abstand > 0")
	assert_lt(config.min_distance, config.max_distance, "kleinster Abstand < grösster Abstand")
	assert_between(config.distance, config.min_distance, config.max_distance,
		"Startabstand liegt zwischen den Zoom-Grenzen")
	assert_lt(config.min_pitch_deg, config.max_pitch_deg, "Neigungsgrenzen in richtiger Reihenfolge")
	assert_between(config.start_pitch_deg, config.min_pitch_deg, config.max_pitch_deg,
		"Startneigung liegt zwischen den Grenzen")
	assert_gt(config.mouse_sensitivity, 0.0, "Mausempfindlichkeit gesetzt")
	assert_gt(config.gamepad_sensitivity, 0.0, "Gamepad-Empfindlichkeit gesetzt")
	assert_gt(config.follow_smoothing, 0.0, "Nachführen gesetzt")
