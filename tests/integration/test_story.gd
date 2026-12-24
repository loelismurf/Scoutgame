# Hauptgeschichte im echten Spiel: Kapitel 1 mit Story-Instanz und Pfadiname, Kapitelabschluss,
# Kapitel 2 und 3 als Kette (Kapitel 4 bis 7: test_story_late.gd). Alles über die Server-Anfragen, wie es Welt-Objekte und Fenster auch tun.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _player: Player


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


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _quests() -> QuestLog:
	return _state().quest_log


func _node(path: String) -> Node3D:
	return _main.get_node("World/Interactables/" + path)


func _go_to(target: Node3D) -> void:
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _talk(npc_name: String) -> TalkResult:
	var npc := _node(npc_name) as Npc
	await _go_to(npc)
	return Server.request_talk(PLAYER_ID, npc)


func _use(target: Node3D) -> RequestResult:
	await _go_to(target)
	return Server.request_interact(PLAYER_ID, target.get_node("Interactable") as Interactable)


func _reach(location_name: String) -> void:
	_player.global_position = (_main.get_node("World/" + location_name) as Node3D).global_position \
		+ Vector3(0, 0.5, 0)
	_player.reset_physics_interpolation()
	await wait_physics_frames(6)


func test_1_story_starts_by_itself() -> void:
	assert_true(_quests().is_active("main_1_1"), "die erste Hauptaufgabe beginnt von selbst")
	assert_eq(GameData.get_story_chapters().size(), 7)
	assert_eq(GameData.get_chapter_of_quest("main_1_3").number, 1)


func test_2_chapter_1_arrival() -> void:
	await _reach("LindwilDorfplatzLocation")
	assert_eq(_quests().get_step("main_1_1"), 1, "in Lindwil angekommen")
	var notices: Array[String] = []
	var collect := func(_id: int, text: String) -> void: notices.append(text)
	Server.player_notified.connect(collect)
	await _use(_node("EstrichKiste"))
	assert_eq(_state().inventory.count("lagerbuch"), 0, "vor dem Gespräch mit Vreni bleibt die Kiste zu")
	assert_has(notices, "Zuerst: Begrüsse Tante Vreni", "die Kiste sagt, was vorher dran ist")
	await _talk("Vreni")
	assert_true((await _use(_node("EstrichKiste"))).ok)
	assert_eq(_state().inventory.count("lagerbuch"), 1, "Lagerbuch aus der Kiste")
	assert_has(notices, "+1 × Altes Lagerbuch", "man sieht, was in der Kiste war")
	Server.player_notified.disconnect(collect)
	await _talk("Vreni")
	assert_true(_quests().is_completed("main_1_1"))
	assert_true(_quests().is_active("main_1_2"), "die nächste Hauptaufgabe beginnt von selbst")


func test_3_story_instance() -> void:
	await _talk("Eule")
	assert_eq(_quests().get_step("main_1_2"), 1)
	var door := _node("HeimTuer") as InstanceDoor
	var outside: Vector3 = door.global_position
	await _go_to(door)
	assert_true(Server.request_use_door(PLAYER_ID, door).ok, "Tür aufgedrückt")
	await wait_physics_frames(4)
	assert_true(StoryInstances.is_instance_position(_player.global_position), "Spieler ist in der Instanz")
	assert_true(_quests().is_active("main_1_3"), "drinnen geht es weiter")
	assert_true(Server.position_for_save(PLAYER_ID).distance_to(outside) < 3.0,
		"gespeichert wird der Platz vor der Tür")
	var instance: Node3D = (_main.get_node("World/Instances") as StoryInstances).get_instance_of(PLAYER_ID)
	assert_not_null(instance)
	await _use(instance.get_node("Truhe"))
	assert_eq(_state().inventory.count("halstuch_eule"), 0, "erst die Brombeeren")
	assert_true((await _use(instance.get_node("Brombeeren"))).ok)
	assert_true((await _use(instance.get_node("Truhe"))).ok)
	assert_eq(_state().inventory.count("halstuch_eule"), 1, "Halstuch gefunden")
	var exit := instance.get_node("Exit") as InstanceDoor
	await _go_to(exit)
	assert_true(Server.request_use_door(PLAYER_ID, exit).ok)
	await wait_physics_frames(4)
	assert_false(StoryInstances.is_instance_position(_player.global_position), "wieder draussen")
	assert_null((_main.get_node("World/Instances") as StoryInstances).get_instance_of(PLAYER_ID))
	assert_false(Server.request_use_door(PLAYER_ID, door).ok, "ohne Hauptaufgabe bleibt das Heim normal")


func test_4_pfadiname() -> void:
	await _talk("Eule")
	assert_true(_quests().is_completed("main_1_3"), "Halstuch abgegeben")
	assert_eq(_state().inventory.count("halstuch_eule"), 0)
	var talk: TalkResult = await _talk("Eule")
	assert_true(talk.choose_pfadiname, "die Eule bietet die Namenswahl an")
	assert_false(Server.request_choose_pfadiname(PLAYER_ID, "Superman").ok, "nur Namen aus der Liste")
	assert_true(Server.request_choose_pfadiname(PLAYER_ID, "Kompass").ok)
	assert_eq(_state().pfadiname, "Kompass")
	assert_true(_quests().is_completed("main_1_4"))
	assert_eq(_state().inventory.count("pfadikrawatte"), 1, "Krawatte als Belohnung")
	assert_true(_state().progression.has_badge("pfadiname"), "Abzeichen «Pfadiname»")
	assert_false(Server.request_choose_pfadiname(PLAYER_ID, "Luchs").ok, "nur einmal")
	var restored := PlayerState.new(99, 10)
	restored.load_from_dict(_state().to_dict())
	assert_eq(restored.pfadiname, "Kompass", "Pfadiname wird gespeichert")


func test_5_chapter_1_completes() -> void:
	for point_name: String in ["Totholz1", "Totholz2", "Totholz3"]:
		var point := _main.get_node("World/GatherPoints/" + point_name) as GatherPoint
		await _go_to(point)
		var hit_interval: float = GameData.rules.hit_interval_seconds
		GameData.rules.hit_interval_seconds = 0.0  # ohne Pause zwischen den Schlägen
		for i: int in point.source.hits_by_hand:
			Server.request_gather(PLAYER_ID, point)
		GameData.rules.hit_interval_seconds = hit_interval
	assert_eq(_quests().get_step("main_1_5"), 1, "genug Holz geholt")
	assert_true((await _use(_node("Feuerschale"))).ok)
	await _talk("Eule")
	assert_true(_quests().is_completed("main_1_5"))
	assert_eq(_state().progression.get_stat("story_chapter"), 1, "Kapitel 1 abgeschlossen")
	assert_true(_quests().is_active("main_2_1"), "Kapitel 2 beginnt")


func test_6_later_chapters_chain() -> void:
	for quest_id: String in ["main_2_1", "main_2_2", "main_2_3", "main_3_1", "main_3_2", "main_3_3", "main_3_4"]:
		var quest: QuestData = GameData.get_quest(quest_id)
		assert_true(quest.auto_start, quest_id)
		assert_eq(quest.giver_npc_id, "", "%s: keine Auftraggeberin nötig" % quest_id)
	var last: QuestData = GameData.get_quest("main_3_5")
	assert_eq(last.required_quests, ["main_3_4"] as Array[String])
	for location: String in ["Wegzeichen1Location", "Wegzeichen2Location", "Wegzeichen3Location", "AlpSonneneggLocation", "SchluchtBrueckeLocation"]:
		assert_not_null(_main.get_node_or_null("World/" + location), location)
	assert_not_null(_node("HeimLeiter"), "Leiter fürs Dach")


func test_7_signs_lead_to_the_farm_and_the_bridge() -> void:
	_quests().load_from_dict({"completed": ["main_1_1", "main_1_2", "main_1_3", "main_1_4", "main_1_5", "main_2_1", "main_2_2",
		"main_2_3", "main_3_1", "main_3_2", "main_3_3"]})
	Server.start_story(PLAYER_ID)
	assert_true(_quests().is_active("main_3_4"), "Nach dem dritten Zeichen geht es zur Alp")
	await _reach("AlpSonneneggLocation")
	assert_true((await _use(_node("HofSchweinetrog"))).ok)
	await _talk("ZbindenFather")
	assert_true(_quests().is_active("main_3_5"), "dann zur Brücke")
	await _reach("SchluchtBrueckeLocation")
	assert_true((await _use(_node("BrueckenInschrift"))).ok)
	await _talk("Eule")
	assert_true(_quests().is_completed("main_3_5"))
	assert_eq(_state().progression.get_stat("story_chapter"), 3, "Kapitel 3 abgeschlossen")
