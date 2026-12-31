# Tests für die Rucksack-Logik (scripts/inventory/inventory.gd).
# Benutzt echte Gegenstände aus data/items/ (holz: max. 99 pro Platz).
extends GutTest

var _inventory: Inventory


func before_each() -> void:
	_inventory = Inventory.new(3)


func test_starts_empty() -> void:
	assert_eq(_inventory.count("holz"), 0)
	assert_eq(_inventory.get_slot_count(), 3)


func test_add_and_count() -> void:
	assert_true(_inventory.add("holz", 5))
	assert_eq(_inventory.count("holz"), 5)


func test_stacks_fill_before_new_slot() -> void:
	_inventory.add("holz", 5)
	_inventory.add("holz", 5)
	var used: int = _inventory.get_slots().filter(func(s: Dictionary) -> bool: return not s.is_empty()).size()
	assert_eq(used, 1, "10 Holz liegen auf einem Platz")


func test_large_amount_spreads_over_slots() -> void:
	assert_true(_inventory.add("holz", 150))
	var slots: Array[Dictionary] = _inventory.get_slots()
	assert_eq(slots[0]["count"], 99)
	assert_eq(slots[1]["count"], 51)


func test_add_is_all_or_nothing() -> void:
	_inventory.add("stein", 99)
	_inventory.add("fasern", 99)
	# Ein Platz frei = 99 Holz passen, 100 nicht.
	assert_false(_inventory.add("holz", 100), "zu viel wird abgelehnt")
	assert_eq(_inventory.count("holz"), 0, "und nichts wurde hineingelegt")
	assert_true(_inventory.add("holz", 99))


func test_can_add_all_counts_the_places_together() -> void:
	_inventory.add("stein", 99)
	_inventory.add("fasern", 99)
	assert_true(_inventory.can_add_all([_amount("holz", 6)]))
	assert_false(_inventory.can_add_all([_amount("holz", 6), _amount("bretter", 2)]), "zwei Arten, aber nur ein freier Platz")
	assert_true(_inventory.can_add_all([_amount("holz", 6), _amount("bretter", 2)], [_amount("stein", 99)]), "die Steine gehen dafür weg")
	assert_eq(_inventory.get_totals(), {"stein": 99, "fasern": 99} as Dictionary[String, int], "Nachsehen ändert nichts")


func _amount(item_id: String, count: int) -> ItemAmount:
	var entry := ItemAmount.new()
	entry.item = GameData.get_item(item_id)
	entry.amount = count
	return entry


func test_unknown_item_is_rejected() -> void:
	assert_false(_inventory.add("gibt_es_nicht", 1))
	assert_eq(_inventory.count(""), 0, "leere Plätze zählen nicht")
	assert_false(_inventory.remove("", 1))


func test_zero_or_negative_amount_is_rejected() -> void:
	assert_false(_inventory.add("holz", 0))
	assert_false(_inventory.add("holz", -3))
	assert_false(_inventory.remove("holz", -1))


func test_remove() -> void:
	_inventory.add("holz", 10)
	assert_true(_inventory.remove("holz", 4))
	assert_eq(_inventory.count("holz"), 6)


func test_remove_is_all_or_nothing() -> void:
	_inventory.add("holz", 3)
	assert_false(_inventory.remove("holz", 4))
	assert_eq(_inventory.count("holz"), 3)


func test_remove_everything_frees_slot() -> void:
	_inventory.add("holz", 3)
	_inventory.remove("holz", 3)
	assert_true(_inventory.get_slots()[0].is_empty())


func test_changed_signal() -> void:
	watch_signals(_inventory)
	_inventory.add("holz", 1)
	assert_signal_emitted(_inventory, "changed")


func test_get_slots_returns_copy() -> void:
	_inventory.add("holz", 1)
	var slots: Array[Dictionary] = _inventory.get_slots()
	slots[0]["count"] = 500
	assert_eq(_inventory.count("holz"), 1, "Änderungen an der Kopie wirken nicht zurück")
