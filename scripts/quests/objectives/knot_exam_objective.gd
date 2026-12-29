# Zieltyp «knot_exam»: Einer Figur zeigen, dass man die Knoten kann. Beim Ansprechen wünscht sich die Figur einen der
# Knoten, und man knüpft ihn ohne Tipp. Ein falscher Griff: zuerst nochmals an der Knotentafel üben, dann wieder zeigen.
#
# Fortschritt: MUST_PRACTISE (−1) = zuerst üben, 0 = darf zeigen, 1 = geschafft.
class_name KnotExamObjective
extends QuestObjective

const MUST_PRACTISE: int = -1

## Bei welcher Figur (NpcData.id).
@export var npc_id: String = ""
## Aus diesen Knoten wählt die Figur einen aus (KnotData.id).
@export var knot_ids: Array[String] = []
## Was die Figur sagt, wenn der Knoten nicht gehalten hat und man zuerst üben muss.
@export_multiline var practice_text: String = ""


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	match event.type:
		QuestEvent.KNOT_SHOWN when event.target_id in knot_ids and progress >= 0:
			return 1 if event.amount > 0 else MUST_PRACTISE
		QuestEvent.MINIGAME_DONE when event.target_id.trim_prefix("knot:") in knot_ids:
			return maxi(progress, 0)
	return progress


func involves(id: String) -> bool:
	return id == npc_id


func get_status(state: PlayerState) -> String:
	return TranslationServer.translate("zuerst an der Knotentafel üben") if _progress_in(state) < 0 else ""


## Muss der Spieler zuerst wieder üben?
func needs_practice(state: PlayerState) -> bool:
	return _progress_in(state) < 0


func get_type_name() -> String:
	return "knot_exam"


# Das Ziel selbst kennt den Fortschritt nicht, er steht im Tagebuch des Spielers.
func _progress_in(state: PlayerState) -> int:
	for quest_id: String in state.quest_log.get_active_ids():
		if state.quest_log.get_current_objective(quest_id) == self:
			return state.quest_log.get_progress(quest_id)
	return 0
