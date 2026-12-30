# Grafik-Einstellungen: speichern, laden, Renderer für den nächsten Start, Wirkung auf die Welt.
# Benutzt eigene Dateien in user://test_graphics/ – die echten Einstellungen bleiben unberührt.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const TEST_DIR: String = "user://test_graphics/"

var _main: Node


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	_remove_test_files()
	Graphics.settings_path = TEST_DIR + "settings.cfg"
	Graphics.renderer_override_path = TEST_DIR + "graphics_override.cfg"
	Graphics.load_settings()


func after_each() -> void:
	if _main != null:
		_main.free()
		_main = null
	SaveSession.enabled = true
	Graphics.shows_phone_profiles = false
	_remove_test_files()
	Graphics.settings_path = Graphics.SETTINGS_PATH
	Graphics.renderer_override_path = Graphics.RENDERER_OVERRIDE_PATH
	Graphics.load_settings()  # nur lesen: echte Einstellungen wieder aktiv


func test_first_start_picks_a_profile_for_the_running_renderer() -> void:
	var expected: String = Graphics.FIRST_START_PROFILE_COMPATIBILITY \
		if Graphics.running_renderer() == GraphicsProfile.COMPATIBILITY else Graphics.FIRST_START_PROFILE
	assert_eq(Graphics.current_profile().id, expected)
	assert_false(FileAccess.file_exists(Graphics.settings_path), "Ohne Änderung wird nichts geschrieben")


# Die Grösse der Bilder steht in der Datei, die LaunchMode beim nächsten Start liest, noch bevor es Profile gibt.
func test_texture_size_is_ready_for_the_next_start() -> void:
	assert_eq(LaunchMode.SETTINGS_PATH, Graphics.SETTINGS_PATH)
	assert_eq(LaunchMode.SECTION, Graphics.SECTION)
	assert_eq(LaunchMode.FIRST_START_MOBILE, (load("res://data/graphics/handy.tres") as GraphicsProfile).texture_shrink)
	Graphics.set_profile("sehr_niedrig")
	var file := ConfigFile.new()
	file.load(Graphics.settings_path)
	assert_eq(file.get_value(LaunchMode.SECTION, LaunchMode.KEY), 1)
	assert_true(Graphics.textures_need_restart())
	Graphics.set_profile("hoch")
	assert_false(Graphics.textures_need_restart(), "volle Bilder sind schon geladen")


func test_choice_is_saved_and_loaded_again() -> void:
	Graphics.set_profile("mittel")
	Graphics.set_resolution_scale(0.8)
	Graphics.set_max_fps(60)
	Graphics.set_vsync(false)
	Graphics.set_profile("sehr_niedrig")
	Graphics.set_resolution_scale(0.85)
	Graphics.load_settings()
	assert_eq(Graphics.current_profile().id, "sehr_niedrig")
	assert_almost_eq(Graphics.resolution_scale, 0.85, 0.001)
	assert_eq(Graphics.max_fps, 60)
	assert_false(Graphics.vsync)
	assert_eq(Engine.max_fps, 60, "Bildrate gilt sofort")
	Graphics.set_max_fps(0)


func test_profile_suggests_its_resolution() -> void:
	Graphics.set_resolution_scale(0.6)
	Graphics.set_profile("sehr_niedrig")
	assert_almost_eq(Graphics.resolution_scale, Graphics.find_profile("sehr_niedrig").resolution_scale, 0.001)
	assert_almost_eq(get_tree().root.scaling_3d_scale, Graphics.resolution_scale, 0.001)


## «Handy» bringt 30 Bilder pro Sekunde mit. Wer selbst etwas wählt, behält seine Wahl.
func test_phone_profile_brings_its_frame_limit() -> void:
	Graphics.shows_phone_profiles = true
	Graphics.set_profile("mittel")
	assert_eq(Graphics.max_fps, Graphics.FIRST_FPS_LIMIT, "Mittel schlägt nichts vor")
	Graphics.set_profile("handy")
	assert_eq(Graphics.max_fps, 30)
	assert_almost_eq(Graphics.resolution_scale, 0.7, 0.001)
	Graphics.load_settings()
	assert_eq(Graphics.current_profile().id, "handy", "gespeichert")
	assert_eq(Graphics.max_fps, 30)
	Graphics.set_profile("mittel")
	assert_eq(Graphics.max_fps, Graphics.FIRST_FPS_LIMIT, "der Vorschlag geht mit dem Profil")
	Graphics.set_profile("handy")
	Graphics.set_max_fps(40)
	Graphics.load_settings()
	assert_eq(Graphics.max_fps, 40, "selbst gewählt")
	Graphics.set_profile("mittel")
	assert_eq(Graphics.max_fps, 40, "bleibt auch beim Wechsel")


## Am PC mit «--touch» gewählt und danach normal gestartet: Das Profil fehlt, also gelten die Vorgaben des Startprofils.
func test_missing_profile_does_not_leave_its_values_behind() -> void:
	Graphics.shows_phone_profiles = true
	Graphics.set_profile("handy")
	Graphics.shows_phone_profiles = false
	Graphics.load_settings()
	assert_ne(Graphics.current_profile().id, "handy")
	assert_almost_eq(Graphics.resolution_scale, Graphics.current_profile().resolution_scale, 0.001)
	assert_eq(Graphics.max_fps, Graphics.FIRST_FPS_LIMIT)


func test_big_screens_are_filled_up_with_fsr() -> void:
	if Graphics.running_renderer() != GraphicsProfile.FORWARD_PLUS:
		pass_test("FSR gibt es nur mit Forward+")
		return
	Graphics.set_profile("hoch")
	var lines: int = Graphics.current_profile().sharp_lines
	assert_almost_eq(Graphics.effective_scale(lines), 1.0, 0.001, "kleine Fenster bleiben voll")
	assert_almost_eq(Graphics.effective_scale(2160), lines / 2160.0, 0.001, "4K wird aufgefüllt")
	Graphics.set_use_upscaling(false)
	assert_almost_eq(Graphics.effective_scale(2160), 1.0, 0.001, "ausgeschaltet: jeder Bildpunkt")
	Graphics.load_settings()
	assert_false(Graphics.use_upscaling, "gespeichert")


func test_other_renderer_is_written_for_the_next_start() -> void:
	Graphics.set_profile("niedrig")
	var override: ConfigFile = ConfigFile.new()
	assert_eq(override.load(Graphics.renderer_override_path), OK, "Override-Datei geschrieben")
	assert_eq(override.get_value("rendering", "renderer/rendering_method"), GraphicsProfile.COMPATIBILITY)
	assert_eq(Graphics.needs_restart(), Graphics.running_renderer() != GraphicsProfile.COMPATIBILITY)
	Graphics.set_profile("hoch")
	assert_false(FileAccess.file_exists(Graphics.renderer_override_path), "Standard-Renderer braucht keine Datei")


func test_single_values_are_saved_on_top_of_the_profile() -> void:
	Graphics.set_profile("hoch")
	var base: float = Graphics.find_profile("hoch").view_distance
	assert_false(Graphics.is_customized())
	Graphics.set_value(&"view_distance", 400.0)
	assert_true(Graphics.is_custom_value(&"view_distance"))
	assert_eq(Graphics.find_profile("hoch").view_distance, base, "das Profil selbst bleibt, wie es ist")
	Graphics.load_settings()
	assert_eq(Graphics.current_profile().id, "hoch")
	assert_almost_eq(Graphics.current_profile().view_distance, 400.0, 0.01, "gespeichert")
	Graphics.set_value(&"view_distance", base)
	assert_false(Graphics.is_customized(), "wieder wie im Profil")


func test_reset_and_choosing_a_profile_drop_single_values() -> void:
	Graphics.set_profile("hoch")
	Graphics.set_value(&"ssao", false)
	Graphics.reset_values()
	assert_true(Graphics.current_profile().ssao)
	Graphics.set_value(&"ssao", false)
	Graphics.set_profile("hoch")
	assert_true(Graphics.current_profile().ssao)
	Graphics.load_settings()
	assert_false(Graphics.is_customized())


func test_broken_values_from_the_file_are_ignored() -> void:
	Graphics.set_profile("hoch")
	var file := ConfigFile.new()
	file.load(Graphics.settings_path)
	file.set_value(Graphics.CUSTOM_SECTION, "view_distance", "weit")
	file.set_value(Graphics.CUSTOM_SECTION, "gibt_es_nicht", 3)
	file.set_value(Graphics.CUSTOM_SECTION, "cover_distance", 99999.0)
	file.save(Graphics.settings_path)
	Graphics.load_settings()
	assert_eq(Graphics.current_profile().view_distance, Graphics.find_profile("hoch").view_distance)
	assert_almost_eq(Graphics.current_profile().cover_distance, GraphicsOptionList.main().find(&"cover_distance").highest, 0.01, "auf das Höchste begrenzt")


## Godot bereitet Shader beim Start nur für die Kantenglättung vor, die in den Projekteinstellungen steht.
func test_antialiasing_is_written_for_the_next_start() -> void:
	if Graphics.running_renderer() != GraphicsProfile.FORWARD_PLUS:
		pass_test("betrifft nur Forward+")
		return
	Graphics.set_profile("mittel")
	Graphics.set_value(&"msaa", 4)
	var override := ConfigFile.new()
	assert_eq(override.load(Graphics.renderer_override_path), OK)
	assert_eq(int(override.get_value("rendering", "anti_aliasing/quality/msaa_3d")), int(get_tree().root.msaa_3d))


## Der Grafiktreiber gilt erst beim nächsten Start; bis dahin steht er in derselben Datei wie der Renderer.
func test_driver_is_saved_and_written_for_the_next_start() -> void:
	Graphics.set_profile("hoch")
	assert_eq(Graphics.driver, Graphics.PROJECT_DRIVER, "ab Werk")
	Graphics.set_driver(Graphics.DIRECT3D_12)
	var override := ConfigFile.new()
	assert_eq(override.load(Graphics.renderer_override_path), OK, "Override-Datei geschrieben")
	assert_eq(override.get_value("rendering", "rendering_device/driver.windows"), Graphics.DIRECT3D_12)
	Graphics.load_settings()
	assert_eq(Graphics.driver, Graphics.DIRECT3D_12, "gespeichert")
	Graphics.set_profile("niedrig")
	assert_false(Graphics.can_choose_driver(), "Compatibility benutzt OpenGL")
	assert_false(Graphics.driver_needs_restart())
	Graphics.set_profile("hoch")
	assert_eq(Graphics.driver, Graphics.DIRECT3D_12, "ein anderes Profil lässt den Treiber stehen")
	Graphics.set_driver(Graphics.VULKAN)
	assert_false(FileAccess.file_exists(Graphics.renderer_override_path), "Vulkan ist der Standard und braucht keine Datei")


## Vollbild gilt sofort, wird gespeichert, und das nächste Mal startet das Spiel gleich so.
func test_fullscreen_is_saved_and_toggled_with_the_key() -> void:
	Graphics.set_profile("hoch")
	assert_false(Graphics.fullscreen, "ab Werk im Fenster")
	watch_signals(Graphics)
	var press := InputEventAction.new()
	press.action = &"toggle_fullscreen"
	press.pressed = true
	Graphics._input(press)
	assert_true(Graphics.fullscreen)
	assert_signal_emitted(Graphics, "fullscreen_toggled")
	var override := ConfigFile.new()
	assert_eq(override.load(Graphics.renderer_override_path), OK)
	assert_eq(int(override.get_value("display", "window/size/mode")), Window.MODE_EXCLUSIVE_FULLSCREEN)
	Graphics.load_settings()
	assert_true(Graphics.fullscreen, "gespeichert")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	Graphics._input(enter)
	assert_true(Graphics.fullscreen, "Enter allein öffnet den Chat")
	enter.alt_pressed = true
	Graphics._input(enter)
	assert_false(Graphics.fullscreen, "Alt+Enter wechselt zurück")
	assert_false(FileAccess.file_exists(Graphics.renderer_override_path))


func test_unknown_driver_is_ignored() -> void:
	Graphics.set_profile("hoch")
	var file := ConfigFile.new()
	file.load(Graphics.settings_path)
	file.set_value(Graphics.SECTION, "driver", "gibt_es_nicht")
	file.save(Graphics.settings_path)
	Graphics.load_settings()
	assert_eq(Graphics.driver, Graphics.PROJECT_DRIVER)


func test_profile_changes_the_world() -> void:
	SaveSession.enabled = false
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	var world: GameWorld = _main.get_node("World")
	Graphics.set_profile("sehr_niedrig")
	assert_almost_eq(world.streamer.load_distance, 200.0, 0.01, "Sichtweite")
	assert_almost_eq(world.streamer.vegetation_density, 0.3, 0.01, "Bewuchs")
	assert_false(world.sun.shadow_enabled, "keine Schatten")
	assert_false(world.get_environment().ssao_enabled)
	Graphics.set_profile("ultra")
	assert_almost_eq(world.streamer.load_distance, 900.0, 0.01)
	assert_true(world.sun.shadow_enabled)
	assert_eq(world.sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	assert_true(world.get_environment().sdfgi_enabled, "globale Beleuchtung")
	assert_true(world.get_environment().volumetric_fog_enabled)
	var saved: PackedScene = load("res://scenes/world/tannental.tscn")
	var fresh: Node = saved.instantiate()
	assert_false((fresh.get_node("WorldEnvironment") as WorldEnvironment).environment.sdfgi_enabled,
		"gespeicherte Szene bleibt unverändert")
	fresh.free()


func _remove_test_files() -> void:
	for file: String in ["settings.cfg", "graphics_override.cfg"]:
		if FileAccess.file_exists(TEST_DIR + file):
			DirAccess.remove_absolute(TEST_DIR + file)


## Fest ausgeschnittene Blätter sind viel schneller, brauchen aber FSR 2 oder TAA, die ihren Rand glätten.
func test_leaves_are_solid_when_the_picture_is_smoothed_over_time() -> void:
	var leaves: Shader = Graphics.LEAF_SHADERS[0]  # über eine Variable: «LEAF_SHADERS[0].code» rechnet GDScript schon beim Übersetzen aus
	Graphics.set_profile("hoch")
	assert_false(leaves.code.begins_with(Graphics.SMOOTH_EDGES), "Hoch: FSR 2 oder TAA")
	Graphics.set_value(&"msaa", 4)
	Graphics.set_value(&"taa", false)
	Graphics.set_use_upscaling(false)
	assert_true(leaves.code.begins_with(Graphics.SMOOTH_EDGES), "MSAA glättet weiche Ränder")
	Graphics.reset_values()
	Graphics.set_profile("mittel")
	assert_true(leaves.code.begins_with(Graphics.SMOOTH_EDGES), "Mittel: gemalte Pflanzen, meist ohne FSR 2 und TAA")
	for shader: Shader in Graphics.LEAF_SHADERS:
		assert_eq(shader.code.count(Graphics.SMOOTH_EDGES), 1, shader.resource_path)
		assert_string_contains(shader.code, "#ifdef SMOOTH_EDGES")
	Graphics.set_use_upscaling(true)
