# Leistungstest beim ersten Programmstart: Passen die Grenzen zu den Profilen, und wählt er vernünftig?
extends GutTest

const CONFIG: PerformanceConfig = preload("res://data/balancing/performance_test.tres")
const RENDERERS: Array[String] = [GraphicsProfile.FORWARD_PLUS, GraphicsProfile.COMPATIBILITY, GraphicsProfile.MOBILE]


func _profiles(ids: Array[String]) -> Array[GraphicsProfile]:
	var result: Array[GraphicsProfile] = []
	for id: String in ids:
		result.append(load("res://data/graphics/%s.tres" % id) as GraphicsProfile)
	return result


func _all() -> Array[GraphicsProfile]:
	return _profiles(["sehr_niedrig", "niedrig", "mittel", "hoch", "ultra", "max"])


func test_limits_name_real_profiles_from_plain_to_beautiful() -> void:
	for renderer: String in RENDERERS:
		var last: float = INF
		for id: String in CONFIG.limits_for(renderer):
			assert_true(ResourceLoader.exists("res://data/graphics/%s.tres" % id), "%s gibt es" % id)
			assert_lt(CONFIG.limits_for(renderer)[id].x, last, "%s, %s: Schöneres braucht eine schnellere Grafikkarte" % [renderer, id])
			last = CONFIG.limits_for(renderer)[id].x


func test_fast_computer_gets_the_most_beautiful_profile() -> void:
	assert_eq(CONFIG.choose(GraphicsProfile.FORWARD_PLUS, 0.5, 1.0, _all()), "max")


func test_reference_computer_gets_ultra() -> void:
	# So viel misst der Test auf der RTX 3060, für die «Ultra» gedacht ist.
	assert_eq(CONFIG.choose(GraphicsProfile.FORWARD_PLUS, 3.7, 2.7, _all()), "ultra")


func test_slow_computer_gets_the_plainest_profile() -> void:
	assert_eq(CONFIG.choose(GraphicsProfile.FORWARD_PLUS, 500.0, 500.0, _all()), "sehr_niedrig", "auch wenn keine Grenze eingehalten ist")


func test_slow_processor_counts_as_much_as_a_slow_graphics_card() -> void:
	assert_ne(CONFIG.choose(GraphicsProfile.FORWARD_PLUS, 0.5, 8.0, _all()), "max")
	assert_eq(CONFIG.choose(GraphicsProfile.FORWARD_PLUS, 0.5, 8.0, _all()), "mittel")


func test_only_offered_profiles_are_chosen() -> void:
	assert_eq(CONFIG.choose(GraphicsProfile.COMPATIBILITY, 0.1, 0.1, _profiles(["sehr_niedrig", "niedrig"])), "niedrig", "ohne Vulkan")
	assert_eq(CONFIG.choose(GraphicsProfile.MOBILE, 4.0, 4.0, _profiles(["handy", "sehr_niedrig", "niedrig", "mittel"])), "handy", "gutes Handy")
	assert_eq(CONFIG.choose(GraphicsProfile.MOBILE, 40.0, 4.0, _profiles(["handy", "sehr_niedrig", "niedrig", "mittel"])), "sehr_niedrig", "langsames Handy")


func test_first_start_is_remembered_in_the_settings_of_this_device() -> void:
	var before: String = Graphics.settings_path
	Graphics.settings_path = "user://test_leistung_%d.cfg" % Time.get_ticks_usec()
	assert_false(Graphics.has_chosen_profile(), "erster Start")
	var file := ConfigFile.new()
	file.set_value("sound", "music", 0.5)
	file.save(Graphics.settings_path)
	assert_false(Graphics.has_chosen_profile(), "nur die Lautstärke ist eingestellt")
	file.set_value(Graphics.SECTION, "profile", "hoch")
	file.save(Graphics.settings_path)
	assert_true(Graphics.has_chosen_profile(), "ein Profil ist gewählt")
	DirAccess.remove_absolute(Graphics.settings_path)
	Graphics.settings_path = before


func test_never_without_a_window() -> void:
	assert_false(PerformanceTest.is_needed(), "Server und Tests messen nichts")
