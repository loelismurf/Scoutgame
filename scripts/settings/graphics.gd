# Autoload «Graphics»: Grafikprofil und Bildeinstellungen des Spielers laden, speichern und anwenden.
#
# - Profile: data/graphics/*.tres (GraphicsProfile). Hier nur Logik, keine Werte.
# - Ein Profil ist nur ein Ausgangspunkt: Jeder Wert lässt sich einzeln ändern (set_value, GraphicsOptionList). Die Änderungen liegen
#   in _custom; _profile ist das gewählte Profil samt Änderungen. Wählt man ein Profil neu, sind sie wieder weg.
# - Einstellungen des Spielers: user://settings.cfg (Profil, eigene Werte, Auflösung, Bildrate, V-Sync).
# - Renderer: Godot wählt ihn beim Programmstart. Deshalb schreibt ein Profilwechsel mit anderem Renderer die
#   Datei user://graphics_override.cfg (project.godot: application/config/project_settings_override);
#   aktiv ist er nach einem Neustart. Mit --rendering-method auf der Kommandozeile lässt er sich übersteuern.
# - Grafiktreiber (nur Windows): Vulkan oder Direct3D 12, geht über dieselbe Datei und gilt auch erst nach einem Neustart (E-122).
#   Kann die Grafikkarte kein Direct3D 12, startet Godot von selbst mit Vulkan. Kommandozeile: --rendering-driver d3d12
# - Vollbild oder Fenster: gilt sofort (Fenster «Grafik», Taste F11 oder Alt+Enter). Dieselbe Datei sorgt dafür, dass das Spiel beim
#   nächsten Mal gleich im Vollbild startet (E-123).
# - Die Welt meldet sich mit register_world() an; dann gelten Sichtweite, Bewuchs, Schatten und Effekte.
extends Node

## Profil, Auflösung oder Bildrate haben sich geändert.
signal settings_changed
## Minikarte ein- oder ausgeblendet.
signal minimap_toggled
## Zwischen Vollbild und Fenster gewechselt.
signal fullscreen_toggled

const PROFILES_DIR: String = "res://data/graphics/"
const SETTINGS_PATH: String = "user://settings.cfg"
const RENDERER_OVERRIDE_PATH: String = "user://graphics_override.cfg"
## Renderer laut project.godot (rendering/renderer/rendering_method) – dafür braucht es keine Override-Datei.
## Ein Test prüft, dass beide Angaben übereinstimmen.
const PROJECT_RENDERER: String = GraphicsProfile.FORWARD_PLUS
## Kantenglättung laut project.godot (rendering/anti_aliasing/quality/msaa_3d). Godot bereitet beim Start nur für diese Stufe Shader
## vor; mit einer anderen würden sie erst beim Zeichnen übersetzt, und das Bild stockt.
const PROJECT_MSAA: Viewport.MSAA = Viewport.MSAA_DISABLED
## Grafiktreiber, so wie Godot sie nennt.
const VULKAN: String = "vulkan"
const DIRECT3D_12: String = "d3d12"
const DRIVERS: Array[String] = [VULKAN, DIRECT3D_12]
## Grafiktreiber laut project.godot (rendering/rendering_device/driver.windows). Ein Test prüft auch das.
const PROJECT_DRIVER: String = VULKAN
const SECTION: String = "graphics"
## Abschnitt der einzeln geänderten Werte.
const CUSTOM_SECTION: String = "graphics_custom"
## Solange der Leistungstest noch nichts gewählt hat: am PC «Hoch», mit dem Compatibility-Renderer «Niedrig», auf Handy und Tablet immer «Handy».
const FIRST_START_PROFILE: String = "hoch"
const FIRST_START_PROFILE_MOBILE: String = "handy"
const FIRST_START_PROFILE_COMPATIBILITY: String = "niedrig"
## Gilt immer auf dem reinen Server ohne Fenster, egal was in den Einstellungen steht.
const SERVER_PROFILE_PATH: String = "res://data/graphics/server.tres"
## Nachschärfen beim Auffüllen: 0 = stark, 2 = kaum.
const FSR_SHARPNESS: float = 0.3
## Shader für ausgeschnittene Blätter, und die Zeile, die ihnen weiche Ränder gibt (_apply_leaf_edges).
const LEAF_SHADERS: Array[Shader] = [
	preload("res://assets/materials/foliage.gdshader"), preload("res://assets/materials/far_tree.gdshader")]
const SMOOTH_EDGES: String = "#define SMOOTH_EDGES\n"
## Auswahl für die Bildrate (0 = unbegrenzt).
const FPS_CHOICES: Array[int] = [30, 40, 60, 75, 90, 120, 144, 165, 240, 0]
## Ab Werk 60: gleichmässige Bilder statt schwankender Bildrate, dazu weniger Lärm und Strom.
const FIRST_FPS_LIMIT: int = 60

## Profile fürs Handy anbieten? Am PC nur zum Ausprobieren (Start mit «-- --touch»).
var shows_phone_profiles: bool = OS.has_feature("mobile") or InputMode.TOUCH_ARGUMENT in OS.get_cmdline_user_args():
	set(value):
		shows_phone_profiles = value
		_profiles.clear()

## Für Tests: andere Dateien, damit die echten Einstellungen unberührt bleiben.
var settings_path: String = SETTINGS_PATH
var renderer_override_path: String = RENDERER_OVERRIDE_PATH

var resolution_scale: float = 1.0
## Höchstens so viele Bilder pro Sekunde (0 = unbegrenzt). Was die Engine bekommt, rechnet engine_limit().
var max_fps: int = FIRST_FPS_LIMIT
var vsync: bool = true
## Bildrate oben rechts anzeigen?
var show_fps: bool = false
## Minikarte anzeigen?
var show_minimap: bool = true
## Gewünschter Grafiktreiber (DRIVERS). Welcher gerade läuft, sagt running_driver().
var driver: String = PROJECT_DRIVER
## Vollbild statt Fenster?
var fullscreen: bool = false
## 3D-Bild auf grossen Bildschirmen mit FSR auffüllen (GraphicsProfile.sharp_lines)? Aus = immer jeden Bildpunkt rechnen.
var use_upscaling: bool = true

var _profiles: Array[GraphicsProfile] = []
var _profile: GraphicsProfile
var _custom: Dictionary[StringName, Variant] = {}
var _world: GameWorld = null
# Fenster oder maximiert: So geht es nach dem Vollbild weiter.
var _mode_before: Window.Mode = Window.MODE_WINDOWED


func _ready() -> void:
	load_settings()
	get_tree().root.size_changed.connect(_on_window_resized)
	if FileAccess.file_exists(settings_path):
		_write_renderer_override()


# Überall im Spiel, auch im Startmenü und in Fenstern. Alt+Enter kennt man aus anderen Spielen; Enter allein öffnet den Chat.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var is_alt_enter: bool = key != null and key.pressed and not key.echo and key.alt_pressed and key.keycode == KEY_ENTER
	if can_choose_fullscreen() and (is_alt_enter or event.is_action_pressed(&"toggle_fullscreen")):
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()


## Alle Profile, vom niedrigsten zum höchsten.
func profiles() -> Array[GraphicsProfile]:
	if _profiles.is_empty():
		for file: String in ResourceLoader.list_directory(PROFILES_DIR):
			if file.ends_with(".tres"):
				var profile := load(PROFILES_DIR + file) as GraphicsProfile
				if is_offered(profile, OS.has_feature("mobile"), shows_phone_profiles):
					_profiles.append(profile)
		_profiles.sort_custom(func(a: GraphicsProfile, b: GraphicsProfile) -> bool: return a.order < b.order)
	return _profiles


## Gibt es dieses Profil auf diesem Gerät? «Hoch», «Ultra» und «Max» zeigen die gescannte Natur und fehlen auf Android,
## «Handy» fehlt auf dem PC.
static func is_offered(profile: GraphicsProfile, is_mobile: bool, with_phone_profiles: bool = is_mobile) -> bool:
	return not profile.server_only and not (is_mobile and profile.desktop_only) and (with_phone_profiles or not profile.mobile_only)


func find_profile(profile_id: String) -> GraphicsProfile:
	for profile: GraphicsProfile in profiles():
		if profile.id == profile_id:
			return profile
	return null


## Das gewählte Profil samt den einzeln geänderten Werten.
func current_profile() -> GraphicsProfile:
	return _profile


## Hat der Spieler einzelne Werte geändert?
func is_customized() -> bool:
	return not _custom.is_empty()


func is_custom_value(property: StringName) -> bool:
	return _custom.has(property)


## Einen einzelnen Wert ändern (GraphicsProfile). Entspricht er dem Profil, gilt er nicht mehr als geändert.
func set_value(property: StringName, value: Variant) -> void:
	if not _store_custom(property, value):
		push_warning("Graphics: %s = %s geht nicht." % [property, value])
		return
	_build_profile(_profile.id)
	_changed()


## Alle einzeln geänderten Werte zurück auf das Profil.
func reset_values() -> void:
	_custom.clear()
	_build_profile(_profile.id)
	_changed()


## Lässt sich diese Einstellung hier ändern? (Android: ohne die teuren; Compatibility: nur, was dieser Renderer kann)
func can_change(option: GraphicsOption) -> bool:
	return not (option.desktop_only and OS.has_feature("mobile")) \
		and not (option.forward_plus_only and _profile.renderer != GraphicsProfile.FORWARD_PLUS)


func _store_custom(property: StringName, value: Variant) -> bool:
	var option: GraphicsOption = GraphicsOptionList.main().find(property)
	if option == null or (option.desktop_only and OS.has_feature("mobile")):
		return false
	var cleaned: Variant = option.cleaned(value)
	if cleaned == null:
		return false
	_custom[property] = cleaned
	return true


# Setzt _profile neu zusammen: Kopie des Profils, darüber die eigenen Werte. Die Datei in data/graphics/ bleibt unberührt.
func _build_profile(profile_id: String) -> void:
	var base: GraphicsProfile = find_profile(profile_id)
	_profile = base.duplicate() as GraphicsProfile
	for property: StringName in _custom.keys():
		_profile.set(property, _custom[property])
		if _profile.get(property) == base.get(property):
			_custom.erase(property)


## Renderer, mit dem das Spiel gerade läuft.
func running_renderer() -> String:
	return RenderingServer.get_current_rendering_method()


## Grafiktreiber, mit dem das Spiel gerade läuft.
func running_driver() -> String:
	return RenderingServer.get_current_rendering_driver_name()


## Gibt es hier eine Wahl? Nur unter Windows, und nur für Profile mit Forward+ (Compatibility benutzt OpenGL).
func can_choose_driver() -> bool:
	return OS.has_feature("windows") and _profile != null and _profile.renderer == GraphicsProfile.FORWARD_PLUS


## Der gewählte Grafiktreiber gilt erst nach einem Neustart.
func driver_needs_restart() -> bool:
	return can_choose_driver() and running_driver() in DRIVERS and driver != running_driver() and not driver_was_refused()


## Das Spiel wurde mit diesem Grafiktreiber gestartet, aber er ging nicht, und Godot hat den anderen genommen.
func driver_was_refused() -> bool:
	return can_choose_driver() and running_driver() in DRIVERS and driver != running_driver() \
		and driver == ProjectSettings.get_setting_with_override(&"rendering/rendering_device/driver")


## Das gewählte Profil braucht einen anderen Renderer als den laufenden → Neustart nötig.
## Handys haben ihren eigenen (rendering_method.mobile). Den wechselt kein Profil, also hilft dort auch kein Neustart.
func needs_restart() -> bool:
	return not OS.has_feature("mobile") and _profile != null and _profile.renderer != running_renderer()


## Das Spiel wollte mit Forward+ starten, aber die Grafikkarte kann es nicht, und Godot hat Compatibility genommen.
func renderer_was_refused() -> bool:
	return running_renderer() == GraphicsProfile.COMPATIBILITY \
		and ProjectSettings.get_setting_with_override(&"rendering/renderer/rendering_method") != GraphicsProfile.COMPATIBILITY


## Steht auf diesem Gerät schon ein Profil in den Einstellungen? Wenn nicht, sucht der Leistungstest eines (PerformanceTest).
func has_chosen_profile() -> bool:
	var file := ConfigFile.new()
	file.load(settings_path)
	return file.has_section_key(SECTION, "profile")


## Die Bilder haben eine andere Grösse, als jetzt eingestellt ist (LaunchMode lädt sie ganz am Anfang).
func textures_need_restart() -> bool:
	return _profile != null and _profile.texture_shrink != LaunchMode.shrink


## Profil beim ersten Start, oder wenn es das gespeicherte hier nicht gibt.
static func first_start_profile(renderer: String, is_mobile: bool) -> String:
	if is_mobile:
		return FIRST_START_PROFILE_MOBILE
	return FIRST_START_PROFILE_COMPATIBILITY if renderer == GraphicsProfile.COMPATIBILITY else FIRST_START_PROFILE


## Liest die Einstellungen (ohne Datei: Profil passend zum laufenden Renderer) und wendet sie an.
func load_settings() -> void:
	if LaunchMode.is_pure_server:
		_use_server_profile()
		return
	var file: ConfigFile = ConfigFile.new()
	file.load(settings_path)  # fehlt sie, gelten überall die Vorgaben
	var fallback: String = first_start_profile(running_renderer(), OS.has_feature("mobile"))
	var wanted: String = String(file.get_value(SECTION, "profile", fallback))
	_custom.clear()
	if file.has_section(CUSTOM_SECTION):
		for property: String in file.get_section_keys(CUSTOM_SECTION):
			_store_custom(property, file.get_value(CUSTOM_SECTION, property))
	var is_known: bool = find_profile(wanted) != null
	_build_profile(wanted if is_known else fallback)
	resolution_scale = clampf(float(file.get_value(SECTION, "resolution_scale", _profile.resolution_scale)), 0.5, 1.0)
	max_fps = maxi(int(file.get_value(SECTION, "fps_limit", _suggested_fps(_profile))), 0)
	vsync = bool(file.get_value(SECTION, "vsync", true))
	show_fps = bool(file.get_value(SECTION, "show_fps", false))
	show_minimap = bool(file.get_value(SECTION, "show_minimap", true))
	use_upscaling = bool(file.get_value(SECTION, "use_upscaling", true))
	fullscreen = bool(file.get_value(SECTION, "fullscreen", false))
	driver = String(file.get_value(SECTION, "driver", PROJECT_DRIVER))
	if not driver in DRIVERS:
		driver = PROJECT_DRIVER
	if not is_known:  # Auflösung und Bildrate gehörten zum fehlenden Profil
		resolution_scale = _profile.resolution_scale
		max_fps = _suggested_fps(_profile)
	apply()


# Der reine Server hat ein eigenes Profil und einen festen Takt. Er liest und ändert die Einstellungen des Spiels nicht, das vielleicht
# auf demselben Computer läuft.
func _use_server_profile() -> void:
	_profile = load(SERVER_PROFILE_PATH) as GraphicsProfile
	vsync = false
	max_fps = _profile.fps_limit
	Engine.physics_ticks_per_second = _profile.fps_limit
	apply()


func save_settings() -> void:
	if LaunchMode.is_pure_server:
		return
	var file: ConfigFile = ConfigFile.new()
	file.load(settings_path)  # die Lautstärken stehen in derselben Datei
	file.set_value(SECTION, "profile", _profile.id)
	file.set_value(SECTION, "resolution_scale", resolution_scale)
	file.set_value(SECTION, "fps_limit", max_fps)
	file.set_value(SECTION, "vsync", vsync)
	file.set_value(SECTION, "show_fps", show_fps)
	file.set_value(SECTION, "show_minimap", show_minimap)
	file.set_value(SECTION, "use_upscaling", use_upscaling)
	file.set_value(SECTION, "fullscreen", fullscreen)
	file.set_value(SECTION, "driver", driver)
	file.set_value(SECTION, LaunchMode.KEY, _profile.texture_shrink)  # für den nächsten Start
	if file.has_section(CUSTOM_SECTION):
		file.erase_section(CUSTOM_SECTION)
	for property: StringName in _custom:
		file.set_value(CUSTOM_SECTION, property, _custom[property])
	file.save(settings_path)
	_write_renderer_override()


## Profil wählen. Verwirft einzeln geänderte Werte und übernimmt die vorgeschlagene Auflösung und Bildrate; speichert und wendet sofort an.
func set_profile(profile_id: String) -> void:
	var profile: GraphicsProfile = find_profile(profile_id)
	if profile == null:
		push_warning("Graphics: Profil «%s» gibt es nicht." % profile_id)
		return
	# Eine selbst gewählte Bildrate bleibt. Der Vorschlag des alten Profils (30 beim Handy) geht mit ihm.
	if profile.fps_limit > 0 or (_profile.fps_limit > 0 and max_fps == _profile.fps_limit):
		max_fps = _suggested_fps(profile)
	_custom.clear()
	_build_profile(profile_id)
	resolution_scale = profile.resolution_scale
	_changed()


static func _suggested_fps(profile: GraphicsProfile) -> int:
	return profile.fps_limit if profile.fps_limit > 0 else FIRST_FPS_LIMIT


func set_resolution_scale(value: float) -> void:
	resolution_scale = clampf(value, 0.5, 1.0)
	_changed()


func set_max_fps(value: int) -> void:
	max_fps = maxi(value, 0)
	_changed()


func set_vsync(enabled: bool) -> void:
	vsync = enabled
	_changed()


func set_show_fps(enabled: bool) -> void:
	show_fps = enabled
	_changed()


func set_show_minimap(enabled: bool) -> void:
	show_minimap = enabled
	save_settings()  # am 3D-Bild ändert sich nichts
	minimap_toggled.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_window()
	save_settings()
	fullscreen_toggled.emit()


## Auf dem Handy füllt das Spiel den Bildschirm immer.
func can_choose_fullscreen() -> bool:
	return OS.has_feature("pc")


func set_use_upscaling(enabled: bool) -> void:
	use_upscaling = enabled
	_changed()


## Grafiktreiber für den nächsten Start (DRIVERS). Am laufenden Bild ändert sich nichts.
func set_driver(value: String) -> void:
	if not value in DRIVERS:
		push_warning("Graphics: Grafiktreiber «%s» gibt es nicht." % value)
		return
	driver = value
	save_settings()


## Anteil der Bildpunkte pro Richtung, den die Grafikkarte bei diesem Fenster wirklich rechnet.
func effective_scale(window_lines: int) -> float:
	if not use_upscaling or not _can_use_fsr() or _profile.sharp_lines <= 0 or window_lines <= _profile.sharp_lines:
		return resolution_scale
	return clampf(minf(resolution_scale, float(_profile.sharp_lines) / window_lines), 0.33, 1.0)


## Die Welt meldet sich an (scripts/world/game_world.gd); bei jeder Änderung wird sie neu eingestellt.
func register_world(world: GameWorld) -> void:
	_world = world
	_apply_world()


func unregister_world(world: GameWorld) -> void:
	if _world == world:
		_world = null


## Wendet alles an: Bild (Auflösung, Kantenglättung, Bildrate) und – falls angemeldet – die Welt.
func apply() -> void:
	if _profile == null:
		return
	var viewport: Viewport = get_tree().root
	_apply_window()
	_apply_resolution()
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profile.fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.mesh_lod_threshold = _profile.mesh_lod_threshold
	RenderingServer.global_shader_parameter_set(&"near_detail_reach", _profile.near_detail_reach)
	RenderingServer.global_shader_parameter_set(&"figure_detail", _profile.figure_detail)
	get_tree().call_group(FigureAnimator.MODELS_GROUP, &"set_detail", _profile.figure_detail)
	RenderingServer.global_shader_parameter_set(&"ground_relief_steps", _profile.ground_relief_steps)
	RenderingServer.global_shader_parameter_set(&"leaf_glow", _profile.leaf_glow)
	RenderingServer.global_shader_parameter_set(&"natural_colors", _profile.natural_colors)
	RenderingServer.global_shader_parameter_set(&"earth_tint", Vector3(_profile.earth_tint.r, _profile.earth_tint.g, _profile.earth_tint.b))
	RenderingServer.global_shader_parameter_set(&"wet_gloss", _profile.wet_gloss)
	RenderingServer.global_shader_parameter_set(&"water_mirror_steps", _profile.water_mirror_steps)
	RenderingServer.directional_shadow_atlas_set_size(_profile.shadow_atlas_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(_profile.soft_shadow_quality as RenderingServer.ShadowQuality)
	RenderingServer.positional_soft_shadow_filter_set_quality(_profile.soft_shadow_quality as RenderingServer.ShadowQuality)
	Engine.max_fps = engine_limit(max_fps, DisplayServer.screen_get_refresh_rate(), vsync)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	_apply_world()


## Bildratengrenze für die Engine. Mit V-Sync muss sie zum Bildschirm passen, sonst stehen Bilder abwechselnd kurz und lang da und es
## ruckelt trotz hoher Bildrate. Es gilt die nächste passende Bildrate: 60 wird bei 144 Hz zu 72 (jedes zweite Bild), bei 100 Hz zu 50.
## 0 = V-Sync genügt.
static func engine_limit(wanted: int, refresh_rate: float, with_vsync: bool) -> int:
	if wanted <= 0 or not with_vsync or refresh_rate <= 0.0:
		return wanted
	var frames_per_picture: int = maxi(roundi(refresh_rate / wanted), 1)
	return 0 if frames_per_picture == 1 else roundi(refresh_rate / frames_per_picture)


## So viele Bilder pro Sekunde zeigt das Spiel höchstens (0 = unbegrenzt), nach Anpassung an den Bildschirm.
func shown_limit() -> int:
	var limit: int = engine_limit(max_fps, DisplayServer.screen_get_refresh_rate(), vsync)
	return limit if limit > 0 or not vsync else maxi(roundi(DisplayServer.screen_get_refresh_rate()), 0)


# Schaltet das Fenster um, wenn es noch nicht zu «fullscreen» passt.
func _apply_window() -> void:
	if DisplayServer.get_name() == "headless" or not can_choose_fullscreen():
		return
	var window: Window = get_tree().root
	if fullscreen == (window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]):
		return
	if fullscreen:
		_mode_before = window.mode
		window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		return
	window.mode = _mode_before
	# Hat das Spiel schon im Vollbild begonnen, kennt Windows keine frühere Grösse: dann die aus project.godot, in der Mitte.
	var screen: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	if window.mode == Window.MODE_WINDOWED and (window.size.x >= screen.size.x or window.size.y >= screen.size.y):
		window.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
		window.move_to_center()


# Ein grösseres Fenster kann von MSAA auf FSR wechseln; dann soll auch der nächste Start dafür Shader vorbereiten.
func _on_window_resized() -> void:
	var before: Viewport.MSAA = get_tree().root.msaa_3d
	_apply_resolution()
	if get_tree().root.msaa_3d != before and FileAccess.file_exists(settings_path):
		_write_renderer_override()


# Auch nach jeder Änderung der Fenstergrösse: Erst dort zeigt sich, ob 2K oder 4K gebraucht wird.
func _apply_resolution() -> void:
	if _profile == null:
		return
	var viewport: Window = get_tree().root
	var share: float = effective_scale(viewport.size.y)
	viewport.scaling_3d_scale = share
	var fills_up: bool = _can_use_fsr() and share < 1.0
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if fills_up else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.fsr_sharpness = FSR_SHARPNESS
	# FSR 2 glättet die Kanten selbst, MSAA und TAA wären doppelte Arbeit.
	viewport.msaa_3d = Viewport.MSAA_DISABLED if fills_up else _msaa_mode(_profile.msaa)
	viewport.use_taa = _profile.taa and not fills_up
	# FSR 2 und TAA mitteln über mehrere Bilder und glätten so auch fest ausgeschnittene Blätter. Die gemalten Pflanzen («Mittel» und tiefer)
	# bekämen damit in der Ferne dunkle Ränder.
	var is_smoothed: bool = fills_up or viewport.use_taa
	_apply_leaf_edges(viewport.msaa_3d != Viewport.MSAA_DISABLED or not is_smoothed or not _profile.scanned_nature)


# Blätter mit weichem Rand oder fest ausgeschnitten (viel schneller), siehe leaf_edge.gdshaderinc. Die Dateien selbst bleiben, wie sie sind.
func _apply_leaf_edges(smooth: bool) -> void:
	for shader: Shader in LEAF_SHADERS:
		var is_smooth: bool = shader.code.begins_with(SMOOTH_EDGES)
		if smooth and not is_smooth:
			shader.code = SMOOTH_EDGES + shader.code
		elif is_smooth and not smooth:
			shader.code = shader.code.trim_prefix(SMOOTH_EDGES)


func _can_use_fsr() -> bool:
	return _profile.use_fsr and running_renderer() == GraphicsProfile.FORWARD_PLUS


func _changed() -> void:
	apply()  # zuerst: save_settings() merkt sich die Kantenglättung, die jetzt gilt
	save_settings()
	settings_changed.emit()


func _apply_world() -> void:
	if _world == null or not is_instance_valid(_world) or _profile == null:
		return
	var streamer: WorldStreamer = _world.streamer
	streamer.small_plant_shadows = _profile.small_plant_shadows
	streamer.simple_tree_shadows = _profile.simple_tree_shadows
	streamer.set_scanned_nature(_profile.scanned_nature)
	streamer.detail_distance_factor = _profile.detail_distance_factor
	streamer.set_load_distance(_profile.view_distance)
	streamer.set_vegetation_density(_profile.vegetation_density, _profile.plant_block)
	if _world.cover != null:
		_world.cover.density = _profile.vegetation_density * _profile.cover_density
		_world.cover.thinning = _profile.cover_thinning
		_world.cover.distance = _profile.cover_distance
	var sun: DirectionalLight3D = _world.sun
	if sun != null:
		sun.shadow_enabled = _profile.shadows_enabled
		sun.directional_shadow_max_distance = _profile.shadow_distance
		sun.directional_shadow_mode = _shadow_mode(_profile.shadow_splits)
		sun.light_angular_distance = _profile.sun_angular_size
	var environment: Environment = _world.get_environment()
	if environment != null:
		environment.fog_density = _profile.fog_density
		environment.ssao_enabled = _profile.ssao
		environment.ssil_enabled = _profile.ssil
		environment.sdfgi_enabled = _profile.sdfgi
		environment.sdfgi_energy = _profile.bounce_energy
		environment.glow_enabled = _profile.glow
		environment.volumetric_fog_enabled = _profile.volumetric_fog
		environment.volumetric_fog_density = _profile.volumetric_fog_density
		environment.volumetric_fog_anisotropy = _profile.volumetric_anisotropy
		environment.volumetric_fog_length = _profile.volumetric_length
		environment.tonemap_mode = _profile.tonemap as Environment.ToneMapper
		environment.tonemap_exposure = _profile.exposure
		environment.tonemap_white = _profile.tonemap_white
		environment.fog_aerial_perspective = _profile.aerial_perspective
		environment.fog_sun_scatter = _profile.fog_sun_scatter


# Renderer, Grafiktreiber, Kantenglättung und Vollbild für den nächsten Start. Entsprechen alle project.godot, braucht es keine Datei.
func _write_renderer_override() -> void:
	if LaunchMode.is_pure_server:
		return
	var msaa: Viewport.MSAA = get_tree().root.msaa_3d
	if _profile.renderer == PROJECT_RENDERER and msaa == PROJECT_MSAA and driver == PROJECT_DRIVER and not fullscreen:
		if FileAccess.file_exists(renderer_override_path):
			DirAccess.remove_absolute(renderer_override_path)
		return
	var file: ConfigFile = ConfigFile.new()
	file.set_value("rendering", "renderer/rendering_method", _profile.renderer)
	file.set_value("rendering", "anti_aliasing/quality/msaa_3d", msaa)
	file.set_value("rendering", "rendering_device/driver.windows", driver)
	if fullscreen:
		file.set_value("display", "window/size/mode", Window.MODE_EXCLUSIVE_FULLSCREEN)
	file.save(renderer_override_path)


static func _msaa_mode(samples: int) -> Viewport.MSAA:
	match samples:
		2:
			return Viewport.MSAA_2X
		4:
			return Viewport.MSAA_4X
		8:
			return Viewport.MSAA_8X
	return Viewport.MSAA_DISABLED


static func _shadow_mode(splits: int) -> DirectionalLight3D.ShadowMode:
	match splits:
		2:
			return DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		4:
			return DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	return DirectionalLight3D.SHADOW_ORTHOGONAL
