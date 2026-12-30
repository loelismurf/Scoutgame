# Zieltyp «count»: etwas so oft tun, wie es der Zähler im Pfadi-Pass misst, z. B. 1000 Meter gehen («walked_m»), drei Gesten
# («emotes_sent») oder zweimal am Feuer kochen («crafted_at:feuerstelle»). Es zählt erst ab jetzt, nicht, was man früher getan hat.
# Alle Zähler: documentation/gameplay/abzeichen.md. Nicht geeignet sind Zähler, die jede Sache nur einmal zählen («people_met»):
# Wer schon alle kennt, käme nicht weiter (geprüft in tests/unit/test_step_quests.gd).
class_name CountObjective
extends QuestObjective

## Name des Zählers.
@export var counter: String = ""
@export_range(1, 100000) var amount: int = 1


func get_required_amount() -> int:
	return amount


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type != QuestEvent.COUNTED or event.target_id != counter:
		return progress
	return mini(progress + event.amount, amount)


func get_type_name() -> String:
	return "count"
