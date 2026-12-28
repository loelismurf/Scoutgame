# Tageszeit und Wetter sichtbar machen: Sonnenstand, Licht- und Himmelsfarben, Farbstimmung,
# Nebel, Regen, Nässe, Blitze.
# Liest Uhrzeit und Wetter aus der WorldClock und Werte aus data/balancing/sky.tres. Reine Darstellung –
# ändert keinen Spielstand. Hängt als Node «Sky» in der Welt (scenes/world/tannental.tscn).
class_name SkyController
extends Node

const CONFIG_PATH: String = "res://data/balancing/sky.tres"
## So oft pro Sekunde werden Licht und Himmel nachgeführt (öfter sieht man nicht).
const UPDATES_PER_SECOND: float = 10.0
const RAIN_PICTURE: Texture2D = preload("res://assets/textures/effects/drop.png")
## Farbe des Lichts auf Rauch, Wolken und Spuren in der Nacht.
const NIGHT_LIGHT: Color = Color(0.12, 0.15, 0.24)
## So hoch über der Kamera wird nach einem Dach gesucht.
const ROOF_SEARCH: float = 14.0
const WORLD_LAYER: int = 1
## Bewölkung für die gemalten Wolken bei klarem Himmel: ein paar Schönwetterwolken.
const FAIR_WEATHER_CLOUDS: float = 0.22

@export var world: GameWorld
@export var clock: WorldClock
## Bemalte Berge am Horizont (darf fehlen).
@export var panorama: MountainPanorama
## Ziehende Wolken (darf fehlen).
@export var clouds: CloudLayer

var config: SkyConfig

var _sun: DirectionalLight3D
var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _base_sun_energy: float = 1.0
var _base_ambient_energy: float = 1.0
var _rain: GPUParticles3D
# Räumliche Wolken, nur bei Profilen mit cloud_steps > 0.
var _cloud_volume: CloudVolume
var _timer: float = 0.0
var _flash: float = 0.0
var _next_flash: float = 6.0
# Sättigung und Kontrast nach dem Renderer-Ausgleich (RendererCompensation).
var _base_saturation: float = 1.0
var _base_contrast: float = 1.0
# So stark deckt der Nebel den Himmel, wenn kein FogZone in der Nähe ist.
var _base_sky_fog: float = 1.0
# Nässe von Boden und Wasser: 0 = trocken, 1 = nass. Steigt bei Regen, sinkt danach langsam.
var _wetness: float = 0.0


func _ready() -> void:
	config = load(CONFIG_PATH) as SkyConfig
	_sun = world.sun
	_environment = world.get_environment()
	# Sonnen- und Umgebungslicht nach dem Renderer-Ausgleich (RendererCompensation) als Grundwert merken.
	_base_sun_energy = _sun.light_energy / maxf(config.sun_energy_noon, 0.01)
	_base_ambient_energy = _environment.ambient_light_energy
	if _environment.sky != null and _environment.sky.sky_material is ProceduralSkyMaterial:
		_environment.sky = _environment.sky.duplicate()
		_sky_material = _environment.sky.sky_material.duplicate() as ProceduralSkyMaterial
		_environment.sky.sky_material = _sky_material
	if _environment.adjustment_enabled:
		_base_saturation = _environment.adjustment_saturation
		_base_contrast = _environment.adjustment_contrast
	_environment.adjustment_enabled = true
	_base_sky_fog = _environment.fog_sky_affect
	_rain = _create_rain()
	add_child(_rain)
	WorldPosition.follow(self)
	update_now()
	settle_wetness()


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(_by: Vector3) -> void:
	EffectParticles.refill(_rain)


func _process(delta: float) -> void:
	_update_lightning(delta)
	_update_wetness(delta)
	_timer += delta
	if _timer >= 1.0 / UPDATES_PER_SECOND:
		_timer = 0.0
		update_now()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and _rain.emitting:
		_rain.global_position = camera.global_position + Vector3(0, 12, 0)
		if _timer == 0.0:
			_rain.visible = not StoryInstances.is_instance_position(camera.global_position) and not _is_under_roof(camera)


## Nässe sofort passend zum Wetter setzen, ohne langsames Nasswerden (Start, Zeitsprung, Bildertour).
func settle_wetness() -> void:
	_set_wetness(_wanted_wetness())


func _update_wetness(delta: float) -> void:
	var wanted: float = _wanted_wetness()
	if not is_equal_approx(wanted, _wetness):
		_set_wetness(move_toward(_wetness, wanted, delta / (config.soak_seconds if wanted > _wetness else config.dry_seconds)))


func _wanted_wetness() -> float:
	var weather: WeatherData = clock.shown_weather()
	return clampf(weather.rain * 1.4, 0.0, 1.0) if weather != null else 0.0


func _set_wetness(value: float) -> void:
	_wetness = value
	RenderingServer.global_shader_parameter_set(&"wetness", value)
	# Spiegelungen am Boden kosten viel und zeigen sich nur in Pfützen: bei trockenem Boden aus.
	_environment.ssr_enabled = value > 0.05 and Graphics.current_profile().wet_gloss > 0.0


## Sofort alles nach Uhrzeit und Wetter einstellen (z. B. nach einem Zeitsprung).
func update_now() -> void:
	var hour: float = clock.shown_hour()
	var weather: WeatherData = clock.shown_weather()
	var cloudiness: float = weather.cloudiness if weather != null else 0.0
	var light_factor: float = weather.light_factor if weather != null else 1.0
	var profile: GraphicsProfile = Graphics.current_profile()
	var day_amount: float = _day_amount(hour)  # 1 = voller Tag, 0 = Nacht
	var dusk_amount: float = _dusk_amount(hour)

	_place_sun(hour, light_factor)
	_sun.light_energy *= profile.sun_factor

	if _sky_material != null:
		var brightness: float = config.sky_top_day.get_luminance()
		var day_top: Color = config.sky_top_day.lerp(Color(brightness, brightness, brightness), profile.sky_grey)
		var top: Color = config.sky_top_night.lerp(day_top, day_amount)
		var horizon: Color = config.sky_horizon_night.lerp(config.sky_horizon_day, day_amount)
		top = top.lerp(config.sky_top_dusk, dusk_amount)
		horizon = horizon.lerp(config.sky_horizon_dusk, dusk_amount)
		var grey: Color = config.sky_cloud_grey * lerpf(0.25, 1.0, day_amount)
		_sky_material.sky_top_color = top.lerp(grey, cloudiness)
		_sky_material.sky_horizon_color = horizon.lerp(grey, cloudiness * 0.8)
		_sky_material.ground_horizon_color = _sky_material.sky_horizon_color

	_environment.ambient_light_energy = _base_ambient_energy \
		* lerpf(config.night_ambient_factor, 1.0, day_amount) * lerpf(1.0, 0.8, cloudiness) * profile.ambient_factor
	var fog_factor: float = weather.fog_factor if weather != null else 1.0
	var local_fog: float = _local_fog()
	_environment.fog_density = profile.fog_density * fog_factor + local_fog
	_environment.fog_sky_affect = lerpf(_base_sky_fog, 0.92, clampf(local_fog / 0.02, 0.0, 1.0))
	_environment.fog_light_color = Color(0.8, 0.8, 0.8).lerp(Color(0.12, 0.14, 0.2), 1.0 - day_amount)

	var saturation: float = lerpf(lerpf(config.night_saturation, config.day_saturation, day_amount), config.dusk_saturation, dusk_amount)
	var contrast: float = lerpf(lerpf(config.night_contrast, config.day_contrast, day_amount), config.dusk_contrast, dusk_amount)
	_environment.adjustment_saturation = _base_saturation * profile.saturation_factor * (saturation - config.overcast_fade * cloudiness)
	_environment.adjustment_contrast = _base_contrast * contrast

	if panorama != null and _sky_material != null:
		panorama.update_look(_sky_material.sky_horizon_color, day_amount * lerpf(1.0, 0.75, cloudiness), _environment.fog_density)

	var light: Color = NIGHT_LIGHT.lerp(Color.WHITE, day_amount) * lerpf(1.0, 0.72, cloudiness)
	RenderingServer.global_shader_parameter_set(&"daylight", light)
	if clouds != null and _sky_material != null:
		var glow: Color = light.lerp(config.sky_horizon_dusk, dusk_amount * 0.6 * (1.0 - cloudiness * 0.7))
		clouds.update_look(glow, _sky_material.sky_horizon_color, lerpf(FAIR_WEATHER_CLOUDS, 1.0, cloudiness))
	_update_cloud_volume(light, dusk_amount, cloudiness)

	var rain: float = weather.rain if weather != null else 0.0
	_rain.emitting = rain > 0.0
	_rain.amount_ratio = clampf(rain, 0.05, 1.0)


# Räumliche Wolken anlegen, einstellen oder ausblenden – je nach Grafikprofil. Ohne sie gelten die gemalten Wolken.
func _update_cloud_volume(light: Color, dusk_amount: float, cloudiness: float) -> void:
	var steps: int = Graphics.current_profile().cloud_steps
	var wanted: bool = steps > 0 and _sky_material != null and DisplayServer.get_name() != "headless"
	if wanted and _cloud_volume == null:
		_cloud_volume = CloudVolume.new()
		_cloud_volume.name = "CloudVolume"
		add_child(_cloud_volume)
	if clouds != null:
		clouds.visible = not wanted
	if _cloud_volume == null:
		return
	_cloud_volume.visible = wanted
	if wanted:
		var glow: Color = light.lerp(config.sun_color_low, dusk_amount * 0.8 * (1.0 - cloudiness * 0.7))
		_cloud_volume.set_steps(steps)
		_cloud_volume.update_look(_sun.global_basis.z, glow, _sky_material.sky_top_color.lerp(Color.WHITE * light, 0.35),
			_sky_material.sky_horizon_color, lerpf(FAIR_WEATHER_CLOUDS, 1.0, cloudiness))


# Nebel an diesem Ort (FogZone, z. B. im Nebeltal).
func _local_fog() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var result: float = 0.0
	if camera != null:
		for zone: FogZone in get_tree().get_nodes_in_group(FogZone.GROUP):
			result = maxf(result, zone.density_at(camera.global_position))
	return result


# Sonne am Tag, Mond in der Nacht: dieselbe DirectionalLight3D, andere Richtung und Farbe.
func _place_sun(hour: float, light_factor: float) -> void:
	var sunrise: float = clock.config.sunrise_hour
	var sunset: float = clock.config.sunset_hour
	var elevation: float
	var progress: float
	if clock.is_shown_daytime():
		progress = (hour - sunrise) / (sunset - sunrise)
		elevation = sin(progress * PI) * config.max_sun_elevation
		_sun.light_color = config.sun_color_low.lerp(config.sun_color_noon, clampf(elevation / 25.0, 0.0, 1.0))
		_sun.light_energy = _base_sun_energy * config.sun_energy_noon * light_factor \
			* clampf(elevation / 8.0, 0.15, 1.0) + _flash
	else:
		var night_length: float = 24.0 - (sunset - sunrise)
		progress = fposmod(hour - sunset, 24.0) / night_length
		elevation = sin(progress * PI) * config.max_moon_elevation
		_sun.light_color = config.moon_color
		_sun.light_energy = config.moon_energy * lerpf(1.0, 0.5, 1.0 - light_factor) + _flash
	var azimuth: float = lerpf(config.sunrise_azimuth, config.sunset_azimuth, progress)
	_sun.rotation_degrees = Vector3(-maxf(elevation, 3.0), azimuth, 0.0)


# 1 am Tag, 0 in der Nacht, weicher Übergang rund um Auf- und Untergang.
func _day_amount(hour: float) -> float:
	var half: float = config.twilight_hours * 0.5
	var sunrise: float = clock.config.sunrise_hour
	var sunset: float = clock.config.sunset_hour
	if hour < sunrise - half or hour > sunset + half:
		return 0.0
	if hour < sunrise + half:
		return smoothstep(sunrise - half, sunrise + half, hour)
	if hour > sunset - half:
		return 1.0 - smoothstep(sunset - half, sunset + half, hour)
	return 1.0


# 1 genau bei Auf- und Untergang (Morgen- und Abendrot), sonst 0.
func _dusk_amount(hour: float) -> float:
	var half: float = config.twilight_hours
	var near: float = minf(absf(hour - clock.config.sunrise_hour), absf(hour - clock.config.sunset_hour))
	return clampf(1.0 - near / half, 0.0, 1.0)


func _update_lightning(delta: float) -> void:
	var weather: WeatherData = clock.shown_weather()
	_flash = maxf(_flash - delta * 12.0, 0.0)
	if weather == null or not weather.lightning:
		return
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = randf_range(5.0, 18.0)
		_flash = 2.5
		Sounds.play_later(&"thunder", randf_range(0.8, 3.5))


# Unter einem Dach (auch einem Zelt oder Baumhaus) regnet es nicht.
func _is_under_roof(camera: Camera3D) -> bool:
	var from: Vector3 = camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * ROOF_SEARCH, WORLD_LAYER)
	return not camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# Regen: gemalte Tropfen, die über der Kamera fallen.
func _create_rain() -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "Rain"
	particles.amount = config.rain_drops
	particles.lifetime = 1.2
	particles.emitting = false
	particles.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 45, 60))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(14, 1, 14)
	process.direction = Vector3(0.08, -1, 0)
	process.spread = 2.0
	process.initial_velocity_min = 18.0
	process.initial_velocity_max = 22.0
	process.gravity = Vector3(0, -9.8, 0)
	particles.process_material = process
	var drop := QuadMesh.new()
	drop.size = Vector2(0.035, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = RAIN_PICTURE
	material.albedo_color = Color(0.9, 0.95, 1.0, 0.5)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	drop.material = material
	particles.draw_pass_1 = drop
	return particles
