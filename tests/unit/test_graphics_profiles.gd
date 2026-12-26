# Grafikprofile in data/graphics/: vollständig, sinnvoll gestuft, Renderer passend (E-021).
extends GutTest


func test_five_profiles_in_order() -> void:
	var ids: Array[String] = []
	for profile: GraphicsProfile in Graphics.profiles():
		ids.append(profile.id)
	assert_eq(ids, ["sehr_niedrig", "niedrig", "mittel", "hoch", "ultra"] as Array[String])


func test_higher_profiles_never_show_less() -> void:
	var previous: GraphicsProfile = null
	for profile: GraphicsProfile in Graphics.profiles():
		assert_false(profile.display_name.is_empty(), profile.id)
		assert_false(profile.description.is_empty(), profile.id)
		assert_gt(profile.view_distance, 0.0, profile.id)
		assert_between(profile.vegetation_density, 0.05, 1.0, profile.id)
		assert_gt(profile.fog_density, 0.0, profile.id)
		assert_between(profile.resolution_scale, 0.5, 1.0, profile.id)
		if previous != null:
			assert_gte(profile.view_distance, previous.view_distance, "%s: Sichtweite" % profile.id)
			assert_gte(profile.vegetation_density, previous.vegetation_density, "%s: Bewuchs" % profile.id)
			assert_gte(profile.shadow_distance, previous.shadow_distance, "%s: Schatten" % profile.id)
			assert_gte(profile.near_detail_reach, previous.near_detail_reach, "%s: Feinstruktur" % profile.id)
			assert_gte(profile.cover_density, previous.cover_density, "%s: Kleinkram" % profile.id)
		previous = profile


func test_forward_plus_profiles_fill_up_big_screens() -> void:
	for profile: GraphicsProfile in Graphics.profiles():
		var expected: bool = profile.renderer == GraphicsProfile.FORWARD_PLUS
		assert_eq(profile.use_fsr and profile.sharp_lines >= 1080, expected, profile.id)


func test_weak_pcs_use_compatibility_and_top_profiles_forward_plus() -> void:
	assert_eq(Graphics.find_profile("sehr_niedrig").renderer, GraphicsProfile.COMPATIBILITY)
	assert_eq(Graphics.find_profile("niedrig").renderer, GraphicsProfile.COMPATIBILITY)
	for profile_id: String in ["mittel", "hoch", "ultra"]:
		assert_eq(Graphics.find_profile(profile_id).renderer, GraphicsProfile.FORWARD_PLUS, profile_id)
	var ultra: GraphicsProfile = Graphics.find_profile("ultra")
	assert_true(ultra.sdfgi and ultra.volumetric_fog and ultra.ssao, "Ultra zeigt alle Effekte")


func test_first_start_profiles_exist() -> void:
	assert_not_null(Graphics.find_profile(Graphics.FIRST_START_PROFILE))
	assert_not_null(Graphics.find_profile(Graphics.FIRST_START_PROFILE_COMPATIBILITY))


func test_project_renderer_constant_matches_project_file() -> void:
	var project: ConfigFile = ConfigFile.new()
	assert_eq(project.load("res://project.godot"), OK)
	# Godot schreibt Standardwerte nicht in die Datei: Fehlt die Zeile, gilt «forward_plus».
	var renderer: String = project.get_value("rendering", "renderer/rendering_method", GraphicsProfile.FORWARD_PLUS)
	assert_eq(renderer, Graphics.PROJECT_RENDERER)
	assert_eq(project.get_value("application", "config/project_settings_override"), Graphics.RENDERER_OVERRIDE_PATH)
