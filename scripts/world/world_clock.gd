# Die Spieluhr: Uhrzeit, Wochentag und Wetter der Welt (Technik 9.x: «WorldClock», Server bestimmt).
#
# - Der Server zählt die Spielminuten hoch und schickt sie regelmässig an die Mitspieler; die zählen
#   dazwischen selbst weiter. Gespeichert wird die Uhrzeit mit der Welt (SaveSession) – ist das Spiel aus,
#   steht die Uhr (nichts passiert offline).
# - Das Wetter eines Tages folgt aus der Tagesnummer (WeatherTable): alle sehen dasselbe Wetter, ohne dass
#   es extra übertragen werden muss.
class_name WorldClock
extends Node

const GROUP: StringName = &"world_clock"
const CONFIG_PATH: String = "res://data/balancing/time.tres"
const MINUTES_PER_DAY: float = 1440.0

## Die Uhrzeit hat einen neuen Tag erreicht.
signal day_changed(day: int)
## Das Wetter hat gewechselt (neuer Tag oder erzwungen).
signal weather_changed(weather: WeatherData)

var config: TimeConfig
## Spielminuten seit Tag 0, 00:00 (Tag 0 ist ein Montag).
var total_minutes: float = 0.0
## Nur für Tests und Bildertour: Uhr anhalten.
var paused: bool = false

## Nur für Tests und Bildertour: dieses Wetter statt des berechneten.
var forced_weather: WeatherData = null

## Nur fürs Bild auf diesem Computer: So viele Stunden weiter sieht die Welt aus (Szenen der Geschichte, StoryNight), und dieses
## Wetter herrscht dort. Alles, was zählt (Tagespläne, Läden, Aufgaben), rechnet mit hour() und weather().
var scene_offset: float = 0.0
var scene_weather: WeatherData = null

var _sync_timer: float = 0.0
var _weathers: Array[WeatherData] = []


func _ready() -> void:
	add_to_group(GROUP)
	config = load(CONFIG_PATH) as TimeConfig
	total_minutes = config.start_hour * 60.0
	_weathers = WeatherTable.all()


func _process(delta: float) -> void:
	if paused:
		return
	var day_before: int = day()
	total_minutes += delta * MINUTES_PER_DAY / (config.real_minutes_per_day * 60.0)
	if day() != day_before:
		day_changed.emit(day())
		weather_changed.emit(weather())
	if Network.is_online() and Network.is_server():
		_sync_timer += delta
		if _sync_timer >= config.sync_interval_seconds:
			_sync_timer = 0.0
			_receive_time.rpc(total_minutes)


## Spielstunde als Kommazahl (0 … 24), z. B. 13.5 = 13:30.
func hour() -> float:
	return fmod(total_minutes, MINUTES_PER_DAY) / 60.0


## Spielstunde, wie man sie gerade sieht: für Himmel, Licht, Geräusche und die Anzeige der Uhr.
func shown_hour() -> float:
	return fposmod(hour() + scene_offset, 24.0)


## Ist es im Bild gerade Tag?
func is_shown_daytime() -> bool:
	return shown_hour() >= config.sunrise_hour and shown_hour() < config.sunset_hour


## Wetter, wie man es gerade sieht.
func shown_weather() -> WeatherData:
	return scene_weather if scene_weather != null else weather()


## Laufende Nummer des Spieltags (0, 1, 2 …).
func day() -> int:
	return floori(total_minutes / MINUTES_PER_DAY)


## Wochentag 0 = Montag … 6 = Sonntag.
func weekday() -> int:
	return day() % 7


func weekday_name() -> String:
	return config.weekday_names[weekday()] if weekday() < config.weekday_names.size() else ""


## Wetter des laufenden Spieltags.
func weather() -> WeatherData:
	if forced_weather != null:
		return forced_weather
	return weather_of_day(day())


## Wetter eines beliebigen Spieltags (z. B. gestern, für Tagespläne über Mitternacht).
func weather_of_day(day_number: int) -> WeatherData:
	if forced_weather != null:
		return forced_weather
	return WeatherTable.for_day(day_number, config.weather_seed, _weathers)


## Wie viele Echtsekunden eine Spielminute dauert (48 Echtminuten pro Tag → 2 Sekunden).
func real_seconds_per_game_minute() -> float:
	return config.real_minutes_per_day * 60.0 / MINUTES_PER_DAY


## Nur für Tests und Bildertour: ein bestimmtes Wetter erzwingen (null = wieder normal).
func force_weather(weather_id: String) -> void:
	forced_weather = null
	for candidate: WeatherData in _weathers:
		if candidate.id == weather_id:
			forced_weather = candidate
	weather_changed.emit(weather())


## Ist gerade Tag (zwischen Sonnenaufgang und -untergang)?
func is_daytime() -> bool:
	return hour() >= config.sunrise_hour and hour() < config.sunset_hour


## Uhrzeit setzen (Laden, Tests). Nur der Server ändert die Uhr; Mitspieler erhalten sie per RPC.
func set_time(day_number: int, hour_value: float) -> void:
	total_minutes = day_number * MINUTES_PER_DAY + hour_value * 60.0


## Kurzer Text für die Anzeige, z. B. «Mittwoch 14:05».
func describe() -> String:
	var minutes: int = floori(shown_hour() * 60.0)
	var text: String = tr("%s %02d:%02d") % [weekday_name(), minutes / 60, minutes % 60]
	var current: WeatherData = shown_weather()
	return text + ("  ·  " + current.display_name if current != null else "")


## Server: Uhrzeit sofort an einen neuen Mitspieler schicken.
func send_time_to(peer_id: int) -> void:
	_receive_time.rpc_id(peer_id, total_minutes)


## Mitspieler bekommen beim Beitreten und regelmässig die Uhrzeit vom Server.
@rpc("authority", "call_remote", "reliable")
func _receive_time(minutes: float) -> void:
	total_minutes = minutes
