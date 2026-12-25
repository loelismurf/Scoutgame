# Eine Aufgabe auf dem Weg zu einem Abzeichen, z. B. «Am Feuer kochen 3/5». Teil von BadgeData.tasks.
#
# Eine Aufgabe ist erfüllt, wenn der Zähler «stat» mindestens «amount» erreicht (Liste der Zähler:
# documentation/gameplay/abzeichen.md). Zähler «wissen:<id>» gehören zu einer Wissensfrage aus data/knowledge/.
class_name BadgeTask
extends Resource

const KNOWLEDGE_PREFIX: String = "wissen:"

@export var text: String = ""
@export var stat: String = ""
@export var amount: int = 1


## ID der Wissensfrage (leer, wenn die Aufgabe keine ist).
func question_id() -> String:
	return stat.trim_prefix(KNOWLEDGE_PREFIX) if stat.begins_with(KNOWLEDGE_PREFIX) else ""
