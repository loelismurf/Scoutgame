# Ein Kurs am Übungsposten (Erste Hilfe, Übermitteln, Draussen sein). Dateien: data/lessons/*.tres, geschrieben von
# tools/data/make_lessons.py. Man löst die Schritte der Reihe nach und darf beliebig oft probieren; am Schluss prüft der
# Server alle Antworten (Server.request_lesson).
class_name LessonData
extends Resource

## Vorsilbe für Zähler und Quest-Ziele: «lesson:eh_notfall».
const PREFIX: String = "lesson:"
## Zähler «bestandene Kurse eines Themas», z. B. «lessons_erste_hilfe».
const TOPIC_COUNTER: String = "lessons_"
## Zähler «Prüfung bestanden» für Kurse mit Karte: «exam:ue_morsen».
const EXAM_PREFIX: String = "exam:"
## Themen: Kennung → Titel auf dem Posten.
const TOPICS: Dictionary[StringName, String] = {
	&"erste_hilfe": "Erste Hilfe", &"uebermitteln": "Übermitteln", &"draussen": "Draussen sein"}

@export var id: String = ""
@export var topic: String = ""
@export var display_name: String = ""
## Platz in der Liste des Themas (1 = zuoberst).
@export var order_index: int = 1
## Worum es geht (steht über dem ersten Schritt).
@export_multiline var intro: String = ""
@export var steps: Array[LessonStep] = []
## Karte zum Ansehen und Drucken, z. B. «morsebaum» (PrintSheet.SHEETS). Leer = keine. Kurse mit Karte haben
## einen Übungs- und einen Prüfungsmodus.
@export var sheet: String = ""
@export var reward_xp: int = 30
@export var reward_skills: Array[String] = []


## Sind alle Antworten richtig?
func is_solved_by(answers: PackedStringArray) -> bool:
	if answers.size() != steps.size():
		return false
	for index: int in steps.size():
		if not steps[index].is_right(answers[index]):
			return false
	return true


## Alle richtigen Antworten (für Tests).
func right_answers() -> PackedStringArray:
	var result := PackedStringArray()
	for step: LessonStep in steps:
		result.append(step.right_answer())
	return result
