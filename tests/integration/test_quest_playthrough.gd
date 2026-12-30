# Durchspiel-Test: Lädt das echte Testgelände und spielt alle drei Quests über die Server-Anfragen
# durch – genau so, wie es die Spielerfigur und die Fenster tun. Prüft dabei auch, dass der Server
# unerlaubte Anfragen ablehnt (zu weit weg, Material fehlt, auf dem Weg).
extends GutTest

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _player: Player
var _hit_interval: float = GameData.rules.hit_interval_seconds


func before_all() -> void:
	SaveSession.enabled = false  # hier geht es nicht ums Speichern
	Server.endless.enabled = false  # endlose Geschichte ebenfalls nicht (ihr Ziel zählt sonst bei den Markierungen)
	Server.reset()
	SafetyHints.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(10)
	# Die Hauptgeschichte (test_story.gd) läuft hier nicht mit – sonst zählt ihr Ziel bei den Markierungen.
	_quests().load_from_dict({"completed": _all_story_quests()})


func _all_story_quests() -> Array:
	# Knotenkunde: test_minigames.gd, Seilbrücke: test_coop.gd, Glocke: test_diving.gd, Hof: test_farm.gd, Talrand: test_villages.gd,
	# Freizeit: test_leisure.gd, Rondo: test_songbook.gd, Fuchsenrüti: test_open_camps.gd
	var ids: Array = ["side_knotenkunde", "side_seilbruecke", "side_seeglocke", "side_stallhilfe", "side_ferkel", "side_wolle", "side_nero",
		"scout_talrand", "side_erster_fang", "side_ruhige_hand", "side_lagerlied", "side_rondo", "side_rudelsamstag",
		"side_fuchsenrueti"]
	for chapter: StoryChapterData in GameData.get_story_chapters():
		ids.append_array(chapter.quest_ids)
	return ids


func after_all() -> void:
	SaveSession.enabled = true
	Server.endless.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _inventory() -> Inventory:
	return Server.get_state(PLAYER_ID).inventory


func _quests() -> QuestLog:
	return Server.get_state(PLAYER_ID).quest_log


func _node(path: String) -> Node3D:
	return _main.get_node("World/" + path)


# Figur neben ein Objekt stellen und kurz warten (Physik aktualisiert Bereiche).
func _go_to(target: Node3D, offset: Vector3 = Vector3(0, 0.1, 1.4)) -> void:
	_player.global_position = target.global_position + offset
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


# [Angebote «!», Ziele «▼»] – nach einem Frame, weil die Markierungen verzögert neu aufbauen.
func _markers() -> Vector2i:
	await wait_process_frames(2)
	return (_main.get_node("QuestMarkers") as QuestMarkers).count_markers()


# Alle Texte im Tagebuch-Fenster, zu einem String verbunden.
func _journal_text() -> String:
	var journal: JournalPanel = _main.get_node("HUD").get_node("%JournalPanel")
	journal.refresh()
	var texts: PackedStringArray = []
	for label: Node in journal.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	return "\n".join(texts)


# Am Anfang steht zuoberst, was man alles zuerst machen muss; allgemeine Quests haben ihren eigenen Abschnitt.
func test_journal_separates_start_quests_from_general_ones() -> void:
	var quest_log: QuestLog = Server.get_state(PLAYER_ID).quest_log
	var before: Dictionary = quest_log.to_dict()
	var start: Array[String] = JournalPanel.TUTORIAL.get_quest_ids()
	assert_gt(start.size(), 4)
	for quest_id: String in start:
		assert_false(GameData.get_quest(quest_id).summary.is_empty(), "%s sagt, was zu tun ist" % quest_id)
	quest_log.load_from_dict({"active": {start[1]: {}, "side_feuerholz": {}}, "completed": [start[0]]})
	var text: String = _journal_text()
	assert_string_contains(text, "Start-Quests (1 von %d)" % start.size())
	assert_string_contains(text, "✓  1. " + GameData.get_quest(start[0]).title)
	assert_string_contains(text, "2. " + GameData.get_quest(start[1]).title)
	assert_string_contains(text, "○  3. %s – %s" % [GameData.get_quest(start[2]).title, GameData.get_quest(start[2]).summary])
	assert_gt(text.find(GameData.get_quest("side_feuerholz").title), text.find("Allgemeine Quests"), "die Nebenquest steht bei den allgemeinen")
	assert_false(text.contains("Erledigt"), "erledigte Start-Quests stehen nur oben")
	assert_false(text.contains("Hauptgeschichte"), "die Hauptgeschichte beginnt mit den Start-Quests")
	quest_log.load_from_dict({"active": {}, "completed": start})
	quest_log.accept(GameData.get_quest("main_2_1"))
	text = _journal_text()
	assert_false(text.contains("Start-Quests"), "nach der Ausbildung ist der Abschnitt weg")
	assert_gt(text.find("Allgemeine Quests"), text.find("Hauptgeschichte"))
	assert_string_contains(text, "✓  " + GameData.get_quest(start[0]).title)
	quest_log.load_from_dict(before)


func _gather(point_name: String) -> RequestResult:
	var point := _node("GatherPoints/" + point_name) as GatherPoint
	await _go_to(point)
	GameData.rules.hit_interval_seconds = 0.0  # ohne Pause zwischen den Schlägen
	var result: RequestResult = Server.request_gather(PLAYER_ID, point)
	while result.ok and point.is_available():
		result = Server.request_gather(PLAYER_ID, point)
	GameData.rules.hit_interval_seconds = _hit_interval
	return result


func _talk(npc_name: String) -> TalkResult:
	var npc := _node("Interactables/" + npc_name) as Npc
	await _go_to(npc)
	return Server.request_talk(PLAYER_ID, npc)


func test_1_gathering_rules() -> void:
	var far_point := _node("GatherPoints/Totholz8") as GatherPoint
	_player.global_position = Vector3(0, 0.1, 8)
	await wait_physics_frames(2)
	assert_false(Server.request_gather(PLAYER_ID, far_point).ok, "zu weit weg wird abgelehnt")

	assert_true((await _gather("Totholz1")).ok)
	assert_eq(_inventory().count("holz"), 2)
	assert_false((await _gather("Totholz1")).ok, "leerer Sammelpunkt gibt nichts")


func test_2_feuerholz_quest() -> void:
	assert_eq(await _markers(), Vector2i(3, 0), "Rüegg, der Bootsverleiher und Ayla (Quests zum Jungwolf) zeigen «!», noch kein Ziel")
	var talk: TalkResult = await _talk("Rueegg")
	assert_eq(talk.offers.filter(func(quest: QuestData) -> bool: return not quest.repeatable).map(func(quest: QuestData) -> String: return quest.id),
		["side_feuerholz", "side_tierfotos"], "Rüegg bietet zwei Quests an (dazu die Job-Schicht Wegpflege)")
	assert_true(Server.request_accept_quest(PLAYER_ID, "side_feuerholz").ok)
	assert_eq(await _markers(), Vector2i(3, 0), "Sammelziel ohne Markierung; Rüegg hat noch die Foto-Aufgabe")
	assert_string_contains(await _journal_text(), "→  Hole Holz im Wäldchen")

	await _gather("Totholz2")
	await _gather("Totholz3")
	assert_eq(_inventory().count("holz"), 6)
	assert_eq(_quests().get_step("side_feuerholz"), 1, "Sammelziel erfüllt")
	assert_eq(await _markers(), Vector2i(3, 1), "die Eule ist jetzt das Ziel")

	await _talk("Eule")
	assert_eq(_quests().get_step("side_feuerholz"), 2, "Holz abgegeben")
	assert_eq(_inventory().count("holz"), 1)

	var fire: Node3D = _node("Interactables/Feuerschale")
	await _go_to(fire)
	assert_eq(await _markers(), Vector2i(3, 1), "die Feuerschale ist jetzt das Ziel")
	(fire.get_node("Interactable") as Interactable).interact(_player)
	assert_eq(_quests().get_step("side_feuerholz"), 3, "Feuer angezündet")
	assert_true(SafetyHints.was_shown("feuer"), "Sicherheitshinweis beim ersten Feuer")
	assert_false(SafetyHints.show_once("feuer"), "kein zweites Mal")

	talk = await _talk("Rueegg")
	assert_true(_quests().is_completed("side_feuerholz"))
	assert_eq(_inventory().count("bretter"), 3, "Belohnung erhalten")
	assert_string_contains(await _journal_text(), "✓  Feuerholz fürs Falkennest")
	assert_eq(await _markers(), Vector2i(4, 0), "die Eule bietet die nächste Quest an")
	assert_string_contains(talk.text, "Gut gemacht")


func test_3_aussicht_quest() -> void:
	var talk: TalkResult = await _talk("Eule")
	assert_eq(talk.offers.size(), 1)
	assert_eq(talk.offers[0].id, "scout_aussicht")
	assert_true(Server.request_accept_quest(PLAYER_ID, "scout_aussicht").ok)

	await _go_to(_node("Interactables/LookoutSign"), Vector3(0, 0.1, 1.4))
	assert_eq(_quests().get_step("scout_aussicht"), 1, "Aussichtspunkt erreicht")
	assert_eq(await _markers(), Vector2i(3, 1), "die Tafel ist jetzt das Ziel")
	(_node("Interactables/LookoutSign").get_node("Interactable") as Interactable).interact(_player)
	assert_eq(_quests().get_step("scout_aussicht"), 2, "Tafel gelesen")

	await _talk("Eule")
	assert_true(_quests().is_completed("scout_aussicht"))
	assert_eq(_inventory().count("seil"), 2)


func test_4_sitzbank_quest() -> void:
	await _talk("Eule")
	assert_false(Server.request_accept_quest(PLAYER_ID, "side_sitzbank").ok, "wer nirgends bauen darf, bekommt keinen Bauauftrag")
	assert_false(_quests().is_active("side_feuerstelle"))
	Server.get_state(PLAYER_ID).account_id = "ich"
	TestPlot.place(get_tree(), "player:ich", Vector3(16, 0, 12))
	assert_true(Server.request_accept_quest(PLAYER_ID, "side_sitzbank").ok)
	for i: int in range(4, 9):
		await _gather("Totholz%d" % i)
	assert_eq(_inventory().count("holz"), 11)

	assert_false(Server.request_craft(PLAYER_ID, "brett").ok, "ohne Werkbank in der Nähe abgelehnt")
	await _go_to(_node("Interactables/Werkbank"), Vector3(1.4, 0.1, 0))
	assert_true(Server.request_craft(PLAYER_ID, "brett").ok)
	assert_true(Server.request_craft(PLAYER_ID, "brett").ok)
	assert_eq(_inventory().count("bretter"), 5)
	assert_eq(_inventory().count("holz"), 7)
	assert_eq(_quests().get_step("side_sitzbank"), 1, "2 Bretter hergestellt")

	var spot: Vector3 = (_main.get_node("World") as GameWorld).ground_position(Vector3(16, 0, 12))
	_player.global_position = spot + Vector3(0, 0.1, 3)
	await wait_physics_frames(4)
	var on_path := Transform3D(Basis(), spot + Vector3(-7, 0, -2.6))
	assert_false(Server.request_build(PLAYER_ID, "sitzbank", on_path).ok, "auf dem Weg abgelehnt")
	var inside := Transform3D(Basis(), spot)
	var built: RequestResult = Server.request_build(PLAYER_ID, "sitzbank", inside)
	assert_true(built.ok, built.message)
	assert_eq(_node("Buildings").get_children().filter(func(node: Node) -> bool: return node.get_meta(&"building_id") == "sitzbank").size(), 1, "Sitzbank steht in der Welt")
	assert_eq(_inventory().count("holz"), 1, "6 Holz verbaut")
	assert_false(Server.request_build(PLAYER_ID, "sitzbank", inside).ok, "Platz ist besetzt / Material fehlt")

	await _talk("Eule")
	assert_true(_quests().is_completed("side_sitzbank"))


func test_5_rewards_count_for_progression() -> void:
	# Drei Quests erledigt: XP, Batzen und Abzeichen kommen vom Server (Konzept 8.2–8.6).
	var progression: Progression = Server.get_state(PLAYER_ID).progression
	var expected_xp: int = 0
	var expected_batzen: int = GameData.progression.start_batzen
	for quest_id: String in ["side_feuerholz", "scout_aussicht", "side_sitzbank"]:
		expected_xp += GameData.get_quest(quest_id).reward_xp
		expected_batzen += GameData.get_quest(quest_id).reward_batzen
	assert_eq(progression.xp_total, expected_xp)
	assert_eq(progression.batzen, expected_batzen)
	assert_eq(progression.get_stat("quests_completed"), 3)
	assert_eq(progression.get_stat("built"), 1)
	assert_gt(progression.get_stat("gathered"), 0)
	assert_true(progression.has_badge("ankunft"), "Abzeichen «Ankunft» für die erste Aufgabe")
	assert_true(progression.has_badge("aussicht"), "Abzeichen für den Aussichtspunkt")
	assert_gt(progression.skill_xp.get("handwerk", 0), 0, "Sitzbank zählt zum Handwerk")
