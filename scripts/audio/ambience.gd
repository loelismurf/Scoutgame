# Klänge der Umgebung rund um die Kamera: Wind, Vögel, Grillen, Käuzchen, Regen, Bach, Seeufer und die Stille unter Wasser.
# Vom EffectLayer angelegt, reine Darstellung. Werte: data/balancing/ambience.tres.
#
# Dauergeräusche (BEDS) laufen als Schleife und werden weich lauter und leiser. Bach und See klingen vom nächsten Ufer her.
class_name Ambience
extends Node3D

const CONFIG: AmbienceConfig = preload("res://data/balancing/ambience.tres")
const BEDS: Array[StringName] = [&"wind", &"crickets", &"rain", &"underwater"]
const SHORES: Array[StringName] = [&"stream", &"lake"]
const CHECK_SECONDS: float = 0.5
## So schnell werden die Dauergeräusche lauter und leiser (Anteil pro Sekunde).
const FADE_SPEED: float = 0.5
const QUIET: float = 0.01
const LAKE_DIRECTIONS: int = 12
const BIRD_HEIGHT: float = 5.0

var world: GameWorld
var clock: WorldClock

# Dauergeräusch → gewünschte und jetzige Lautstärke (0–1)
var _wanted: Dictionary[StringName, float] = {}
var _level: Dictionary[StringName, float] = {}
var _players: Dictionary[StringName, Node] = {}
var _check_timer: float = 0.0
var _bird_timer: float = 3.0
var _owl_timer: float = 12.0


func _ready() -> void:
	for id: StringName in BEDS + SHORES:
		var sound: SoundData = Sounds.find(id)
		var player: Node = AudioStreamPlayer3D.new() if id in SHORES else AudioStreamPlayer.new()
		player.name = String(id).capitalize()
		player.set(&"stream", sound.streams[0])
		if player is AudioStreamPlayer3D:
			Sounds.prepare(player as AudioStreamPlayer3D, sound)
		else:
			player.set(&"bus", sound.bus)
		add_child(player)
		_players[id] = player
		_wanted[id] = 0.0
		_level[id] = 0.0


func _exit_tree() -> void:
	Sounds.set_underwater(false)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or world == null or clock == null:
		return
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_SECONDS
		listen(camera.global_position)
	for id: StringName in _players:
		_fade(id, delta)
	_call_animals(camera.global_position, delta)


## Was hört man an diesem Ort? Setzt die gewünschte Lautstärke aller Dauergeräusche.
func listen(here: Vector3) -> void:
	for id: StringName in _wanted:
		_wanted[id] = 0.0
	var is_indoors: bool = StoryInstances.is_instance_position(here)
	var is_underwater: bool = not is_indoors and here.y < world.streamer.sampler.lake_level_at(here.x, here.z)
	Sounds.set_underwater(is_underwater)
	if is_indoors:
		return
	if is_underwater:
		_wanted[&"underwater"] = 1.0
		return
	var weather: WeatherData = clock.shown_weather()
	var rain: float = weather.rain if weather != null else 0.0
	var height_share: float = clampf(here.y / CONFIG.windy_height, 0.0, 1.0)
	_wanted[&"wind"] = clampf(lerpf(CONFIG.wind_in_valley, 1.0, height_share) + rain * CONFIG.wind_in_storm, 0.0, 1.0)
	_wanted[&"rain"] = rain
	if not clock.is_shown_daytime() and rain <= 0.0:
		_wanted[&"crickets"] = CONFIG.crickets * (1.0 - height_share)
	_hear_water(here)


## Gewünschte Lautstärke eines Dauergeräuschs, 0–1 (für Tests).
func wanted_level(id: StringName) -> float:
	return _wanted.get(id, 0.0)


func _hear_water(here: Vector3) -> void:
	var stream: Vector2 = world.streamer.sampler.nearest_stream(here.x, here.z)
	if stream.is_finite() and stream.distance_to(Vector2(here.x, here.z)) < CONFIG.water_search_distance:
		_wanted[&"stream"] = 1.0
		(_players[&"stream"] as Node3D).global_position = world.streamer.ground_position(Vector3(stream.x, 0.0, stream.y), 0.3)
	var lake: Vector3 = _nearest_lake(here)
	if lake.is_finite():
		_wanted[&"lake"] = 1.0
		(_players[&"lake"] as Node3D).global_position = lake


# Sucht rundum in drei Entfernungen nach offenem Wasser.
func _nearest_lake(here: Vector3) -> Vector3:
	for share: float in [0.0, 0.3, 0.65, 1.0]:
		for step: int in LAKE_DIRECTIONS if share > 0.0 else 1:
			var offset: Vector2 = Vector2.from_angle(TAU * step / LAKE_DIRECTIONS) * share * CONFIG.water_search_distance
			var spot: Vector2 = Vector2(here.x, here.z) + offset
			var level: float = world.streamer.sampler.lake_level_at(spot.x, spot.y)
			if level > -INF and world.streamer.height_at(spot.x, spot.y) < level:
				return Vector3(spot.x, level, spot.y)
	return Vector3.INF


func _fade(id: StringName, delta: float) -> void:
	_level[id] = move_toward(_level[id], _wanted[id], FADE_SPEED * delta)
	var player: Node = _players[id]
	var is_playing: bool = player.get(&"playing")
	if _level[id] > QUIET:
		player.set(&"volume_db", Sounds.find(id).volume_db + linear_to_db(_level[id]))
		if not is_playing:
			player.call(&"play")
	elif is_playing:
		player.call(&"stop")


# Einzelne Rufe: am Tag Vögel, in der Nacht im Wald ein Käuzchen.
func _call_animals(here: Vector3, delta: float) -> void:
	_bird_timer -= delta
	_owl_timer -= delta
	if _wanted[&"wind"] <= 0.0 or _wanted[&"rain"] > 0.5:  # in Räumen, unter Wasser oder bei starkem Regen
		return
	var in_forest: bool = world.streamer.sampler.is_forest(here.x, here.z)
	if _bird_timer <= 0.0 and clock.is_shown_daytime():
		_bird_timer = randf_range(CONFIG.bird_pause.x, CONFIG.bird_pause.y) * (1.0 if in_forest else CONFIG.open_land_pause_factor)
		if minf(absf(clock.shown_hour() - clock.config.sunrise_hour), absf(clock.shown_hour() - clock.config.sunset_hour)) < 1.5:
			_bird_timer /= CONFIG.dawn_factor
		Sounds.play_at(_choose(CONFIG.forest_birds if in_forest else CONFIG.open_land_birds), _spot_around(here))
	if _owl_timer <= 0.0 and in_forest and not clock.is_shown_daytime():
		_owl_timer = randf_range(CONFIG.owl_pause.x, CONFIG.owl_pause.y)
		Sounds.play_at(&"owl", _spot_around(here))


func _choose(birds: Dictionary[StringName, float]) -> StringName:
	var total: float = 0.0
	for weight: float in birds.values():
		total += weight
	var ticket: float = randf() * total
	for bird: StringName in birds:
		ticket -= birds[bird]
		if ticket <= 0.0:
			return bird
	return birds.keys()[0]


func _spot_around(here: Vector3) -> Vector3:
	var distance: float = randf_range(CONFIG.bird_distance.x, CONFIG.bird_distance.y)
	return here + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * distance + Vector3.UP * randf_range(1.0, BIRD_HEIGHT)
