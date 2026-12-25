# Echtzeit für Regeln, die an Kalendertage gebunden sind (Gute-Tat-Brett: neuer Tag um 04:00,
# Wochenneustart Montag 04:00, Konzept 6.5 und 7.2). Tests verschieben die Zeit mit offset_seconds.
class_name ServerTime
extends RefCounted

## Ein neuer Tag beginnt um 04:00 Uhr (Ortszeit des Servers).
const DAY_START_HOUR: int = 4
## Nur für Tests: so viele Sekunden in die Zukunft verschieben.
static var offset_seconds: int = 0


## Sekunden seit 1970 (für Wartezeiten wie QuestData.cooldown_minutes).
static func now() -> int:
	return int(Time.get_unix_time_from_system()) + offset_seconds


## Laufende Nummer des Tages (seit 1970, Tageswechsel um 04:00 Ortszeit).
static func day_index() -> int:
	var local_seconds: int = int(Time.get_unix_time_from_system()) + offset_seconds \
		+ int(Time.get_time_zone_from_system().get("bias", 0)) * 60 - DAY_START_HOUR * 3600
	return floori(local_seconds / 86400.0)


## Laufende Nummer der Woche (Wechsel Montag 04:00). Der 1.1.1970 war ein Donnerstag.
static func week_index() -> int:
	return floori((day_index() + 3) / 7.0)
