# Autoload «Graphics»: Grafikprofil und Bildeinstellungen des Spielers laden, speichern und anwenden.
#
# - Profile: data/graphics/*.tres (GraphicsProfile). Hier nur Logik, keine Werte.
# - Einstellungen des Spielers: user://settings.cfg (Profil, Auflösung, Bildrate, V-Sync).
# - Renderer: Godot wählt ihn beim Programmstart. Deshalb schreibt ein Profilwechsel mit anderem Renderer die
#   Datei user://graphics_override.cfg (project.godot: application/config/project_settings_override);
#   aktiv ist er nach einem Neustart. Mit --rendering-method auf der Kommandozeile lässt er sich übersteuern.
# - Die Welt meldet sich mit register_world() an; dann gelten Sichtweite, Bewuchs, Schatten und Effekte.
extends Node

## Profil, Auflösung oder Bildrate haben sich geändert.
signal settings_changed
## Minikarte ein- oder ausgeblendet.
signal minimap_toggled

const PROFILES_DIR: String = "res://data/graphics/"
const SETTINGS_PATH: String = "user://settings.cfg"
const RENDERER_OVERRIDE_PATH: String = "user://graphics_override.cfg"
## Renderer laut project.godot (rendering/renderer/rendering_method) – dafür braucht es keine Override-Datei.
## Ein Test prüft, dass beide Angaben übereinstimmen.
const PROJECT_RENDERER: String = GraphicsProfile.FORWARD_PLUS
const SECTION: String = "graphics"
## Erster Start: dieses Profil auf Forward+, bzw. das zweite auf dem Compatibility-Renderer.
const FIRST_START_PROFILE: String = "hoch"
const FIRST_START_PROFILE_COMPATIBILITY: String = "niedrig"
## Nachschärfen beim Auffüllen: 0 = stark, 2 = kaum.
const FSR_SHARPNESS: float = 0.3
## Auswahl für die Bildrate (0 = unbegrenzt).
const FPS_CHOICES: Array[int] = [30, 60, 90, 120, 144, 0]

## Für Tests: andere Dateien, damit die echten Einstellungen unberührt bleiben.
var settings_path: String = SETTINGS_PATH
var renderer_override_path: String = RENDERER_OVERRIDE_PATH

var resolution_scale: float = 1.0
var max_fps: int = 0
var vsync: bool = true
## Bildrate oben rechts anzeigen?
var show_fps: bool = false
## Minikarte unten rechts anzeigen?
var show_minimap: bool = true
## 3D-Bild auf grossen Bildschirmen mit FSR auffüllen (GraphicsProfile.sharp_lines)? Aus = immer jeden Bildpunkt rechnen.
var use_upscaling: bool = true

var _profiles: Array[GraphicsProfile] = []
var _profile: GraphicsProfile
var _world: GameWorld = null


func _ready() -> void:
	load_settings()
	get_tree().root.size_changed.connect(_apply_resolution)


## Alle Profile, vom niedrigsten zum höchsten.
func profiles() -> Array[GraphicsProfile]:
	if _profiles.is_empty():
		for file: String in ResourceLoader.list_directory(PROFILES_DIR):
			if file.ends_with(".tres"):
				_profiles.append(load(PROFILES_DIR + file) as GraphicsProfile)
		_profiles.sort_custom(func(a: GraphicsProfile, b: GraphicsProfile) -> bool: return a.order < b.order)
	return _profiles


func find_profile(profile_id: String) -> GraphicsProfile:
	for profile: GraphicsProfile in profiles():
		if profile.id == profile_id:
			return profile
	return null


func current_profile() -> GraphicsProfile:
	return _profile


## Renderer, mit dem das Spiel gerade läuft.
func running_renderer() -> String:
	return RenderingServer.get_current_rendering_method()


## Das gewählte Profil braucht einen anderen Renderer als den laufenden → Neustart nötig.
func needs_restart() -> bool:
	return _profile != null and _profile.renderer != running_renderer()


## Liest die Einstellungen (ohne Datei: Profil passend zum laufenden Renderer) und wendet sie an.
func load_settings() -> void:
	var file: ConfigFile = ConfigFile.new()
	var has_file: bool = file.load(settings_path) == OK
	var fallback: String = FIRST_START_PROFILE_COMPATIBILITY if running_renderer() == GraphicsProfile.COMPATIBILITY \
		else FIRST_START_PROFILE
	_profile = find_profile(String(file.get_value(SECTION, "profile", fallback)))
	if _profile == null:
		_profile = find_profile(fallback)
	resolution_scale = clampf(float(file.get_value(SECTION, "resolution_scale", _profile.resolution_scale)), 0.5, 1.0)
	max_fps = int(file.get_value(SECTION, "max_fps", 0))
	vsync = bool(file.get_value(SECTION, "vsync", true))
	show_fps = bool(file.get_value(SECTION, "show_fps", false))
	show_minimap = bool(file.get_value(SECTION, "show_minimap", true))
	use_upscaling = bool(file.get_value(SECTION, "use_upscaling", true))
	if not has_file:
		resolution_scale = _profile.resolution_scale
	apply()


func save_settings() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.load(settings_path)  # die Lautstärken stehen in derselben Datei
	file.set_value(SECTION, "profile", _profile.id)
	file.set_value(SECTION, "resolution_scale", resolution_scale)
	file.set_value(SECTION, "max_fps", max_fps)
	file.set_value(SECTION, "vsync", vsync)
	file.set_value(SECTION, "show_fps", show_fps)
	file.set_value(SECTION, "show_minimap", show_minimap)
	file.set_value(SECTION, "use_upscaling", use_upscaling)
	file.save(settings_path)
	_write_renderer_override()


## Profil wählen. Übernimmt dessen vorgeschlagene Auflösung; speichert und wendet sofort an.
func set_profile(profile_id: String) -> void:
	var profile: GraphicsProfile = find_profile(profile_id)
	if profile == null:
		push_warning("Graphics: Profil «%s» gibt es nicht." % profile_id)
		return
	_profile = profile
	resolution_scale = profile.resolution_scale
	_changed()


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


func set_use_upscaling(enabled: bool) -> void:
	use_upscaling = enabled
	_changed()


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
	_apply_resolution()
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profile.fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.mesh_lod_threshold = _profile.mesh_lod_threshold
	RenderingServer.global_shader_parameter_set(&"near_detail_reach", _profile.near_detail_reach)
	RenderingServer.directional_shadow_atlas_set_size(_profile.shadow_atlas_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(_profile.soft_shadow_quality as RenderingServer.ShadowQuality)
	RenderingServer.positional_soft_shadow_filter_set_quality(_profile.soft_shadow_quality as RenderingServer.ShadowQuality)
	Engine.max_fps = max_fps
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	_apply_world()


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


func _can_use_fsr() -> bool:
	return _profile.use_fsr and running_renderer() == GraphicsProfile.FORWARD_PLUS


func _changed() -> void:
	save_settings()
	apply()
	settings_changed.emit()


func _apply_world() -> void:
	if _world == null or not is_instance_valid(_world) or _profile == null:
		return
	var streamer: WorldStreamer = _world.streamer
	streamer.small_plant_shadows = _profile.small_plant_shadows
	streamer.detail_distance_factor = _profile.detail_distance_factor
	streamer.detailed_shadow_distance = _profile.detailed_shadow_distance
	streamer.set_load_distance(_profile.view_distance)
	streamer.set_vegetation_density(_profile.vegetation_density)
	if _world.cover != null:
		_world.cover.density = _profile.vegetation_density * _profile.cover_density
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
		environment.glow_enabled = _profile.glow
		environment.volumetric_fog_enabled = _profile.volumetric_fog
		environment.volumetric_fog_density = _profile.volumetric_fog_density


# Renderer-Wahl für den nächsten Start. Entspricht er project.godot, braucht es keine Datei.
func _write_renderer_override() -> void:
	if _profile.renderer == PROJECT_RENDERER:
		if FileAccess.file_exists(renderer_override_path):
			DirAccess.remove_absolute(renderer_override_path)
		return
	var file: ConfigFile = ConfigFile.new()
	file.set_value("rendering", "renderer/rendering_method", _profile.renderer)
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
