# Ein Job (Konzept 4 «Arbeit und Jobs», 8.6). Dateien: data/jobs/*.tres.
#
# Eine Schicht ist eine wiederholbare Quest (Kategorie «job», QuestData.repeatable) mit Arbeitsschritten.
# Statt reward_batzen gibt es Lohn nach Job-Stufe: Wer öfter hilft, steigt auf und verdient etwas mehr.
class_name JobData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Die Schicht (Quest der Kategorie «job»).
@export var shift_quest: QuestData
## Ab so vielen erledigten Schichten gilt die nächste Stufe (erste Zahl = 0 für Stufe 1).
@export var level_thresholds: Array[int] = []
## Lohn in Batzen pro Stufe (gleich lang wie level_thresholds).
@export var wages: Array[int] = []
## Name jeder Stufe, z. B. «Aushilfe», «Bäckerlehrling».
@export var level_names: Array[String] = []
## Geöffnet von … bis (Spielzeit in Stunden, 0–24). Gleiche Werte = immer offen.
@export_range(0, 24) var open_from_hour: int = 0
@export_range(0, 24) var open_to_hour: int = 0


## Stufe (ab 1) nach so vielen erledigten Schichten.
func level_for(shifts_done: int) -> int:
	var level: int = 1
	for index: int in level_thresholds.size():
		if shifts_done >= level_thresholds[index]:
			level = index + 1
	return level


func wage_for(shifts_done: int) -> int:
	return wages[mini(level_for(shifts_done), wages.size()) - 1] if not wages.is_empty() else 0


func level_name(level: int) -> String:
	return level_names[clampi(level - 1, 0, level_names.size() - 1)] if not level_names.is_empty() else ""


## Ist zu dieser Spielstunde geöffnet?
func is_open_at(hour: float) -> bool:
	if open_from_hour == open_to_hour:
		return true
	if open_from_hour < open_to_hour:
		return hour >= open_from_hour and hour < open_to_hour
	return hour >= open_from_hour or hour < open_to_hour  # über Mitternacht
