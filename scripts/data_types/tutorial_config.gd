# Übungsgelände: Solange die Ausbildung läuft, bleibt man im Tannental. Datei: data/balancing/tutorial.tres.
class_name TutorialConfig
extends Resource

## Diese Aufgaben gehören zur Ausbildung (Kapitel der Geschichte, Kennung).
@export var chapter_id: String = "kapitel_1"
## Ist diese Aufgabe erledigt, geht die Welt auf.
@export var end_quest: String = "main_1_6"
## Ab diesem Ziel dieser Aufgabe hat man die Karte gefunden; vorher lässt sie sich nicht öffnen (Hinweis: no_map_message).
@export var map_quest: String = "main_1_1"
@export var map_step: int = 4
@export var no_map_message: String = ""
## So weit von der Mitte darf man in der Ausbildung gehen (Meter in x und z). Das Tannental reicht bis 512.
@export_range(100.0, 512.0, 1.0, "suffix:m") var limit: float = 500.0
## Wer weiter draussen steht als limit + reach, wird nicht zurückgeholt (alte Spielstände).
@export_range(1.0, 100.0, 1.0, "suffix:m") var reach: float = 15.0
## Hier führen Strassen aus dem Tal: Absperrung und Tafel stehen, solange die Ausbildung läuft.
@export var gates: Array[Vector2] = []
@export var sign_text: String = ""
## Hinweis, wenn man an die Grenze kommt, und wie lange er danach schweigt.
@export_multiline var message: String = ""
@export_range(1.0, 60.0, 1.0, "suffix:s") var message_pause: float = 12.0


## Ist diese Person noch in der Ausbildung?
func holds(quest_log: QuestLog) -> bool:
	if quest_log.is_completed(end_quest):
		return false
	return get_quest_ids().any(func(quest_id: String) -> bool: return quest_log.is_active(quest_id))


## Hat diese Person die Karte schon gefunden?
func has_map(quest_log: QuestLog) -> bool:
	return quest_log.has_reached(map_quest, map_step)


## Die Start-Quests: alles, was man der Reihe nach zuerst macht. Das Tagebuch zeigt sie als Liste.
func get_quest_ids() -> Array[String]:
	for chapter: StoryChapterData in GameData.get_story_chapters():
		if chapter.id == chapter_id:
			return chapter.quest_ids
	return []
