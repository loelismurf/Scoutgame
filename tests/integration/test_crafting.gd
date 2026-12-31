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


# Eine Fähigkeit auf genau diese Stufe bringen.
func _learn(skill_id: String, level: int) -> void:
	var progression: Progression = Server.get_state(PLAYER_ID).progression
	while progression.skill_level(skill_id) < level:
		progression.add_xp(progression.skill_progress(skill_id).y - progression.skill_progress(skill_id).x, [skill_id])


func test_fire_is_lit_first_and_then_used_for_cooking() -> void:
	var fire: Campfire = _main.get_node("World/Interactables/Feuerschale")
	Server.get_state(Server.LOCAL_PLAYER_ID).quest_log.load_from_dict({"completed": ["main_1_5"]})  # vorher ist sie verwittert
	await _stand_at(fire)
	assert_false(fire.is_lit)
	watch_signals(Events)
	fire._on_interactable_interacted(_player)
	assert_true(fire.is_lit, "zuerst brennt das Feuer")
	assert_signal_not_emitted(Events, "crafting_requested")
	fire._on_interactable_interacted(_player)
	assert_signal_emitted(Events, "crafting_requested", "danach kocht man")
	var panel: CraftingPanel = _main.find_children("*", "CraftingPanel", true, false)[0]
	assert_true(panel.visible, "das Kochfenster ist offen")
	(panel.find_child("SideAction0", true, false) as Button).pressed.emit()
	assert_false(fire.is_lit, "aus dem Kochfenster lässt sich das Feuer löschen")
	assert_false(panel.visible)


func test_soup_is_cooked_at_the_fire_only() -> void:
	_fill("gemuesesuppe")
	_player.restore_transform(Vector3(30, 5, 60), 0.0)
	await wait_physics_frames(2)
	assert_false(Server.request_craft(PLAYER_ID, "gemuesesuppe").ok, "ohne Feuerstelle geht es nicht")
	await _stand_at(_main.get_node("World/Interactables/Feuerschale"))
	assert_false(Server.request_craft(PLAYER_ID, "gemuesesuppe").ok, "Kochen Stufe 1 reicht noch nicht")
	assert_eq(_inventory.count("gemuese"), GameData.get_recipe("gemuesesuppe").ingredients.filter(
		func(entry: ItemAmount) -> bool: return entry.item.id == "gemuese")[0].amount, "abgelehnt kostet nichts")
	_learn("kochen", 2)
	assert_true(Server.request_craft(PLAYER_ID, "gemuesesuppe").ok)
	assert_eq(_inventory.count("gemuesesuppe"), 1)
	assert_eq(_inventory.count("gemuese"), 0, "die Zutaten sind verbraucht")
	assert_true(Server.request_eat(PLAYER_ID, "gemuesesuppe").ok, "und sie lässt sich essen")


func test_locked_recipe_shows_what_is_missing() -> void:
	_fill("gemuesesuppe")
	var hud := _main.get_node("HUD") as Hud
	var panel: CraftingPanel = _main.find_children("*", "CraftingPanel", true, false)[0]
	await _stand_at(_main.get_node("World/Interactables/Feuerschale"))
	Events.crafting_requested.emit("feuerstelle", "Feuerstelle", null)
	var tile := panel.find_child("gemuesesuppe", true, false) as Button
	assert_not_null(tile, "ein Bild pro Rezept, wie im Baumenü")
	for level: int in [1, 2]:
		_learn("kochen", level)
		tile.mouse_entered.emit()
		assert_eq(panel.shown_entry(), GameData.get_recipe("gemuesesuppe"), "Maus darüber: Bedarf sichtbar")
		var texts: Array = panel._info.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
		assert_true("Braucht Kochen Stufe 2 (du: %d)" % level in texts)
		tile.pressed.emit()
		assert_eq(_inventory.count("gemuesesuppe"), level - 1, "ein Klick stellt es her, sobald das Können reicht")
	assert_eq(panel.shown_entry(), GameData.get_recipe("gemuesesuppe"), "die Angaben bleiben nach dem Herstellen stehen")
	assert_eq(panel._tiles[GameData.get_recipe("gemuesesuppe")].modulate, TilePanel.LOCKED_TINT, "jetzt fehlen die Zutaten")
	hud.close_panel()


func test_wool_becomes_yarn_and_a_blanket_at_the_sewing_table() -> void:
	_inventory.add("wolle", 4)
	await _stand_at(_main.get_node("World/Interactables/Naehtisch"))
	assert_true(Server.request_craft(PLAYER_ID, "garn").ok)
	assert_true(Server.request_craft(PLAYER_ID, "wolldecke").ok)
	assert_eq(_inventory.count("wolldecke"), 1)
	assert_eq(_inventory.count("garn"), 1, "zwei gesponnen, eines verstrickt")


func test_used_up_ingredients_make_room_for_the_result() -> void:
	_inventory.add("wolle", 2)
	while _inventory.add("stein", GameData.get_item("stein").max_stack):
		pass
	await _stand_at(_main.get_node("World/Interactables/Naehtisch"))
	assert_false(Server.request_craft(PLAYER_ID, "garn").ok, "kein Platz: Es bleibt Wolle übrig")
	assert_eq(_inventory.count("wolle"), 2, "abgelehnt kostet nichts")
	_inventory.remove("wolle", 1)
	assert_true(Server.request_craft(PLAYER_ID, "garn").ok, "die letzte Wolle macht ihren Platz frei")
	assert_eq(_inventory.count("garn"), 2)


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
		_player.restore_transform(world.ground_position(spot.place() + Vector3(0, 0, 0.8), 0.1), 0.0)
		await wait_physics_frames(3)
		if entry[2] == "pilze":
			assert_false(Server.request_harvest(PLAYER_ID, spot.id).ok, "Pilze erst ab Naturkenntnisse Stufe 3")
			assert_eq(_inventory.count("pilze"), 0)
			assert_eq(field.phase_of(spot.id), HarvestField.Phase.STANDING, "bleiben stehen")
			_learn("natur", 3)
		assert_true(Server.request_harvest(PLAYER_ID, spot.id).ok)
		assert_eq(_inventory.count(entry[2]), 2, "ein Griff genügt")
		assert_eq(field.phase_of(spot.id), HarvestField.Phase.GONE)
		_player.restore_transform(world.ground_position(spot.place() + Vector3(0, 0, 5), 0.1), 0.0)
		field.advance(spot.data.regrow_seconds)
		assert_eq(field.phase_of(spot.id), HarvestField.Phase.STANDING, "wächst nach")
		await wait_seconds(1.0)
