# Quest-Ziel «Berühre diese Dinge in der richtigen Reihenfolge» (Rätsel in der Ruine Hohenfels). Der Server zählt mit:
# Stimmt ein Stein, geht es weiter, sonst beginnt man von vorn. Der Hinweis steht in der Welt, nicht im Tagebuch.
class_name SequenceObjective
extends QuestObjective

## Die Kennungen (TaskSpot.interaction_id) in der richtigen Reihenfolge.
@export var interaction_ids: Array[String] = []
## Meldungen bei einem richtigen und bei einem falschen Griff.
@export var right_text: String = "Der Stein rastet ein."
@export var wrong_text: String = "Alles springt zurück. Von vorn!"


func get_required_amount() -> int:
	return interaction_ids.size()


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type != QuestEvent.OBJECT_INTERACTED or event.target_id not in interaction_ids:
		return progress
	if event.target_id == interaction_ids[progress]:
		return progress + 1
	if progress > 0 and event.target_id == interaction_ids[progress - 1]:
		return progress  # zweimal derselbe Stein: nichts passiert
	return 1 if event.target_id == interaction_ids[0] else 0


func get_progress_notice(before: int, after: int) -> String:
	return TranslationServer.translate(right_text if after > before else wrong_text)


func get_type_name() -> String:
	return "sequence"
