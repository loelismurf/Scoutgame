# Das Gute-Tat-Brett EINES Spielers (Konzept 6.5). Teil von PlayerState, geändert nur vom Server.
#
# Regeln: Beim ersten Besuch hängen start_count Aufgaben. Pro neuem Tag (04:00) kommen per_day dazu,
# höchstens max_count. Nicht erledigte Aufgaben bleiben hängen – wer länger weg war, hat mehr Auswahl.
# Keine Serien, nichts verfällt. Die Aufgaben sind Quests der Kategorie «daily».
class_name GoodDeedBoard
extends RefCounted

signal changed

## Quest-IDs, die gerade am Brett hängen.
var offered: Array[String] = []
## Tag des letzten Auffüllens (-1 = noch nie).
var last_day: int = -1


## Füllt das Brett für den Tag «today» auf. pool = alle möglichen Aufgaben (QuestData, Kategorie daily),
## active_ids = Aufgaben, die der Spieler gerade macht (die hängen nicht doppelt). seed für den Zufall.
func refill(today: int, pool: Array[QuestData], active_ids: Array[String], config: GoodDeedConfig,
		seed_value: int) -> void:
	var to_add: int = 0
	if last_day < 0:
		to_add = config.start_count
	elif today > last_day:
		to_add = (today - last_day) * config.per_day
	if to_add <= 0:
		return
	last_day = today
	var candidates: Array[String] = []
	for quest: QuestData in pool:
		if quest.id not in offered and quest.id not in active_ids:
			candidates.append(quest.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	while to_add > 0 and offered.size() < config.max_count and not candidates.is_empty():
		offered.append(candidates.pop_at(rng.randi_range(0, candidates.size() - 1)))
		to_add -= 1
	changed.emit()


## Aufgabe vom Brett nehmen (angenommen). false, wenn sie nicht am Brett hängt.
func take(quest_id: String) -> bool:
	if quest_id not in offered:
		return false
	offered.erase(quest_id)
	changed.emit()
	return true


func to_dict() -> Dictionary:
	return {"offered": offered.duplicate(), "last_day": last_day}


func load_from_dict(data: Dictionary) -> void:
	offered.clear()
	for quest_id: Variant in data.get("offered", []):
		if GameData.get_quest(String(quest_id)) != null:
			offered.append(String(quest_id))
	last_day = int(data.get("last_day", -1))
	changed.emit()
