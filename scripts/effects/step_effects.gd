# Was die Schritte einer Figur auslösen: Schuhspuren im weichen Boden, Staub auf trockenen Wegen und beim Landen,
# Spritzer im Wasser, Ringe beim Schwimmen, Luftblasen beim Tauchen und das Geräusch dazu. Wird vom FigureAnimator angelegt und gilt darum für alle Figuren.
class_name StepEffects
extends Node

const TELEPORT_DISTANCE: float = 2.0
## Höher über dem Boden steht die Figur auf etwas anderem (Haus, Brücke, Turm).
const ON_GROUND: float = 0.35
const BOOT_SIZE: float = 0.34
const FOOT_SIDE: float = 0.11
## Tiefer im Wasser schwimmt oder taucht die Figur (Meter).
const WADING_DEPTH: float = 1.2
const SWIMMING_DEPTH: float = 1.6
## So oft steigen beim Tauchen Luftblasen auf (Sekunden), und wo der Mund der liegenden Figur ist.
const BUBBLE_SECONDS: float = 1.5
const MOUTH_FORWARD: float = 0.45
const MOUTH_HEIGHT: float = 0.55
## So schnell muss sie fallen (m/s), damit es beim Landen staubt.
const HARD_LANDING: float = 4.0
## Ab diesem Tempo (m/s) staubt es bei jedem Schritt.
const DUSTY_SPEED: float = 4.5
## Beim Rennen (m/s) sind die Schritte voll zu hören, beim Gehen so viel leiser (dB).
const LOUD_SPEED: float = 5.0
const QUIET_STEP_DB: float = -9.0

## Figur, deren Bewegung zählt.
var figure: Node3D
## Weg von einem Fuss zum anderen (Meter).
var step_length: float = 0.95

var _last_position: Vector3
var _walked: float = 0.0
var _is_left: bool = false
var _fall_speed: float = 0.0
var _bubble_timer: float = 0.0


func _ready() -> void:
	_last_position = figure.global_position
	WorldPosition.follow(self)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_last_position = WorldPosition.shifted(_last_position, by)


func _physics_process(delta: float) -> void:
	var here: Vector3 = figure.global_position
	var moved: Vector3 = here - _last_position
	_last_position = here
	if moved.length() > TELEPORT_DISTANCE or not figure.is_visible_in_tree():
		_walked = 0.0
		_fall_speed = 0.0
		return
	var speed: Vector2 = Vector2(moved.x, moved.z) / delta
	_land(here, -moved.y / delta)
	_breathe_out(here, delta)
	_walked += speed.length() * delta
	if _walked >= step_length:
		_walked = 0.0
		_step(here, Vector3(moved.x, 0.0, moved.z).normalized(), speed.length())


# Unter Wasser steigen alle paar Atemzüge Blasen auf.
func _breathe_out(here: Vector3, delta: float) -> void:
	_bubble_timer -= delta
	if _bubble_timer > 0.0:
		return
	_bubble_timer = BUBBLE_SECONDS
	var effects: EffectLayer = EffectLayer.of(self)
	if effects != null and effects.is_near(here) and effects.world.water_depth_at(here) > SWIMMING_DEPTH:
		effects.burst(EffectLayer.BUBBLES, here - figure.global_basis.z * MOUTH_FORWARD + Vector3.UP * MOUTH_HEIGHT)
		Sounds.play_at(&"bubbles", here)


func _land(here: Vector3, falling: float) -> void:
	if falling > HARD_LANDING:
		_fall_speed = falling
	elif _fall_speed > 0.0 and falling < 1.0:
		_fall_speed = 0.0
		var effects: EffectLayer = EffectLayer.of(self)
		if effects != null:
			var in_water: bool = effects.world.water_depth_at(here) > 0.03
			effects.burst(EffectLayer.SPLASH if in_water else EffectLayer.DUST, _water_top(effects, here) if in_water else here, 1.0)
			Sounds.play_at(&"splash" if in_water else _step_sound(effects, here), here, 0.0 if in_water else 3.0)


func _step(here: Vector3, forward: Vector3, speed: float) -> void:
	var effects: EffectLayer = EffectLayer.of(self)
	if effects == null or not effects.is_near(here):
		return
	var depth: float = effects.world.water_depth_at(here)
	Sounds.play_at(_step_sound(effects, here, depth), here, lerpf(QUIET_STEP_DB, 0.0, clampf(speed / LOUD_SPEED, 0.0, 1.0)))
	if depth > 0.03:
		if depth < WADING_DEPTH:
			effects.burst(EffectLayer.SPLASH, _water_top(effects, here), 0.7)
		elif depth < SWIMMING_DEPTH:
			effects.burst(EffectLayer.SPLASH, _water_top(effects, here) + forward * 0.5, 0.5)
		if depth < SWIMMING_DEPTH:
			effects.add_ring(_water_top(effects, here), 1.1 if depth < WADING_DEPTH else 1.7, 1.2)
		return
	var sampler: TerrainSampler = effects.world.streamer.sampler
	var ground: float = effects.world.streamer.height_at(here.x, here.z)
	if absf(here.y - ground) > ON_GROUND or not sampler.is_soft_ground(here.x, here.z, ground):
		return
	_is_left = not _is_left
	var side: Vector3 = forward.cross(Vector3.UP) * FOOT_SIDE * (-1.0 if _is_left else 1.0)
	effects.add_track(here + side, forward, BOOT_SIZE, EffectLayer.Track.BOOT_LEFT if _is_left else EffectLayer.Track.BOOT_RIGHT)
	var weather: WeatherData = effects.clock.shown_weather()
	if speed > DUSTY_SPEED and (weather == null or weather.rain <= 0.0) and not sampler.is_forest(here.x, here.z):
		effects.burst(EffectLayer.DUST, here, 0.55)


# Worauf tritt die Figur? Wasser, Holzboden (alles über dem Gelände und in Räumen), Kies oder Gras.
func _step_sound(effects: EffectLayer, here: Vector3, depth: float = -INF) -> StringName:
	if depth > 0.03:
		return &"step_water" if depth < WADING_DEPTH else &"swim"
	if StoryInstances.is_instance_position(here) or here.y - effects.world.streamer.height_at(here.x, here.z) > ON_GROUND:
		return &"step_wood"
	return &"step_gravel" if effects.world.streamer.sampler.is_hard_path(here.x, here.z) else &"step_grass"


func _water_top(effects: EffectLayer, here: Vector3) -> Vector3:
	return Vector3(here.x, effects.world.streamer.sampler.lake_level_at(here.x, here.z), here.z)
