# Kochen, Nähen und Backen: Feuerstelle anzünden und benutzen, Rezepte an der richtigen Station, Pilze und
# Kräuter aus der Landschaft. Alles läuft über den Server – genau so, wie es die Spielerfigur tut.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/crafting"
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const MUSHROOM_SEED: String = "41:"
const HERB_SEED: String = "42:"

var _main: Node
var _player: Player
var _inventory: Inventory


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.endless.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_inventory = Server.get_state(PLAYER_ID).inventory
	await wait_physics_frames(3)


func after_each() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()
	Server.endless.enabled = true
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _stand_at(node: Node3D) -> void:
	_player.restore_transform(node.global_position + Vector3(0, 0.3, 1.2), 0.0)
	await wait_physics_frames(3)


func _fill(recipe_id: String) -> void:
	for ingredient: ItemAmount in GameData.get_recipe(recipe_id).ingredients:
		_inventory.add(ingredient.item.id, ingredient.amount)


func test_fire_is_lit_first_and_then_used_for_cooking() -> void:
	var fire: Campfire = _main.get_node("World/Interactables/Feuerschale")
	fire.is_lit = false
	fire._apply_state()
	await _stand_at(fire)
	watch_signals(Events)
	fire._on_interactable_interacted(_player)
	assert_true(fire.is_lit, "zuerst brennt das Feuer")
	assert_signal_not_emitted(Events, "crafting_requested")
	fire._on_interactable_interacted(_player)
	assert_signal_emitted(Events, "crafting_requested", "danach kocht man")
	var panel: CraftingPanel = _main.find_children("*", "CraftingPanel", true, false)[0]
	assert_true(panel.visible, "das Kochfenster ist offen")
	(panel.find_child("SideAction", true, false) as Button).pressed.emit()
	assert_false(fire.is_lit, "aus dem Kochfenster lässt sich das Feuer löschen")
	assert_false(panel.visible)


func test_soup_is_cooked_at_the_fire_only() -> void:
	_fill("gemuesesuppe")
	_player.restore_transform(Vector3(30, 5, 60), 0.0)
	await wait_physics_frames(2)
	assert_false(Server.request_craft(PLAYER_ID, "gemuesesuppe").ok, "ohne Feuerstelle geht es nicht")
	await _stand_at(_main.get_node("World/Interactables/Feuerschale"))
	assert_true(Server.request_craft(PLAYER_ID, "gemuesesuppe").ok)
	assert_eq(_inventory.count("gemuesesuppe"), 1)
	assert_eq(_inventory.count("gemuese"), 0, "die Zutaten sind verbraucht")
	assert_true(Server.request_eat(PLAYER_ID, "gemuesesuppe").ok, "und sie lässt sich essen")


func test_wool_becomes_yarn_and_a_blanket_at_the_sewing_table() -> void:
	_inventory.add("wolle", 4)
	await _stand_at(_main.get_node("World/Interactables/Naehtisch"))
	assert_true(Server.request_craft(PLAYER_ID, "garn").ok)
	assert_true(Server.request_craft(PLAYER_ID, "wolldecke").ok)
	assert_eq(_inventory.count("wolldecke"), 1)
	assert_eq(_inventory.count("garn"), 1, "zwei gesponnen, eines verstrickt")


func test_mushrooms_and_herbs_grow_in_the_landscape() -> void:
	var world := _main.get_node("World") as GameWorld
	var field: HarvestField = world.get_node("Harvest")
	for entry: Array in [[MUSHROOM_SEED, Vector3(-60, 0, 0), "pilze"], [HERB_SEED, Vector3(60, 0, 60), "kraeuter"]]:
		world.streamer.ensure_loaded_at(entry[1])
		await wait_physics_frames(3)
		var spots: Array = field.spots_near(entry[1], 150.0).filter(
			func(spot: HarvestSpot) -> bool: return spot.id.begins_with(entry[0]))
		assert_gt(spots.size(), 2, "%s: im Umkreis von 150 m gibt es mehrere Stellen" % entry[2])
		if spots.is_empty():
			continue
		var spot: HarvestSpot = spots[0]
		_player.restore_transform(world.ground_position(spot.transform.origin + Vector3(0, 0, 0.8), 0.1), 0.0)
		await wait_physics_frames(3)
		assert_true(Server.request_harvest(PLAYER_ID, spot.id).ok)
		assert_eq(_inventory.count(entry[2]), 2, "ein Griff genügt")
		assert_eq(field.phase_of(spot.id), HarvestField.Phase.GONE)
		_player.restore_transform(world.ground_position(spot.transform.origin + Vector3(0, 0, 5), 0.1), 0.0)
		field.advance(spot.data.regrow_seconds)
		assert_eq(field.phase_of(spot.id), HarvestField.Phase.STANDING, "wächst nach")
		await wait_seconds(1.0)
