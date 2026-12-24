# Spielzeit (Konzept 3.3): Ein Spieltag dauert 48 Echtminuten, eine Woche hat 7 Spieltage.
# Datei: data/balancing/time.tres.
class_name TimeConfig
extends Resource

## Echtminuten pro Spieltag (24 Spielstunden).
@export var real_minutes_per_day: float = 0.0
## Uhrzeit beim allerersten Start (Spielstunde).
@export_range(0.0, 24.0, 0.25) var start_hour: float = 0.0
## Namen der Wochentage, beginnend mit Montag.
@export var weekday_names: Array[String] = []
## Sonnenaufgang und -untergang (Spielstunde) – für Licht und Himmel.
@export_range(0.0, 24.0, 0.25) var sunrise_hour: float = 0.0
@export_range(0.0, 24.0, 0.25) var sunset_hour: float = 0.0
## Tageszeiten für die Anzeige: Beginn (Spielstunde, aufsteigend) und das Bild dazu. Vor der ersten gilt die letzte.
@export var phase_hours: Array[float] = []
@export var phase_icons: Array[Texture2D] = []
## Startwert für das Wetter-Würfeln (gleicher Wert = gleiche Wetterfolge).
@export var weather_seed: int = 0
## Alle so viele Sekunden schickt der Server die Uhrzeit an die Mitspieler (gegen Abweichungen).
@export var sync_interval_seconds: float = 0.0


## Bild der Tageszeit zu einer Uhrzeit (null = keins eingetragen).
func phase_icon(hour: float) -> Texture2D:
	if phase_icons.is_empty():
		return null
	var index: int = -1  # −1 = letztes Bild (Nacht, vor dem Morgen)
	for i: int in mini(phase_hours.size(), phase_icons.size()):
		if hour >= phase_hours[i]:
			index = i
	return phase_icons[index]
