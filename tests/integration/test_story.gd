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
	var door := _node("VreniTuer") as InstanceDoor
	await _go_to(door)
	assert_true(Server.request_use_door(PLAYER_ID, door).ok, "in den Estrich kann man immer")
	await wait_physics_frames(4)
	var attic: Node3D = (_main.get_node("World/Instances") as StoryInstances).get_instance_of(PLAYER_ID)
	assert_gt(attic.get_node("Room").get_child_count(), 50, "der Raum ist eingerichtet")
	await _use(attic.get_node("Lagerbuch"))
	assert_eq(_state().inventory.count("lagerbuch"), 0, "vor dem Gespräch mit Vreni bleibt das Buch liegen")
	assert_has(notices, "Zuerst: Begrüsse Tante Vreni", "das Spiel sagt, was vorher dran ist")
	await _go_to(attic.get_node("Exit"))
	assert_true(Server.request_use_door(PLAYER_ID, attic.get_node("Exit")).ok)
	await wait_physics_frames(4)
	await _talk("Vreni")
	var markers: QuestMarkers = get_tree().get_first_node_in_group(QuestMarkers.GROUP)
	assert_has(markers.find_targets(_quests().get_current_objective("main_1_1")), door, "der Wegzeiger führt zur Haustür")
	await _go_to(door)
	Server.request_use_door(PLAYER_ID, door)
	await wait_physics_frames(4)
	attic = (_main.get_node("World/Instances") as StoryInstances).get_instance_of(PLAYER_ID)
	assert_true((await _use(attic.get_node("Lagerbuch"))).ok)
	assert_eq(_state().inventory.count("lagerbuch"), 1, "das Lagerbuch lag neben der Kiste")
	assert_has(notices, "+1 × Altes Lagerbuch", "man sieht, was man gefunden hat")
	await _go_to(attic.get_node("Exit"))
	assert_true(Server.request_use_door(PLAYER_ID, attic.get_node("Exit")).ok)
	await wait_physics_frames(4)
	Server.player_notified.disconnect(collect)
	await _talk("Vreni")
	assert_true(_quests().is_completed("main_1_1"))
	assert_true(_quests().is_active("main_1_weg"), "die nächste Hauptaufgabe beginnt von selbst")


func test_2b_the_way_with_the_old_map() -> void:
	var notices: Array[String] = []
	var collect := func(_id: int, text: String) -> void: notices.append(text)
	Server.player_notified.connect(collect)
	var panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	panel.click(Vector2(0, 100))
	assert_eq(_quests().get_step("main_1_weg"), 0, "Lindwil ist nicht das Wegkreuz")
	assert_has(notices, "Noch nicht ganz: Such weiter im Norden.")
	panel.click(Vector2(-150, 10))
	assert_has(notices, "Noch nicht ganz: Such weiter im Osten.")
	Server.player_notified.disconnect(collect)
	var goal := GameData.get_quest("main_1_weg").objectives[0] as MapObjective
	var field: Vector2 = (goal.map_position - GameData.map.area_min) / GameData.map.grid_spacing
	assert_almost_eq(field.x, 4.0, 0.1, "zwischen den Spalten D und E")
	assert_almost_eq(field.y, 4.0, 0.1, "zwischen den Zeilen 4 und 5")
	(_main.get_node("HUD") as Hud).open_panel(panel)
	await wait_until(panel.is_ready, 30.0)
	await wait_process_frames(4)
	assert_lte(panel.size.y, panel.get_viewport_rect().size.y, "die Karte passt ohne Rollen ins Fenster")
	assert_almost_eq(panel._canvas.size.x, panel._map_size, 1.0)
	assert_true(panel.is_known(Vector2(300, 300)), "für diese Aufgabe liegt das ganze Tal offen da")
	for is_down: bool in [true, false]:  # drücken und am selben Ort loslassen = Klick
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = is_down
		press.position = panel.to_panel(Vector2(12, -8))
		panel._canvas.gui_input.emit(press)
	(_main.get_node("HUD") as Hud).close_panel()
	assert_eq(_quests().get_step("main_1_weg"), 1, "Wegkreuz gefunden")
	assert_eq(panel.quest_targets().size(), 1, "und auf der Karte markiert")
	assert_false(Server.request_mark_map(PLAYER_ID, Vector2(0, 2)).ok, "jetzt sucht keine Aufgabe mehr")
	await _reach("WegkreuzLocation")
	assert_eq(_quests().get_step("main_1_weg"), 2)
	await _reach("LookoutLocation")
	assert_true(_quests().is_completed("main_1_weg"))
	assert_true(_quests().is_active("main_1_2"), "jetzt zur Eule")


func test_3_story_instance() -> void:
	await _talk("Eule")
	assert_eq(_quests().get_step("main_1_2"), 1)
	var door := _node("HeimTuer") as InstanceDoor
	var outside: Vector3 = door.global_position
	await _go_to(door)
	assert_false(Server.request_use_door(PLAYER_ID, door).ok, "ohne Hebel klemmt die Tür")
	_state().inventory.add("holz", 2)
	await _go_to(_node("Werkbank"))
	assert_true(Server.request_craft(PLAYER_ID, "hebel_ast").ok, "das erste eigene Werkzeug")
	assert_eq(_quests().get_step("main_1_2"), 2)
	var markers: QuestMarkers = _main.get_node("QuestMarkers")
	assert_eq(markers.find_targets(_quests().get_current_objective("main_1_2")), [door] as Array[Node3D], "die Tür ist markiert")
	await _go_to(door)
	assert_true(Server.request_use_door(PLAYER_ID, door).ok, "Tür aufgehebelt")
	assert_eq(_state().inventory.count("hebel_ast"), 1, "den Hebel behält man")
	await wait_physics_frames(4)
	assert_true(StoryInstances.is_instance_position(_player.global_position), "Spieler ist in der Instanz")
	assert_true(_quests().is_active("main_1_3"), "drinnen geht es weiter")
	assert_true(Server.position_for_save(PLAYER_ID).scene().distance_to(outside) < 3.0,
		"gespeichert wird der Platz vor der Tür")
	var instance: Node3D = (_main.get_node("World/Instances") as StoryInstances).get_instance_of(PLAYER_ID)
	assert_not_null(instance)
	await _use(instance.get_node("Truhe"))
	assert_eq(_state().inventory.count("halstuch_eule"), 0, "erst die Brombeeren")
	var bowl := _node("Feuerschale") as Campfire
	assert_true(bowl.is_ruined(), "die Feuerschale ist verwittert")
	assert_not_null(bowl.get_node_or_null("Overgrown"))
	bowl._on_interactable_interacted(_player)
	assert_false(bowl.is_lit, "und lässt sich noch nicht anzünden")
	(_main.get_node("HUD") as Hud).close_panel()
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
	assert_false(talk.choose_pfadiname, "einen Pfadinamen gibt es nicht einfach so …")
	assert_string_contains(talk.text, "Fuchsenwald", "… sondern im Lager")
	var places: Node3D = _main.get_node("World/Geschichte/Kapitel1")
	assert_true(places.get_node("Tauflager").visible, "das Lager steht")
	_reach("Geschichte/Kapitel1/TauflagerLocation")
	await wait_physics_frames(6)
	assert_true((await _use(places.get_node("Tauflager/Kueche"))).ok, "Suppe umrühren")
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
	clock.set_time(2, 14.0)
	var luca: Npc = places.get_node("LagerLeute/Luca")
	await _go_to(luca)
	var hud: Hud = _main.get_node("HUD")
	(luca.get_node("Interactable") as Interactable).interact(_player)
	await wait_process_frames(3)
	assert_not_null(hud.get_open_panel(), "Luca spricht")
	assert_true(_player.is_sitting(), "man sitzt neben Luca am Feuer")
	assert_null(_main.get_node_or_null("StoryScene"), "das Gespräch darf man fertig lesen")
	assert_true(luca.is_visible_in_tree(), "Luca ist noch da")
	hud.close_panel()
	await wait_process_frames(3)
	var film := _main.get_node("StoryScene") as Cutscene
	assert_false(luca.is_visible_in_tree(), "im Schwarzbild wird umgebaut")
	assert_false(hud.visible)
	film.finish()
	var night: StoryNight = places.get_node("Nacht/Himmel")
	night.hours_per_second = 1000.0
	await wait_process_frames(3)
	assert_almost_eq(clock.shown_hour(), night.hour, 0.05, "in der Szene ist es Nacht")
	assert_almost_eq(clock.hour(), 14.0, 0.2, "die Uhr der Welt läuft normal weiter")
	_player.stand_up()
	assert_false((await _use(places.get_node("Taufkreis/Becher"))).ok, "zuerst die Fackeln")
	watch_signals(Events)
	for word: String in ["Mut", "Achtsamkeit", "Freundschaft"]:
		assert_false(places.get_node("Flamme" + word).visible)
		assert_true((await _use(places.get_node("Fackel" + word + "/Anzuenden"))).ok, word)
		assert_true(places.get_node("Flamme" + word).visible, "die Fackel brennt")
	assert_signal_emit_count(Events, "message_requested", 3, "zu jeder Fackel ein Gedanke")
	assert_true((await _use(places.get_node("Taufkreis/Becher"))).ok)
	var eule: Npc = places.get_node("Runde/Eule")
	await _go_to(eule)
	talk = Server.request_talk(PLAYER_ID, eule)
	assert_true(talk.choose_pfadiname, "die Eule bietet die Namenswahl an")
	assert_true(talk.offers.is_empty(), "keine Nebenaufgaben mitten in der Taufe")
	assert_false(Server.request_choose_pfadiname(PLAYER_ID, "Superman").ok, "nur Namen aus der Liste")
	assert_true(Server.request_choose_pfadiname(PLAYER_ID, "Kompass").ok)
	await wait_process_frames(3)
	film = _main.get_node("StoryScene") as Cutscene
	assert_eq((film.get("_text") as Label).text, "«Kompass!», ruft die Eule in die Nacht.")
	film.finish()
	await wait_process_frames(2)
	assert_true(places.get_node("Jubel").visible, "alle jubeln")
	assert_false(_quests().is_completed("main_1_4"))
	eule = places.get_node("Jubel/Eule")
	await _go_to(eule)
	Server.request_talk(PLAYER_ID, eule)
	assert_eq(_state().pfadiname, "Kompass")
	assert_true(_quests().is_completed("main_1_4"))
	assert_eq(_state().inventory.count("pfadikrawatte"), 1, "Krawatte als Belohnung")
	assert_true(_state().progression.has_badge("pfadiname"), "Abzeichen «Pfadiname»")
	assert_false(Server.request_choose_pfadiname(PLAYER_ID, "Luchs").ok, "nur einmal")
	assert_true(places.get_node("Tauflager").visible, "das Lager bleibt, solange man da ist")
	_player.global_position = _node("Eule").global_position + Vector3(0, 0.3, 2)
	get_tree().call_group(StoryPresence.GROUP, &"refresh")
	await wait_process_frames(4)
	assert_false(places.get_node("Tauflager").visible, "danach ist es abgebaut")
	assert_eq(clock.scene_offset, 0.0, "und es ist wieder so hell wie überall")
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
	var fire := _node("Feuerschale") as Campfire
	await _go_to(fire)
	assert_true(fire.is_needed())
	Server.fires.light(PLAYER_ID, fire)  # brennt es schon, sieht man es für die Aufgabe trotzdem kalt
	assert_false(fire.is_lit)
	assert_false(Server.request_light_fire(PLAYER_ID, fire, PackedInt32Array([4])).ok, "ohne Vorbereitung brennt nichts")
	(fire.get_node("Interactable") as Interactable).interact(_player)
	var panel: FirePanel = _main.get_node("HUD/Root/Menus/FirePanel")
	assert_true(panel.visible, "das Feuer-Minispiel öffnet sich")
	assert_eq(_quests().get_step("main_1_5"), 1, "benutzen allein genügt nicht")
	var ids: Array = GameData.fire_game.steps.map(func(step: FireStep) -> String: return step.id)
	assert_false(panel.choose(ids.find("anzuenden")), "nicht vor der Vorbereitung anzünden")
	assert_false(panel.choose(ids.find("nasse_aeste")), "nasse Äste rauchen nur")
	for id: String in ["laub", "steine", "zunder", "aestchen", "dickes_holz"]:
		assert_true(panel.choose(ids.find(id)), id)
	assert_false(panel.choose(ids.find("anzuenden")), "zuerst Wasser bereitstellen")
	assert_true(panel.choose(ids.find("wasser")))
	assert_true(panel.choose(ids.find("anzuenden")))
	for i: int in 600:
		panel.tend(0.05, panel.get_embers().glow < 0.6)
	assert_true(fire.is_lit, "die Feuerschale brennt")
	assert_eq(_quests().get_step("main_1_5"), 2)
	assert_false(fire.is_ruined(), "wieder hergerichtet")
	(_main.get_node("HUD") as Hud).close_panel()
	await wait_physics_frames(2)
	assert_false(_node("Eule").visible, "die Eule sitzt jetzt am Feuer")
	var eule: Npc = _main.get_node("World/Geschichte/EuleAmFeuer/Eule")
	assert_true(eule.is_visible_in_tree())
	assert_eq(eule.pose, FigureMoves.SIT_BENCH)
	await _go_to(eule)
	(eule.get_node("Interactable") as Interactable).interact(_player)
	assert_true(_player.is_sitting(), "wer sie anspricht, setzt sich dazu")
	_player.stand_up()
	(_main.get_node("HUD") as Hud).close_panel()
	assert_true(_quests().is_completed("main_1_5"))
	assert_true(_quests().is_active("main_1_6"), "zum Schluss der Ausbildung: Knoten und Kurs")
	assert_false(_quests().is_active("main_2_1"))
	for minigame: String in ["knot:samariterknoten", "lesson:eh_notfall"]:
		Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.MINIGAME_DONE, minigame))
	await _talk("Eule")
	assert_eq(_state().progression.get_stat("story_chapter"), 1, "Kapitel 1 abgeschlossen")
	assert_true(_state().progression.has_badge("kapitel_1"), "Abzeichen «Das Lagerbuch»")
	assert_true(_quests().is_active("main_2_1"), "Kapitel 2 beginnt")


func test_5b_old_saves_skip_the_new_quest() -> void:
	var before: Dictionary = _quests().to_dict()
	_quests().load_from_dict({"active": {"main_1_2": {"step": 1, "progress": 0}}, "completed": ["main_1_1"]})
	Server.start_story(PLAYER_ID)
	assert_false(_quests().is_active("main_1_weg"), "wer schon bei der Eule ist, muss nicht zurück")
	_quests().load_from_dict({"completed": ["main_1_1"]})
	Server.start_story(PLAYER_ID)
	assert_true(_quests().is_active("main_1_weg"))
	assert_false(_quests().is_active("main_1_2"))
	_quests().load_from_dict(before)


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
