# Eine Aufgabe auf dem Weg zu einem Abzeichen, z. B. «Am Feuer kochen 3/5». Teil von BadgeData.tasks.
#
# Eine Aufgabe ist erfüllt, wenn der Zähler «stat» (samt «also») mindestens «amount» erreicht (Liste der Zähler:
# documentation/gameplay/abzeichen.md). Zähler «wissen:<id>» gehören zu einer Wissensfrage aus data/knowledge/.
class_name BadgeTask
extends Resource

const KNOWLEDGE_PREFIX: String = "wissen:"

@export var text: String = ""
@export var stat: String = ""
@export var amount: int = 1
## Diese Zähler zählen dazu: So geht eine Aufgabe auf zwei Wegen, z. B. mit der Geschichte oder mit einer Etappen-Quest (E-167).
@export var also: Array[String] = []


## Wie viel ist getan? Kann mehr sein als «amount».
func count(progression: Progression) -> int:
	var result: int = progression.get_stat(stat)
	for key: String in also:
		result += progression.get_stat(key)
	return result


func is_done(progression: Progression) -> bool:
	return count(progression) >= amount


## ID der Wissensfrage (leer, wenn die Aufgabe keine ist).
func question_id() -> String:
	return stat.trim_prefix(KNOWLEDGE_PREFIX) if stat.begins_with(KNOWLEDGE_PREFIX) else ""
