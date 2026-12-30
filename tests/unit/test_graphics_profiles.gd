# Grafikprofile in data/graphics/: vollständig, sinnvoll gestuft, Renderer passend (E-021).
extends GutTest


func test_six_profiles_in_order() -> void:
	var ids: Array[String] = []
	for profile: GraphicsProfile in Graphics.profiles():
		ids.append(profile.id)
	assert_eq(ids, ["sehr_niedrig", "niedrig", "mittel", "hoch", "ultra", "max"] as Array[String])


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
			assert_gte(profile.figure_detail, previous.figure_detail, "%s: Menschen" % profile.id)
			assert_gte(profile.near_detail_reach, previous.near_detail_reach, "%s: Feinstruktur" % profile.id)
			assert_gte(profile.cover_density, previous.cover_density, "%s: Kleinkram" % profile.id)
		previous = profile


## Hoch und Ultra rechnen schon bei 1080 Zeilen etwas weniger und lassen FSR 2 auffüllen: schärferes Laub als mit MSAA und TAA (E-100).
func test_forward_plus_profiles_fill_up_big_screens() -> void:
	for profile: GraphicsProfile in Graphics.profiles():
		var expected: bool = profile.renderer == GraphicsProfile.FORWARD_PLUS
		assert_eq(profile.use_fsr and profile.sharp_lines >= (720 if profile.id in ["hoch", "ultra"] else 1080), expected, profile.id)


func test_weak_pcs_use_compatibility_and_top_profiles_forward_plus() -> void:
	assert_eq(Graphics.find_profile("sehr_niedrig").renderer, GraphicsProfile.COMPATIBILITY)
	assert_eq(Graphics.find_profile("niedrig").renderer, GraphicsProfile.COMPATIBILITY)
	for profile_id: String in ["mittel", "hoch", "ultra", "max"]:
		assert_eq(Graphics.find_profile(profile_id).renderer, GraphicsProfile.FORWARD_PLUS, profile_id)
	var ultra: GraphicsProfile = Graphics.find_profile("ultra")
	assert_true(ultra.sdfgi and ultra.volumetric_fog and ultra.ssao, "Ultra zeigt alle Effekte")


## Die schöne, gescannte Natur gehört zu Hoch, Ultra und Max; Mittel und tiefer bleiben vereinfacht.
func test_only_the_upper_profiles_show_scanned_nature() -> void:
	for profile: GraphicsProfile in Graphics.profiles():
		var beautiful: bool = profile.id in ["hoch", "ultra", "max"]
		assert_eq(profile.scanned_nature, beautiful, "%s: gescannte Natur" % profile.id)
		assert_eq(profile.natural_colors > 0.0, beautiful, "%s: natürliche Farben" % profile.id)


func test_scanned_profiles_are_only_offered_on_pcs() -> void:
	for profile: GraphicsProfile in Graphics.profiles():
		assert_true(Graphics.is_offered(profile, false), "%s auf dem PC" % profile.id)
		assert_eq(Graphics.is_offered(profile, true), profile.id not in ["hoch", "ultra", "max"], "%s auf Android" % profile.id)


func test_first_start_profiles_exist() -> void:
	assert_not_null(Graphics.find_profile(Graphics.FIRST_START_PROFILE))
	assert_not_null(Graphics.find_profile(Graphics.FIRST_START_PROFILE_COMPATIBILITY))
	for renderer: String in ["mobile", GraphicsProfile.COMPATIBILITY]:
		assert_eq(Graphics.first_start_profile(renderer, true), "handy", renderer)


## «Handy» gibt es nur auf Handy und Tablet, und es braucht überall höchstens so viel wie «Mittel».
func test_phone_profile_is_lighter_than_medium() -> void:
	var phone: GraphicsProfile = load("res://data/graphics/handy.tres")
	var medium: GraphicsProfile = Graphics.find_profile("mittel")
	assert_true(Graphics.is_offered(phone, true), "auf Android")
	assert_false(Graphics.is_offered(phone, false), "am PC")
	assert_true(Graphics.is_offered(phone, false, true), "am PC mit --touch")
	assert_eq(phone.fps_limit, 30)
	assert_true(phone.fps_limit in Graphics.FPS_CHOICES, "im Fenster wählbar")
	for value: StringName in [&"view_distance", &"vegetation_density", &"cover_distance", &"shadow_distance", &"shadow_splits",
			&"shadow_atlas_size", &"figure_detail", &"effects_amount", &"resolution_scale"]:
		assert_lt(float(phone.get(value)), float(medium.get(value)), value)
	assert_false(phone.scanned_nature or phone.ssao or phone.glow or phone.volumetric_fog, "keine teuren Effekte")
	for option: GraphicsOption in GraphicsOptionList.main().options:
		if option.is_slider():
			assert_between(float(phone.get(option.property)), option.lowest, option.highest, option.property)


func test_project_renderer_constant_matches_project_file() -> void:
	var project: ConfigFile = ConfigFile.new()
	assert_eq(project.load("res://project.godot"), OK)
	# Godot schreibt Standardwerte nicht in die Datei: Fehlt die Zeile, gilt «forward_plus».
	var renderer: String = project.get_value("rendering", "renderer/rendering_method", GraphicsProfile.FORWARD_PLUS)
	assert_eq(renderer, Graphics.PROJECT_RENDERER)
	assert_eq(int(project.get_value("rendering", "anti_aliasing/quality/msaa_3d", 0)), int(Graphics.PROJECT_MSAA), "Kantenglättung")
	assert_eq(project.get_value("rendering", "rendering_device/driver.windows", Graphics.VULKAN), Graphics.PROJECT_DRIVER, "Grafiktreiber")
	assert_eq(project.get_value("application", "config/project_settings_override"), Graphics.RENDERER_OVERRIDE_PATH)


## Das Fenster «Grafik» zeigt jeden Wert des Profils; neue Werte brauchen einen Eintrag in graphics_options.tres.
func test_every_profile_value_can_be_changed() -> void:
	# earth_tint gehört zur gescannten Natur, resolution_scale und fps_limit haben eigene Regler.
	var fixed: Array[String] = ["id", "display_name", "description", "order", "desktop_only", "mobile_only", "server_only", "earth_tint", "resolution_scale", "fps_limit"]
	for entry: Dictionary in (GraphicsProfile as Script).get_script_property_list():
		if entry.usage & PROPERTY_USAGE_STORAGE and entry.name not in fixed:
			assert_not_null(GraphicsOptionList.main().find(entry.name), "%s fehlt in graphics_options.tres" % entry.name)


func test_options_fit_all_profiles() -> void:
	for option: GraphicsOption in GraphicsOptionList.main().options:
		assert_false(option.label.is_empty() or option.group.is_empty() or option.hint.is_empty(), "%s: Texte" % option.property)
		assert_eq(option.choices.size(), option.choice_names.size(), "%s: Namen" % option.property)
		for profile: GraphicsProfile in Graphics.profiles():
			var value: Variant = profile.get(option.property)
			assert_not_null(value, "%s gibt es im Profil" % option.property)
			if option.is_slider():
				assert_between(float(value), option.lowest, option.highest, "%s in %s" % [option.property, profile.id])


## Mit V-Sync steht jedes Bild gleich lang, darum muss die Grenze zum Bildschirm passen.
func test_frame_limit_fits_the_screen() -> void:
	for example: Array in [[60, 60.0, 0], [60, 59.94, 0], [60, 75.0, 0], [60, 100.0, 50], [60, 120.0, 60], [60, 144.0, 72], [60, 165.0, 55], [60, 240.0, 60], [30, 60.0, 30], [0, 144.0, 0]]:
		assert_eq(Graphics.engine_limit(example[0], example[1], true), example[2], "%d bei %d Hz" % [example[0], example[1]])
	assert_eq(Graphics.engine_limit(60, 144.0, false), 60, "ohne V-Sync genau der gewählte Wert")
	assert_eq(Graphics.engine_limit(60, -1.0, true), 60, "Bildschirm unbekannt")


func test_effect_scenes_are_prepared_while_loading() -> void:
	var config: LoadingConfig = load("res://data/balancing/loading.tres")
	var paths: Array[String] = ShaderWarmup.scene_paths(config.warm_folders)
	assert_gt(paths.size(), 0)
	for path: String in paths:
		assert_true(ResourceLoader.exists(path), path)
