# Hufschlag: Geräusch, Staub und Spritzer in dem Moment, in dem die Hufe aufsetzen. Der Takt folgt der Gangart:
# Schritt vier Schläge, Trab zwei, Galopp drei, Renngalopp vier.
class_name HoofEffects
extends Node

## Stellen in der Bewegung (0–1), an denen Hufe aufsetzen (tools/blender/lib/animal_moves.py).
const BEATS: Dictionary[StringName, Array] = {
	&"walk": [0.0, 0.25, 0.5, 0.75], &"trot": [0.0, 0.5], &"canter": [0.0, 0.3, 0.6], &"run": [0.0, 0.12, 0.42, 0.54]}
const DUSTY_SPEED: float = 6.0
const LOUD_SPEED: float = 8.0
const QUIET_DB: float = -8.0
const ON_GROUND: float = 0.35

var horse: HorseVisual
var _last_phase: float = 0.0


func observe(here: Vector3, speed: float) -> void:
	var beats: Array = BEATS.get(horse.get_current(), [])
	var phase: float = horse.phase()
	var before: float = _last_phase
	_last_phase = phase
	if speed < 0.3 or absf(phase - before) > 0.6 and phase > before:
		return
	for beat: float in beats:
		if (before < beat and phase >= beat) if phase >= before else (beat > before or beat <= phase):
			_strike(here, speed)
			return


func _strike(here: Vector3, speed: float) -> void:
	var effects: EffectLayer = EffectLayer.of(self)
	if effects == null or not effects.is_near(here):
		return
	var loudness: float = lerpf(QUIET_DB, 0.0, clampf(speed / LOUD_SPEED, 0.0, 1.0))
	if effects.world.water_depth_at(here) > 0.03:
		var top := Vector3(here.x, effects.world.streamer.sampler.lake_level_at(here.x, here.z), here.z)
		effects.burst(EffectLayer.SPLASH, top, 0.9)
		Sounds.play_at(&"step_water", here, loudness)
		return
	var on_top: bool = here.y - effects.world.streamer.height_at(here.x, here.z) > ON_GROUND
	var hard: bool = on_top or effects.world.streamer.sampler.is_hard_path(here.x, here.z)
	Sounds.play_at(&"hoof_hard" if hard else &"hoof_soft", here, loudness)
	var weather: WeatherData = effects.clock.shown_weather() if effects.clock != null else null
	if speed > DUSTY_SPEED and not on_top and (weather == null or weather.rain <= 0.0) and not effects.world.streamer.sampler.is_forest(here.x, here.z):
		effects.burst(EffectLayer.DUST, here, 0.8)
