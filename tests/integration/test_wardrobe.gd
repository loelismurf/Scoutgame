# Kleiderschrank: Kleider kaufen, geschenkt bekommen und tragen – der Server entscheidet, was jemand anhat.
extends GutTest

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")
const PROFILE: String = "user://test_wardrobe_profile.json"

var _main: Node
var _player: Player


func before_all() -> void:
	ClientProfile.path_override = PROFILE
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN.instantiate()
	add_child(_main)
	await wait_physics_frames(5)
	_player = _main.get_node("Player") as Player


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()
	ClientProfile.delete()
	ClientProfile.path_override = ""


func _state() -> PlayerState:
	return Server.get_state(Server.LOCAL_PLAYER_ID)


func _worn(slot: StringName) -> String:
	return (_player.get_node("Visual") as PlayerVisual).look.garments.get(slot, "")


func test_every_garment_has_a_source() -> void:
	var starters: int = 0
	var for_sale: Array[GarmentData] = []
	for shop: ShopData in GameData.get_all_shops():
		for garment: GarmentData in shop.garments_for_sale:
			assert_gt(garment.price, 0, "%s: %s ohne Preis" % [shop.id, garment.id])
			for_sale.append(garment)
	var rewards: Array[GarmentData] = []
	for quest: QuestData in GameData.get_all_quests():
		rewards.append_array(quest.reward_garments)
	for slot: StringName in GameData.look_options.slots:
		for garment: GarmentData in GameData.get_garments_for(slot):
			if garment.is_starter():
				starters += 1
			elif garment.price > 0:
				assert_true(garment in for_sale, "%s gibt es in keinem Laden" % garment.id)
			else:
				assert_true(garment in rewards, "%s: keine Aufgabe schenkt es" % garment.id)
	assert_gt(starters, 10, "Auch ohne Batzen gibt es Auswahl")
	for garment_id: String in GameData.default_look.garments.values():
		assert_true(GameData.get_garment(garment_id).is_starter(), "%s trägt man am Anfang" % garment_id)


func test_buying_and_wearing() -> void:
	var state: PlayerState = _state()
	assert_false(Server.request_buy_garment(1, "dorfladen", "windjacke").ok, "nicht im Laden")
	_player.restore_transform((_main.get_node("World/Interactables/Imhof") as Node3D).global_position + Vector3(1, 0.1, 0), 0.0)
	assert_false(Server.request_buy_garment(1, "dorfladen", "windjacke").ok, "zu wenig Batzen")
	state.progression.add_batzen(500)
	var before: int = state.progression.batzen
	assert_false(Server.request_buy_garment(1, "dorfladen", "latzhose").ok, "führt dieser Laden nicht")
	assert_true(Server.request_buy_garment(1, "dorfladen", "windjacke").ok)
	assert_eq(state.progression.batzen, before - GameData.get_garment("windjacke").price)
	assert_false(Server.request_buy_garment(1, "dorfladen", "windjacke").ok, "kein zweites Mal")
	assert_eq(ClientProfile.get_known_garments(), ["windjacke"] as Array[String], "das Startmenü kennt den Kauf")

	var look: CharacterLook = ClientProfile.get_look()
	look.wear(&"oberteil", "windjacke")
	look.wear(&"kopf", "wollmuetze")
	look.wear(&"schuhe", "gummistiefel")
	ClientProfile.set_look(look)
	Events.look_changed.emit()
	assert_eq(_worn(&"oberteil"), "windjacke")
	assert_eq(_worn(&"kopf"), "", "nicht gekauft")
	assert_eq(_worn(&"schuhe"), "wanderschuhe", "nie barfuss")


func test_shop_window_sells_and_dresses() -> void:
	var state: PlayerState = _state()
	state.progression.add_batzen(500)
	_player.restore_transform((_main.get_node("World/Interactables/Imhof") as Node3D).global_position + Vector3(1, 0.1, 0), 0.0)
	var panel := ShopPanel.new()
	_main.get_node("HUD").add_child(panel)
	panel.show_shop("dorfladen")
	panel.show()
	(panel.find_child("Garment_regenhut", true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_true(state.wardrobe.has("regenhut"))
	var button := panel.find_child("Garment_regenhut", true, false) as Button
	assert_eq(button.text, "Anziehen")
	button.pressed.emit()
	assert_eq(_worn(&"kopf"), "regenhut")
	panel.free()


func test_look_window_shows_locked_garments() -> void:
	var panel := LookPanel.new()
	_main.get_node("HUD").add_child(panel)
	panel.refresh()
	for button: Node in panel.find_children("*", "Button", true, false):
		if (button as Button).text == "Schuhe":
			(button as Button).button_pressed = true
	var locked: Array[Node] = panel.find_children("*", "Button", true, false).filter(
		func(button: Node) -> bool: return (button as Button).disabled)
	assert_eq(locked.size(), 2, "Gummistiefel und Sandalen")
	for button: Node in locked:
		assert_string_contains((button as Button).tooltip_text, "Batzen")
	panel.free()


func test_earned_step_sits_on_the_own_sleeve() -> void:
	var visual := _player.get_node("Visual") as PlayerVisual
	var look: CharacterLook = ClientProfile.get_look()
	look.uniform = "wolf"
	ClientProfile.set_look(look)
	Events.look_changed.emit()
	assert_eq(visual.look.step_badge, "", "Die Uniform allein bringt kein Abzeichen")
	for task: BadgeTask in GameData.get_badge("wolf_etappe_1").tasks:
		Server.raise_stat(Server.LOCAL_PLAYER_ID, task.stat, task.amount)
	assert_eq(visual.look.step_badge, "wolf_etappe_1", "ohne Fenster «Aussehen» und ohne Neustart")
	var panel := LookPanel.new()
	_main.get_node("HUD").add_child(panel)
	panel.refresh()
	assert_eq(panel.get_look().step_badge, "wolf_etappe_1", "auch in der Vorschau")
	panel._choose_uniform("rover")
	assert_eq(panel.get_look().step_badge, "", "Das Abzeichen gehört zur Stufe")
	panel.free()


func test_old_saves_keep_what_they_wear() -> void:
	var old := PlayerState.new(77, 10)
	var data: Dictionary = old.to_dict()
	data.erase("wardrobe")
	old.load_from_dict(data)
	var look: CharacterLook = CharacterLook.from_dict({"garments": {"oberteil": "regenjacke", "schuhe": "sandalen"}})
	assert_true(old.wardrobe.adopt(look))
	assert_eq(old.wardrobe.fit(look).garments[&"oberteil"], "regenjacke")
	assert_false(old.wardrobe.adopt(CharacterLook.from_dict({"garments": {"kopf": "regenhut"}})), "nur einmal")
	assert_false(old.wardrobe.has("regenhut"))
	var again := PlayerState.new(78, 10)
	again.load_from_dict(old.to_dict())
	assert_eq(again.wardrobe.owned, old.wardrobe.owned)
	assert_false(again.wardrobe.keeps_next_look)


func test_quest_gives_a_garment_once() -> void:
	var state: PlayerState = _state()
	var quest: QuestData = GameData.get_quest("job_baeckerei")
	assert_false(state.wardrobe.has("baeckerschuerze"))
	for time: int in 2:
		Server._grant_rewards(1, quest)
	assert_eq(state.wardrobe.owned.count("baeckerschuerze"), 1)
