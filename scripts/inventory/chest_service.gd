# Server-Teil der persönlichen Truhe (Server.chests): einlagern, herausnehmen und Belohnungen, die nicht in den Rucksack passen.
#
# Jede Person hat genau eine Truhe (PlayerState.chest). Truhen stehen an mehreren Orten, darin liegt überall dasselbe.
# Den Inhalt sieht nur, wem er gehört. Grösse: data/balancing/rules.tres (chest_slots).
class_name ChestService
extends RefCounted

## Alles, was eine Truhe ist (PersonalChest und Truhen in Heimen).
const GROUP: StringName = &"personal_chests"

var _server: Node


func _init(server: Node) -> void:
	_server = server


## Bewahrt auf, was nicht mehr in den Rucksack passte (Belohnung, Fang, Fund einer Aufgabe). Hat immer Platz.
func keep(player_id: int, item_id: String, amount: int) -> void:
	_server.get_state(player_id).chest.add_always(item_id, amount)
	_server._notify(player_id, _tr("Rucksack voll: %d × %s liegt in deiner Truhe.") % [amount, _tr(GameData.get_item(item_id).display_name)])


## Aus dem Rucksack in die Truhe.
func request_deposit(player_id: int, item_id: String, amount: int) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if not _is_at_chest(player_id):
		return _server._fail(player_id, "Dafür musst du bei einer Truhe stehen.")
	if not state.inventory.has(item_id, amount) or amount <= 0:
		return _server._fail(player_id, "So viel hast du nicht dabei.")
	if not state.chest.can_add(item_id, amount):
		return _server._fail(player_id, "Deine Truhe ist voll.")
	state.inventory.remove(item_id, amount)
	state.chest.add(item_id, amount)
	return RequestResult.success()


## Aus der Truhe in den Rucksack. Passt nicht alles, kommt mit, was Platz hat.
func request_withdraw(player_id: int, item_id: String, amount: int) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if not _is_at_chest(player_id):
		return _server._fail(player_id, "Dafür musst du bei einer Truhe stehen.")
	if not state.chest.has(item_id, amount) or amount <= 0:
		return _server._fail(player_id, "So viel liegt nicht in der Truhe.")
	var carried: int = mini(amount, state.inventory.get_free_space(item_id))
	if carried <= 0:
		return _server._fail(player_id, "Dein Rucksack ist voll.")
	state.chest.remove(item_id, carried)
	state.inventory.add(item_id, carried)
	_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Alles einlagern, wovon schon etwas in der Truhe liegt (aufräumen mit einem Klick).
func request_deposit_same(player_id: int) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if not _is_at_chest(player_id):
		return _server._fail(player_id, "Dafür musst du bei einer Truhe stehen.")
	var stored: Dictionary[String, int] = state.chest.get_totals()
	var carried: Dictionary[String, int] = state.inventory.get_totals()
	for item_id: String in carried:
		var amount: int = mini(carried[item_id], state.chest.get_free_space(item_id))
		if stored.has(item_id) and amount > 0:
			state.inventory.remove(item_id, amount)
			state.chest.add(item_id, amount)
	return RequestResult.success()


func _is_at_chest(player_id: int) -> bool:
	return _server.get_state(player_id) != null and (_server._is_near_group(player_id, GROUP) or _server.horses.has_chest_near(player_id))


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
