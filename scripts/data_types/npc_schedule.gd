# Tagesplan einer Figur (Konzept 2 «NPC-Tagesabläufe»). Dateien: data/npc_schedules/*.tres,
# die Figur verweist darauf (NpcData.schedule).
#
# Regeln:
# - Es gilt der Eintrag mit der spätesten Uhrzeit, die schon erreicht ist. Vor dem ersten Eintrag des Tages
#   gilt noch der letzte von gestern.
# - Besondere Einträge (nur Mittwoch, nur bei Regen) stehen in der Liste NACH dem normalen Eintrag mit
#   derselben Uhrzeit – bei gleicher Uhrzeit gewinnt der spätere passende Eintrag.
# - Wo die Figur ist, folgt allein aus Spieluhr und Wetter. Alle Programme rechnen dasselbe aus – es muss
#   nichts übers Netz geschickt werden (wie beim Wetter).
class_name NpcSchedule
extends Resource

## Die Einträge, nach Uhrzeit geordnet.
@export var entries: Array[NpcScheduleEntry] = []
## Gehgeschwindigkeit in Metern pro Echtsekunde.
@export_range(0.3, 4.0, 0.1, "suffix:m/s") var walk_speed: float = 1.3


## Was die Figur jetzt tut: {"entry": aktueller Eintrag, "previous": Eintrag davor (woher sie kommt),
## "minutes": Spielminuten seit Beginn des Eintrags}. Leer, wenn der Plan keine Einträge hat.
## weekday 0 = Montag, hour = Spielstunde, weather_id = Wetter heute, yesterday_weather_id = Wetter gestern.
func state_at(weekday: int, hour: float, weather_id: String, yesterday_weather_id: String) -> Dictionary:
	var yesterday: int = (weekday + 6) % 7
	var entry: NpcScheduleEntry = _latest(weekday, weather_id, hour, true)
	var minutes: float = 0.0
	var previous: NpcScheduleEntry = null
	if entry != null:
		minutes = (hour - entry.from_hour) * 60.0
		previous = _latest(weekday, weather_id, entry.from_hour, false)
		if previous == null:
			previous = _latest(yesterday, yesterday_weather_id, 24.0, true)
	else:
		entry = _latest(yesterday, yesterday_weather_id, 24.0, true)
		if entry == null:
			return {}
		minutes = (hour + 24.0 - entry.from_hour) * 60.0
		previous = _latest(yesterday, yesterday_weather_id, entry.from_hour, false)
	return {"entry": entry, "previous": previous if previous != null else entry, "minutes": minutes}


# Der passende Eintrag mit der spätesten Uhrzeit bis «limit» (inclusive: bis und mit, sonst echt davor).
func _latest(weekday: int, weather_id: String, limit: float, inclusive: bool) -> NpcScheduleEntry:
	var best: NpcScheduleEntry = null
	for entry: NpcScheduleEntry in entries:
		if not entry.applies(weekday, weather_id):
			continue
		if entry.from_hour > limit or (not inclusive and entry.from_hour >= limit):
			continue
		if best == null or entry.from_hour >= best.from_hour:
			best = entry
	return best
