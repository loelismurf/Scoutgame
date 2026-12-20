# Stunden-Fenster «von … bis» in Spielstunden (0–24), z. B. Öffnungszeiten eines Jobs oder Quests,
# die es nur nachts gibt. Gleiche Werte = ganzer Tag. Über Mitternacht geht auch (22 bis 6).
class_name HourRange
extends RefCounted


## Liegt die Spielstunde «hour» (z. B. 13.5 = 13:30) im Fenster von from_hour bis to_hour?
static func contains(from_hour: int, to_hour: int, hour: float) -> bool:
	if from_hour == to_hour:
		return true
	if from_hour < to_hour:
		return hour >= from_hour and hour < to_hour
	return hour >= from_hour or hour < to_hour  # über Mitternacht
