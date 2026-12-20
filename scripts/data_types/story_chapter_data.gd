# Ein Kapitel der Hauptgeschichte (Konzept 3.4). Dateien: data/story/kapitel_*.tres.
# Die Hauptaufgaben eines Kapitels sind Quests der Kategorie «main» mit auto_start: Sie beginnen von selbst,
# sobald die vorige erledigt ist. Ist die letzte erledigt, gilt das Kapitel als abgeschlossen.
class_name StoryChapterData
extends Resource

## Nummer (1, 2, 3 …). Auch die ID: «kapitel_<nummer>».
@export var number: int = 0
@export var id: String = ""
@export var title: String = ""
@export_multiline var summary: String = ""
## Die Hauptaufgaben dieses Kapitels in der Reihenfolge der Geschichte (Quest-IDs).
@export var quest_ids: Array[String] = []
## Text, der beim Abschluss erscheint.
@export_multiline var completion_text: String = ""
