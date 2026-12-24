# Quest-Ziel «Ein Bau des Tals ist fertig» (z. B. die Hängebrücke). Es zählt, dass der Bau steht – nicht, wer ihn gebaut hat:
# Wer später zur Geschichte kommt, geht einfach weiter.
class_name ProjectObjective
extends QuestObjective

@export var building: BuildingData


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.BUILDING_BUILT and event.target_id == building.id:
		return 1
	var site: BuildProject = Server.community_site(building.id)
	return 1 if site != null and site.is_done() else progress


func get_status(_state: PlayerState) -> String:
	var site: BuildProject = Server.community_site(building.id)
	if site == null or site.is_done():
		return ""
	var stage: int = int(site.get_project().get("stage", 0))
	return TranslationServer.translate("Etappe %d von %d: %s") % [stage + 1, building.stages.size(), building.stages[stage].display_name]


func get_type_name() -> String:
	return "project"
