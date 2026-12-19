# Zieltyp «collect»: Eine Menge eines Gegenstands im Rucksack haben (z. B. «5 Holz»).
# Die Gegenstände bleiben im Rucksack – wer sie abgeben soll, nimmt danach ein «deliver»-Ziel.
class_name CollectObjective
extends QuestObjective

@export var item: ItemData
@export_range(1, 999) var amount: int = 1


func get_required_amount() -> int:
	return amount


func update_progress(_progress: int, _event: QuestEvent, inventory: Inventory) -> int:
	# Bei jedem Ereignis neu zählen – so stimmt die Anzeige auch, wenn man etwas weggibt.
	return mini(inventory.count(item.id), amount)


func get_type_name() -> String:
	return "collect"
