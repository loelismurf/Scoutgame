# Taschenlampe (E-129): ein- und ausschalten, in der Hand halten, ohne Lampe kein Licht.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/hand_lamp"

var _main: Node
var _player: Player


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(3)


func after_each() -> void:
	_main.free()
	Server.reset()
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _visual() -> Node3D:
	return _player.get_node("Visual")


func _held() -> HandItem:
	return HandItem.held_in(_visual().get_node("Model"), HandItem.RIGHT)


func _press_key() -> void:
	var event := InputEventAction.new()
	event.action = &"toggle_flashlight"
	event.pressed = true
	Input.parse_input_event(event)
	await wait_physics_frames(3)
	await wait_process_frames(3)  # die Figur nimmt die Lampe beim nächsten Bild in die Hand


func test_key_switches_the_lamp() -> void:
	await _press_key()
	assert_false(_player.has_light(), "ohne Lampe kein Licht")
	Server.get_state(_player.player_id).inventory.add("taschenlampe", 1)
	await _press_key()
	assert_true(_player.has_light() and HandLamp.is_on(_visual()))
	assert_eq(_held().item.id, "taschenlampe", "in der Hand")
	var lamp := _visual().get_node(NodePath(HandLamp.NODE_NAME)) as HandLamp
	assert_gt((-lamp.global_basis.z).dot(_player.get_facing_direction()), 0.9, "leuchtet nach vorn")
	assert_gt(lamp.global_position.y, _player.global_position.y + 0.8)
	await _press_key()
	assert_false(_player.has_light() or HandLamp.is_on(_visual()))
	assert_null(_held(), "wieder eingesteckt")


func test_lamp_points_ahead_while_walking() -> void:
	Server.get_state(_player.player_id).inventory.add("taschenlampe", 1)
	_player.toggle_lamp()
	(_visual().get_node("Animator") as FigureAnimator).update_animation(Vector3(0, 0, -4))
	for i: int in 8:
		await wait_physics_frames(4)
		var ahead: Vector3 = _held().thing.global_basis.y.normalized()
		assert_gt(ahead.dot(_player.get_facing_direction()), 0.8, "die Lampe zeigt nach vorn, auch wenn die Arme schwingen")


func test_selling_the_lamp_ends_the_light() -> void:
	var inventory: Inventory = Server.get_state(_player.player_id).inventory
	inventory.add("taschenlampe", 1)
	_player.toggle_lamp()
	inventory.remove("taschenlampe", 1)
	Client.inventory_changed.emit()
	assert_false(_player.has_light())


func test_lamp_is_sold_in_the_village() -> void:
	var item: ItemData = GameData.get_item("taschenlampe")
	assert_gt(item.buy_price, item.sell_price)
	assert_has((load("res://data/shops/dorfladen.tres") as ShopData).items_for_sale, item)
