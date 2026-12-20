# Bestimmt das Wetter eines Spieltags: gewichteter Zufall, aber fest aus Tagesnummer und Welt-Seed.
# So berechnen Server und Mitspieler dasselbe Wetter, ohne es zu übertragen.
class_name WeatherTable
extends RefCounted

const WEATHER_DIR: String = "res://data/weather/"


static func all() -> Array[WeatherData]:
	var result: Array[WeatherData] = []
	for path: String in GameData.list_resource_files(WEATHER_DIR):
		result.append(load(path) as WeatherData)
	result.sort_custom(func(a: WeatherData, b: WeatherData) -> bool: return a.id < b.id)
	return result


## Wetter für einen Tag. Gleiche Eingaben → gleiches Wetter.
static func for_day(day: int, seed_value: int, weathers: Array[WeatherData]) -> WeatherData:
	if weathers.is_empty():
		return null
	var total: float = 0.0
	for weather: WeatherData in weathers:
		total += maxf(weather.weight, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, day])
	var pick: float = rng.randf() * total
	for weather: WeatherData in weathers:
		pick -= maxf(weather.weight, 0.0)
		if pick <= 0.0:
			return weather
	return weathers.back()
