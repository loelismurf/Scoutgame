# Rucksack-Logik: Plätze mit gestapelten Gegenständen. Reine Logik ohne Grafik – deshalb gut testbar
# (tests/unit/test_inventory.gd).
#
# Regeln:
# - Ein Platz enthält eine Gegenstandsart, höchstens ItemData.max_stack Stück.
# - add() und remove() sind «ganz oder gar nicht»: Passt nicht alles hinein, ändert sich nichts.
#   So kann nie ein halber Tausch oder ein halbes Rezept entstehen.
# - Gespeichert werden nur IDs und Zahlen (siehe Persistenzmodell), nie Anzeigenamen.
#
# Wer darf das Inventar ändern? Nur der Server (scripts/multiplayer/server.gd). Die UI liest nur.
class_name Inventory
extends RefCounted

## Wird nach jeder Änderung gesendet.
signal changed
## Etwas passte nicht mehr hinein (add_or_overflow). Der Server legt es in die Truhe.
signal overflowed(item_id: String, amount: int)

# Jeder Platz ist entweder leer ({}) oder {"id": "holz", "count": 12}.
var _slots: Array[Dictionary] = []


func _init(slot_count: int) -> void:
	_slots.resize(slot_count)
	for i: int in slot_count:
		_slots[i] = {}


func get_slot_count() -> int:
	return _slots.size()


## Kopie aller Plätze (für die Anzeige). Änderungen an der Kopie wirken nicht zurück.
func get_slots() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for slot: Dictionary in _slots:
		copy.append(slot.duplicate())
	return copy


## Wie viele Stück dieser Art sind im Rucksack?
func count(item_id: String) -> int:
	var total: int = 0
	for slot: Dictionary in _slots:
		if slot.get("id") == item_id:  # ohne Ersatzwert: Sonst zählte ein leerer Platz bei der Frage nach «»
			total += slot["count"] as int
	return total


## Die beste Ausführung dieses Werkzeugs im Rucksack (null = keine dabei).
func best_tool(kind: ItemData) -> ItemData:
	var best: ItemData = null
	for slot: Dictionary in _slots:
		var item: ItemData = GameData.get_item(slot["id"]) if not slot.is_empty() else null
		if item != null and item.is_kind_of(kind) and (best == null or item.level() > best.level()):
			best = item
	return best


func has(item_id: String, amount: int) -> bool:
	return count(item_id) >= amount


## Wie viele Stück dieser Art passen noch hinein?
func get_free_space(item_id: String) -> int:
	var max_stack: int = _max_stack(item_id)
	if max_stack <= 0:
		return 0
	var space: int = 0
	for slot: Dictionary in _slots:
		if slot.is_empty():
			space += max_stack
		elif slot["id"] == item_id:
			space += max_stack - (slot["count"] as int)
	return space


func can_add(item_id: String, amount: int) -> bool:
	return amount > 0 and get_free_space(item_id) >= amount


## Legt Gegenstände hinein. Gibt false zurück (und ändert nichts), wenn nicht alles passt.
func add(item_id: String, amount: int) -> bool:
	if not can_add(item_id, amount):
		return false
	var max_stack: int = _max_stack(item_id)
	var remaining: int = amount
	# Zuerst angefangene Stapel auffüllen, dann leere Plätze benutzen.
	for slot: Dictionary in _slots:
		if remaining > 0 and slot.get("id", "") == item_id:
			var fits: int = mini(max_stack - (slot["count"] as int), remaining)
			slot["count"] = (slot["count"] as int) + fits
			remaining -= fits
	for slot: Dictionary in _slots:
		if remaining > 0 and slot.is_empty():
			var fits: int = mini(max_stack, remaining)
			slot["id"] = item_id
			slot["count"] = fits
			remaining -= fits
	changed.emit()
	return true


## Legt hinein, was Platz hat, und meldet den Rest mit «overflowed». Für alles, was nicht verloren gehen darf.
func add_or_overflow(item_id: String, amount: int) -> void:
	var fits: int = mini(amount, get_free_space(item_id))
	if fits > 0:
		add(item_id, fits)
	if fits < amount:
		overflowed.emit(item_id, amount - fits)


## Legt alles hinein und macht dafür notfalls neue Plätze auf (Truhe: Belohnungen gehen nie verloren).
func add_always(item_id: String, amount: int) -> void:
	var max_stack: int = _max_stack(item_id)
	if amount <= 0 or max_stack <= 0:
		return
	while get_free_space(item_id) < amount:
		_slots.append({})
	add(item_id, amount)


## Ist gar nichts drin?
func is_empty() -> bool:
	return _slots.all(func(slot: Dictionary) -> bool: return slot.is_empty())


## Inhalt nach Gegenstand: ID → Anzahl, in der Reihenfolge der Plätze (für Listen).
func get_totals() -> Dictionary[String, int]:
	var totals: Dictionary[String, int] = {}
	for slot: Dictionary in _slots:
		if not slot.is_empty():
			totals[slot["id"]] = int(totals.get(slot["id"], 0)) + int(slot["count"])
	return totals


## Nimmt Gegenstände heraus. Gibt false zurück (und ändert nichts), wenn nicht genug da ist.
func remove(item_id: String, amount: int) -> bool:
	if amount <= 0 or not has(item_id, amount):
		return false
	var remaining: int = amount
	# Von hinten nehmen, damit vordere (volle) Stapel stehen bleiben.
	for i: int in range(_slots.size() - 1, -1, -1):
		var slot: Dictionary = _slots[i]
		if remaining > 0 and slot.get("id", "") == item_id:
			var taken: int = mini(slot["count"] as int, remaining)
			slot["count"] = (slot["count"] as int) - taken
			remaining -= taken
			if slot["count"] == 0:
				slot.clear()
	changed.emit()
	return true


## Passen alle diese Gegenstände (z. B. zurückgegebenes Material) zusammen hinein, nachdem «without» (z. B. Zutaten) weg ist?
## Probiert es mit einer Kopie aus: Zwei Arten brauchen zwei freie Plätze.
func can_add_all(amounts: Array[ItemAmount], without: Array[ItemAmount] = []) -> bool:
	var trial := Inventory.new(get_slot_count())
	trial.load_from_dict(to_dict())
	for entry: ItemAmount in without:
		if not trial.remove(entry.item.id, entry.amount):
			return false
	for entry: ItemAmount in amounts:
		if not trial.add(entry.item.id, entry.amount):
			return false
	return true


## Sind alle diese Gegenstände (z. B. Zutaten, Baukosten) vorhanden?
func has_all(amounts: Array[ItemAmount]) -> bool:
	for entry: ItemAmount in amounts:
		if not has(entry.item.id, entry.amount):
			return false
	return true


## Für den Spielstand: nur IDs und Zahlen, z. B. {"slots": [{"id": "holz", "count": 12}, {}, …]}.
func to_dict() -> Dictionary:
	return {"slots": get_slots()}


## Wie to_dict, aber ohne leere Plätze (Truhe: 200 meist leere Plätze sollen nicht jedes Mal mit).
func to_compact_dict() -> Dictionary:
	return {"slots": get_slots().filter(func(slot: Dictionary) -> bool: return not slot.is_empty())}


## Stellt den Rucksack aus einem gespeicherten Stand wieder her (ersetzt den bisherigen Inhalt).
## Unbekannte Gegenstands-IDs bleiben erhalten, damit nichts verloren geht (Persistenzmodell 2).
func load_from_dict(data: Dictionary) -> void:
	var saved: Array = data.get("slots", [])
	var slot_count: int = maxi(_slots.size(), saved.size())
	_slots.clear()
	_slots.resize(slot_count)
	for i: int in slot_count:
		_slots[i] = {}
		if i < saved.size() and saved[i] is Dictionary and (saved[i] as Dictionary).has("id"):
			var slot: Dictionary = saved[i]
			if int(slot.get("count", 0)) > 0:
				_slots[i] = {"id": String(slot["id"]), "count": int(slot["count"])}
	changed.emit()


func _max_stack(item_id: String) -> int:
	var item: ItemData = GameData.get_item(item_id)
	return item.max_stack if item != null else 0
