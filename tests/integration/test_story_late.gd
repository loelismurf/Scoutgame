# Kapitel 4 bis 7 der Hauptgeschichte im echten Spiel: Wolfsrudel, Hängebrücke des Tals, Rätsel in der Ruine Hohenfels
# und das Sternenlager. Jede Aufgabe wird über die Server-Anfragen gespielt; die Orte müssen also in der Welt stehen.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const RIDDLE: Array[String] = ["stein_wasser", "stein_tanne", "stein_adler", "stein_sonne"]

var _main: Node
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(10)
	_state().account_id = "test-konto"  # Mitbauen braucht ein Konto (sonst vergibt es SaveSession)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _quests() -> QuestLog:
	return _state().quest_log


func _stand_at(place: Vector3) -> void:
	_player.global_position = place
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(3)


# Alles, was ein sichtbares Ziel dieser Art ist (genau wie die Markierung im Spiel).
func _target(objective: QuestObjective) -> Node3D:
	var found: Array[Node3D] = (_main.get_node("QuestMarkers") as QuestMarkers).find_targets(objective)
	return found[0] if not found.is_empty() else null


func _press(interaction_id: String) -> RequestResult:
	for spot: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if spot.interaction_id == interaction_id and spot.is_visible_in_tree():
			await _stand_at(spot.global_position + Vector3(0.6, 0.2, 0.6))
			return Server.request_interact(PLAYER_ID, spot)
	return RequestResult.failure("«%s» ist nicht zu sehen" % interaction_id)


# Spielt eine Aufgabe zu Ende. Gibt false zurück, wenn es bei einem Ziel nicht weitergeht.
func _play(quest_id: String) -> bool:
	assert_true(_quests().is_active(quest_id), "%s beginnt von selbst" % quest_id)
	var quest: QuestData = GameData.get_quest(quest_id)
	while _quests().is_active(quest_id):
		var step: int = _quests().get_step(quest_id)
		await _reach(quest.objectives[step])
		if _quests().is_active(quest_id) and _quests().get_step(quest_id) == step:
			fail_test("%s: Bei Ziel %d geht es nicht weiter (%s)" % [quest_id, step, quest.objectives[step].description])
			return false
	return true


func _reach(objective: QuestObjective) -> void:
	if objective is TalkObjective or objective is DeliverObjective:
		if objective is DeliverObjective:
			_give((objective as DeliverObjective).item.id, (objective as DeliverObjective).amount)
		var npc := _target(objective) as Npc
		assert_not_null(npc, objective.description)
		if npc != null:
			await _stand_at(npc.global_position + Vector3(0.9, 0.1, 0.6))
			Server.request_talk(PLAYER_ID, npc)
	elif objective is InteractObjective:
		var result: RequestResult = await _press((objective as InteractObjective).interaction_id)
		assert_true(result.ok, result.message)
	elif objective is GoToObjective:
		var place: Node3D = _target(objective)
		assert_not_null(place, objective.description)
		if place != null:
			await _stand_at(place.global_position + Vector3(30, 6, 0))
			await _stand_at(place.global_position + Vector3(0, 0.3, 0))
			await wait_physics_frames(6)
	elif objective is CollectObjective:
		_give((objective as CollectObjective).item.id, (objective as CollectObjective).amount)
	elif objective is MinigameObjective:
		var id: String = (objective as MinigameObjective).minigame_id.replace("*", "samariter")
		Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.MINIGAME_DONE, id))
	else:
		fail_test("Dieses Ziel spielt der Test selbst: %s" % objective.description)
	await wait_physics_frames(2)


func _give(item_id: String, amount: int) -> void:
	_state().inventory.add(item_id, amount)
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))


func _group(path: String) -> StoryPresence:
	return _main.get_node("World/Geschichte/" + path) as StoryPresence


func _start_after(quest_id: String) -> void:
	var done: Array[String] = []
	for chapter: StoryChapterData in GameData.get_story_chapters():
		for id: String in chapter.quest_ids:
			done.append(id)
			if id == quest_id:
				_quests().load_from_dict({"completed": done})
				Server.start_story(PLAYER_ID)
				return


func test_1_wolf_pack() -> void:
	_start_after("main_3_5")
	assert_false(_group("Kapitel4/Rudel").visible, "vor der ersten Übung ist dort niemand")
	assert_true(await _play("main_4_1"))
	assert_true(_group("Kapitel4/Zettel").visible, "der Zettel hängt am Brett")
	assert_true(await _play("main_4_2"))
	assert_true(_group("Kapitel4/Rudelwimpel").visible, "der Wimpel weht")
	assert_true(_group("Kapitel4/Rudel").visible, "das Rudel wartet beim Falkennest")
	await wait_physics_frames(2)
	assert_false((_main.get_node("World/Interactables/Mia") as Node3D).visible, "und steht nicht gleichzeitig im Dorf")
	assert_true(await _play("main_4_3"))
	assert_false(_group("Kapitel4/NoaUebung").visible, "Noa ist weg")
	assert_true(_group("Kapitel4/Versteck").visible, "und sitzt unter den Ästen")
	assert_true(await _play("main_4_4"))
	assert_true(await _play("main_4_5"))
	assert_true(_state().wardrobe.has("armband_geflochten"), "das Armband vom Rudel")
	assert_eq(_state().progression.get_stat("story_chapter"), 4)
	assert_true((_main.get_node("World/Interactables/Mia") as Node3D).visible, "die Kinder sind wieder im Dorf")
	# Wer sich nicht blicken lässt, bekommt auch kein «!» (sonst stünde es über der leeren Festwiese).
	await wait_physics_frames(2)
	for marker: Dictionary in (_main.get_node("QuestMarkers") as QuestMarkers)._markers:
		if marker["target"] is Npc:
			assert_true((marker["target"] as Npc).is_visible_in_tree(), "«!» über %s" % (marker["target"] as Npc).get_path())
	# Zwei Gründe, weg zu sein: Erst wenn keiner mehr gilt, steht die Figur wieder im Dorf.
	var luca := _main.get_node("World/Interactables/Luca") as Npc
	luca.set_away(&"companion", true)
	Client.quests_changed.emit()
	assert_false(luca.visible, "die Geschichte holt den Begleiter nicht zurück")
	luca.set_away(&"companion", false)
	assert_true(luca.visible)


func test_2_pack_meets_on_saturdays() -> void:
	var schedule: NpcSchedule = GameData.get_npc("npc_mia").schedule
	assert_eq((schedule.state_at(5, 15.0, "", "")["entry"] as NpcScheduleEntry).spot_id, "rudel_mia", "Samstag beim Falkennest")
	assert_eq((schedule.state_at(2, 15.0, "", "")["entry"] as NpcScheduleEntry).spot_id, "", "sonst im Dorf")
	assert_eq(GameData.get_quest("side_rudelsamstag").required_quests, ["main_4_5"] as Array[String])


func test_3_the_valley_builds_a_bridge() -> void:
	var site := Server.community_site("haengebruecke") as SuspensionBridge
	assert_not_null(site, "die Baustelle steht von Anfang an")
	assert_true((site.get_node("Vorher") as Node3D).visible, "zuerst hängt dort die Ruine")
	assert_false(Server.request_dismantle(PLAYER_ID, site).ok, "die Brücke gehört allen")
	assert_false(Server.request_build(PLAYER_ID, "haengebruecke", site.global_transform).ok, "eine zweite gibt es nicht")
	assert_true(await _play("main_5_1"))
	assert_true(await _play("main_5_2"))
	await _stand_at(site.global_position + Vector3(-2, 0.2, 0))
	for stage: BuildStageData in site.get_building().stages:
		for cost: ItemAmount in stage.costs:
			_give(cost.item.id, cost.amount)
			assert_true(Server.projects.request_donate(PLAYER_ID, site, cost.item.id, cost.amount).ok, "Material: %s" % cost.item.id)
		for step: int in stage.work_steps:
			assert_true(Server.projects.request_work(PLAYER_ID, site).ok, stage.work_text)
		assert_false((site.get_node("Vorher") as Node3D).visible, "die Ruine ist abgetragen")
	assert_true(site.is_done())
	assert_eq(_quests().get_step("main_5_3"), 1, "das Ziel ist erfüllt")


func test_4_the_bridge_carries_you_over() -> void:
	var site := Server.community_site("haengebruecke") as SuspensionBridge
	var start: Vector3 = site.global_position
	await _stand_at(start + Vector3(-1.5, 0.3, 0))
	var goal: Vector3 = site.far_end() + Vector3(2.5, 0, 0)
	var lowest: float = INF
	var rig: CameraRig = _player.get_node("CameraRig")
	for frame: int in 600:
		var way: Vector3 = goal - _player.global_position
		if way.x < 0.3:
			break
		rig.snap_to_target(atan2(-way.x, -way.z))
		Input.action_press("move_forward")
		await get_tree().physics_frame
		lowest = minf(lowest, _player.global_position.y)
	Input.action_release("move_forward")
	assert_gt(_player.global_position.x, goal.x - 0.5, "drüben angekommen")
	assert_gt(lowest, start.y - 1.6, "nicht in die Schlucht gefallen")
	await wait_physics_frames(6)
	assert_true(_quests().is_completed("main_5_3") or await _play("main_5_3"))


func test_5_opening_and_the_old_path() -> void:
	assert_true(_group("Kapitel5/Einweihung").visible, "das halbe Tal wartet")
	assert_true(await _play("main_5_4"))
	assert_true(_group("Kapitel6/Geroell2").visible, "Geröll auf dem Weg")
	assert_true(await _play("main_6_1"))
	assert_false(_group("Kapitel6/Geroell2").visible, "weggeräumt")
	assert_true(await _play("main_6_2"))
	assert_true(_group("Kapitel6/Steinmann1").visible, "das Steinmännchen steht")
	assert_true(await _play("main_6_3"))


func test_6_riddle_of_the_four_stones() -> void:
	var messages: Array[String] = []
	var collect := func(_id: int, text: String) -> void: messages.append(text)
	Server.player_notified.connect(collect)
	assert_false((await _press("stein_sonne")).ok, "der falsche Anfang bewirkt nichts")
	assert_true((await _press("stein_wasser")).ok)
	assert_eq(_quests().get_progress("main_6_4"), 1)
	assert_has(messages, "Der Stein rastet ein.")
	await _press("stein_adler")
	assert_eq(_quests().get_progress("main_6_4"), 0, "falsch: von vorn")
	assert_has(messages, "Alles springt zurück. Von vorn!")
	assert_false((await _press("hohenfels_truhe")).ok, "die Truhe ist noch zu")
	for stone: String in RIDDLE:
		assert_true((await _press(stone)).ok, stone)
	assert_eq(_quests().get_step("main_6_4"), 1, "das Rätsel ist gelöst")
	var fog := _main.get_node("World/Geschichte/Kapitel6/Nebel") as FogZone
	var dense: float = fog.density_at(fog.global_position)
	assert_gt(dense, 0.02, "dichter Nebel")
	assert_eq(fog.density_at(fog.global_position + Vector3(200, 0, 0)), 0.0, "ausserhalb ist es klar")
	assert_true(await _play("main_6_4"))
	assert_lt(fog.density_at(fog.global_position), dense * 0.5, "der Nebel lichtet sich")


func test_7_star_camp() -> void:
	assert_true(await _play("main_7_1"))
	assert_true(await _play("main_7_2"))
	assert_true(await _play("main_7_3"))
	assert_true(_group("Kapitel7/Festtische").visible, "die Tische sind gedeckt")
	await _press("laterne_anzuenden")
	var animator := _player.get_node("Visual/Animator") as FigureAnimator
	assert_eq(animator.carried, GameData.get_item("sternenlaterne"), "die Figur trägt die Laterne")
	assert_true(await _play("main_7_4"))
	assert_true(_group("Kapitel7/Gaeste").visible, "alle sind gekommen")
	assert_true(await _play("main_7_5"))
	assert_true(_state().wardrobe.has("tshirt_lager"))
	assert_true(_state().progression.has_badge("kapitel_7"))
	assert_true(_group("Kapitel7/Gaeste").visible, "das Fest geht weiter, solange man da ist")
	assert_null(animator.carried, "die Laterne ist abgegeben")
	await _stand_at(Vector3(0, 0, 120))
	await wait_seconds(1.2)
	assert_false(_group("Kapitel7/Gaeste").visible, "danach gehen alle nach Hause")
	assert_true(_group("Kapitel7/SternenlaterneAufDemHuegel").visible, "die Laterne brennt auf dem Falkenhügel")
	assert_false(Server.endless.enabled and _quests().get_active_ids().is_empty(), "die Geschichte geht endlos weiter")


func test_8_bridge_is_saved_and_helps_latecomers() -> void:
	var site: BuildProject = Server.community_site("haengebruecke")
	var saved: Dictionary = Server.describe_building(site)
	assert_true(bool(saved["project"]["done"]))
	assert_eq(String(saved["access"]), Permissions.ACCESS_ALL)
	_start_after("main_5_2")
	assert_eq(_quests().get_step("main_5_3"), 1, "die Brücke steht schon: gleich hinüber")
