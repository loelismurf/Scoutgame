# Zählt, was Figuren unterwegs erleben – für die Aufgaben der Abzeichen. Läuft nur auf dem Server.
#
# Jede Sekunde schaut er auf die Position jeder Figur und sammelt Bruchteile («_open»). Alle flush_seconds
# kommen die ganzen Zahlen in die Zähler des Spielers. Zähler:
#   walked_m, swum_m, snow_m, ridden_m, canoe_m     Meter zu Fuss, im Wasser, im Schnee, auf dem Pferd, im Kanu
#   dived_s                                Sekunden unter Wasser
#   stars_min, rain_min, fire_night_min    Minuten unter klarem Nachthimmel, im Regen, nachts am Feuer
#   weathers_seen, animals_seen            verschiedene Wetter und Tierarten
class_name ActivityTracker
extends Node

const CONFIG_PATH: String = "res://data/balancing/activity.tres"
const FIRE_STATION: String = "feuerstelle"

var config: ActivityConfig
var _server: Node
var _check_timer: float = 0.0
var _flush_timer: float = 0.0
# Spieler → letzte Position
var _last_places: Dictionary[int, WorldPosition] = {}
# Spieler → {Zähler: angefangene Menge}
var _open: Dictionary[int, Dictionary] = {}


func _init(server: Node) -> void:
	_server = server
	name = "ActivityTracker"
	config = load(CONFIG_PATH) as ActivityConfig


func _process(delta: float) -> void:
	_check_timer += delta
	_flush_timer += delta
	if _check_timer >= config.check_seconds:
		for player_id: int in _server.get_player_ids():
			observe(player_id, _check_timer)
		_check_timer = 0.0
	if _flush_timer >= config.flush_seconds:
		_flush_timer = 0.0
		for player_id: int in _server.get_player_ids():
			flush(player_id)


## Spieler ist gegangen (vorher flush aufrufen, falls sein Stand noch gespeichert wird).
func forget(player_id: int) -> void:
	_last_places.erase(player_id)
	_open.erase(player_id)


func clear() -> void:
	_last_places.clear()
	_open.clear()


## Einen Zeitabschnitt eines Spielers auswerten (öffentlich für Tests).
func observe(player_id: int, seconds: float) -> void:
	var node: Node3D = _server.get_player_node(player_id)
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		_last_places.erase(player_id)
		return
	var place: Vector3 = node.global_position
	var world: GameWorld = GameWorld.of(node)
	if world == null or StoryInstances.is_instance_position(place):
		_last_places.erase(player_id)  # drinnen zählt nichts
		return
	_observe_movement(player_id, world, place, seconds)
	_observe_sky(player_id, seconds)
	_observe_animals(player_id, place)


func _observe_movement(player_id: int, world: GameWorld, place: Vector3, seconds: float) -> void:
	var here: WorldPosition = WorldPosition.of(place)
	var last: WorldPosition = _last_places.get(player_id, here)
	_last_places[player_id] = here
	var depth: float = world.water_depth_at(place)
	if depth >= config.dive_depth:
		_add(player_id, "dived_s", seconds)
	var distance: float = here.flat_distance_to(last)
	var riding_speed: float = _server.horses.speed_limit(player_id)
	if riding_speed > 0.0:
		if distance <= riding_speed * seconds * 1.5:
			_add(player_id, "ridden_m", distance)
		return
	var boat_speed: float = _server.boats.speed_limit(player_id)
	if boat_speed > 0.0:
		if distance <= boat_speed * seconds * 1.5:
			_add(player_id, "canoe_m", distance)
		return
	if distance > config.max_speed * seconds:
		return
	if depth >= config.swim_depth:
		_add(player_id, "swum_m", distance)
		return
	_add(player_id, "walked_m", distance)
	if place.y > world.streamer.world_data.snow_height:
		_add(player_id, "snow_m", distance)


func _observe_sky(player_id: int, seconds: float) -> void:
	var clock := get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock == null or clock.weather() == null:
		return
	var weather: WeatherData = clock.weather()
	if weather.rain > 0.0:
		_add(player_id, "rain_min", seconds / 60.0)
	if not clock.is_daytime():
		if weather.id in config.clear_weathers:
			_add(player_id, "stars_min", seconds / 60.0)
		if _server._is_near_station(player_id, FIRE_STATION):
			_add(player_id, "fire_night_min", seconds / 60.0)
	var key: String = "weather:" + weather.id
	if _server.get_state(player_id).progression.get_stat(key) == 0:
		_add(player_id, key, seconds / config.weather_seconds)
		if float(_open[player_id][key]) >= 1.0:
			_open[player_id].erase(key)
			_server.count_first(player_id, key, "weathers_seen")


func _observe_animals(player_id: int, place: Vector3) -> void:
	for herd: AnimalHerd in get_tree().get_nodes_in_group(AnimalHerd.GROUP):
		if herd.data != null and herd.global_position.distance_to(place) <= herd.radius + config.animal_distance \
				and herd.is_their_time():
			_server.count_first(player_id, "animal:" + herd.data.id, "animals_seen")


## Die ganzen Zahlen in die Zähler schreiben; angefangene Meter und Minuten bleiben stehen.
func flush(player_id: int) -> void:
	var gained: Dictionary[String, int] = {}
	var open: Dictionary = _open.get(player_id, {})
	for key: String in open:
		var whole: int = floori(open[key])
		if whole > 0 and not key.begins_with("weather:"):
			open[key] -= whole
			gained[key] = whole
	_server.count_stats(player_id, gained)


func _add(player_id: int, key: String, amount: float) -> void:
	var open: Dictionary = _open.get_or_add(player_id, {})
	open[key] = float(open.get(key, 0.0)) + amount
