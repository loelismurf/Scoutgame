# Zieltyp «signature»: Unterschriften für den Pfadi-Pass holen (E-157). Wer eine Wissensfrage abnimmt, steht in data/knowledge/.
# Was schon unterschrieben ist, zählt sofort. Die Fragen müssen zu einem Abzeichen gehören, das man in diesem Moment verdienen kann,
# sonst stellt sie niemand (PassExam).
class_name SignatureObjective
extends QuestObjective

## Diese Wissensfragen (KnowledgeData.id).
@export var question_ids: Array[String] = []


func get_required_amount() -> int:
	return question_ids.size()


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.progression == null:
		return progress
	return question_ids.size() - missing(event.progression).size()


## Diese Fragen fehlen noch.
func missing(progression: Progression) -> Array[String]:
	return question_ids.filter(func(id: String) -> bool: return progression.get_stat(BadgeTask.KNOWLEDGE_PREFIX + id) == 0)


## Bei diesen Figuren fehlt noch eine Unterschrift (NpcData.id).
func open_examiners(progression: Progression) -> Array[String]:
	var result: Array[String] = []
	for id: String in missing(progression):
		var npc_id: String = GameData.get_knowledge(id).examiner
		if npc_id not in result:
			result.append(npc_id)
	return result


func get_status(state: PlayerState) -> String:
	var names: PackedStringArray = []
	for npc_id: String in open_examiners(state.progression):
		names.append(TranslationServer.translate(GameData.get_npc(npc_id).display_name))
	return "" if names.is_empty() else TranslationServer.translate("noch bei: %s") % ", ".join(names)


func involves(npc_id: String) -> bool:
	return question_ids.any(func(id: String) -> bool: return GameData.get_knowledge(id).examiner == npc_id)


func get_type_name() -> String:
	return "signature"
