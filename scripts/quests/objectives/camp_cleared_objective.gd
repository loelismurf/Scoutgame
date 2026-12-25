# Zieltyp «camp_cleared»: Im eigenen Lager stehen keine Lagerbauten mehr. Wer nichts gebaut hat, ist sofort fertig.
class_name CampClearedObjective
extends QuestObjective


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.CAMP_BUILDS_CHANGED:
		return 1 if event.amount == 0 else 0
	return progress


func get_status(state: PlayerState) -> String:
	return tr("noch %d") % state.camp.builds.size()


func get_type_name() -> String:
	return "camp_cleared"
