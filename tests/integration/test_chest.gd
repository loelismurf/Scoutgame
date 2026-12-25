# Persönliche Truhe: einlagern, herausnehmen, und nichts geht verloren, wenn der Rucksack voll ist.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _player: Player
var _state: PlayerState


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	_state = Server.get_state(ME)
	_empty(_state.inventory)
	_empty(_state.chest)
	await _stand_at("TruheHeim")


func _empty(inventory: Inventory) -> void:
	var totals: Dictionary[String, int] = inventory.get_totals()
	for item_id: String in totals:
		inventory.remove(item_id, totals[item_id])


func _stand_at(chest_name: String) -> void:
	var chest := _main.get_node("World/Interactables/" + chest_name) as Node3D
	_player.global_position = chest.global_position + chest.global_basis.z * 1.3 + Vector3.UP * 0.1
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(5)


func _fill_backpack() -> void:
	_state.inventory.add("stein", _state.inventory.get_free_space("stein"))


func test_both_chests_open_and_show_the_same() -> void:
	_state.chest.add("holz", 5)
	for chest_name: String in ["TruheHeim", "TruheDorf"]:
		await _stand_at(chest_name)
		var chest: Node = _main.get_node("World/Interactables/" + chest_name)
		var interactor := _player.find_child("Interactor", true, false) as Interactor
		assert_eq(interactor.current_target, chest.get_node("Interactable"), "%s ist erreichbar" % chest_name)
		(chest.get_node("Interactable") as Interactable).interact(_player)
		var hud := _main.get_node("HUD") as Hud
		assert_true(hud.get_open_panel() is ChestPanel)
		assert_not_null(hud.get_open_panel().find_child("holz", true, false), "Holz steht in der Liste")
		hud.close_panel()


func test_deposit_and_withdraw() -> void:
	_state.inventory.add("holz", 120)
	Client.chest("deposit", "holz", 100)
	assert_eq([_state.inventory.count("holz"), _state.chest.count("holz")], [20, 100])
	Client.chest("deposit_same")
	assert_eq([_state.inventory.count("holz"), _state.chest.count("holz")], [0, 120])
	Client.chest("withdraw", "holz", 30)
	assert_eq([_state.inventory.count("holz"), _state.chest.count("holz")], [30, 90])


func test_wrong_requests_change_nothing() -> void:
	_state.inventory.add("holz", 5)
	_state.chest.add("seil", 5)
	for request: Array in [["deposit", "holz", 6], ["deposit", "holz", -5], ["deposit", "holz", 0], ["withdraw", "seil", 6],
			["withdraw", "seil", -1], ["withdraw", "unbekannt", 1], ["unsinn", "holz", 1]]:
		Client.chest(request[0], request[1], request[2])
	_player.global_position += Vector3(30, 0, 0)
	Client.chest("deposit", "holz", 5)
	Client.chest("withdraw", "seil", 5)
	assert_eq([_state.inventory.count("holz"), _state.inventory.count("seil")], [5, 0])
	assert_eq([_state.chest.count("holz"), _state.chest.count("seil")], [0, 5])


func test_withdraw_takes_what_fits() -> void:
	_fill_backpack()
	_state.chest.add("holz", 10)
	Client.chest("withdraw", "holz", 10)
	assert_eq(_state.chest.count("holz"), 10, "Kein Platz: alles bleibt in der Truhe")
	_state.inventory.remove("stein", GameData.get_item("stein").max_stack)
	Client.chest("withdraw", "holz", 10)
	assert_eq(_state.inventory.count("holz"), 10)


func test_quest_reward_lands_in_the_chest() -> void:
	_fill_backpack()
	Server._grant_rewards(ME, GameData.get_quest("main_2_3"))
	assert_eq(_state.inventory.count("kompass"), 0)
	assert_eq(_state.chest.count("kompass"), 1)


func test_story_item_lands_in_the_chest() -> void:
	_fill_backpack()
	var objective := InteractObjective.new()
	objective.grant_item = GameData.get_item("lagerbuch")
	objective.on_completed(_state.inventory)
	assert_eq(_state.chest.count("lagerbuch"), 1)


func test_full_chest_still_keeps_rewards_and_is_saved() -> void:
	_fill_backpack()
	_state.chest.add("stein", _state.chest.get_free_space("stein"))
	_state.inventory.add_or_overflow("holz", 7)
	assert_eq(_state.chest.count("holz"), 7)
	var copy := PlayerState.new(99, GameData.rules.backpack_slots)
	copy.load_from_dict(JSON.parse_string(JSON.stringify(_state.to_dict())))
	assert_eq(copy.chest.get_totals(), _state.chest.get_totals())


func test_old_save_without_chest() -> void:
	var data: Dictionary = _state.to_dict()
	data.erase("chest")
	var copy := PlayerState.new(99, GameData.rules.backpack_slots)
	copy.load_from_dict(data)
	assert_true(copy.chest.is_empty())
	assert_eq(copy.chest.get_slot_count(), GameData.rules.chest_slots)
