# Minispiele im echten Spiel: Knoten an der Knotentafel (Server prüft die Reihenfolge), Knotenkunde,
# Karte (Bild aus dem Gelände, Ziele), Kompass und Kompass-Rätsel ohne Zielmarkierung.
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


func _go_to(target: Node3D) -> void:
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func test_1_knot_data_is_consistent() -> void:
	var knots: Array[KnotData] = GameData.get_all_knots()
	assert_eq(knots.size(), 20, "15 Knoten und 5 Bünde")
	assert_eq(knots.filter(func(knot: KnotData) -> bool: return knot.is_lashing).size(), 5, "davon 5 Bünde")
	for index: int in knots.size():
		var knot: KnotData = knots[index]
		assert_eq(knot.order_index, index + 1, "%s: Reihenfolge" % knot.id)
		for needed: String in knot.needs:
			assert_true(GameData.get_knot(needed) != null and GameData.get_knot(needed).order_index < knot.order_index, "%s: Vorwissen steht weiter oben" % knot.id)
		assert_eq(knot.point_labels.size(), knot.points.size(), "%s: jeder Punkt hat einen Text" % knot.id)
		assert_eq(knot.step_texts.size(), knot.order.size(), "%s: jeder Schritt hat eine Anleitung" % knot.id)
		var sorted: Array = Array(knot.order)
		sorted.sort()
		assert_eq(sorted, range(knot.points.size()), "%s: jeder Punkt genau einmal" % knot.id)


func test_2_tie_knots_at_the_table() -> void:
	var order: PackedInt32Array = GameData.get_knot("samariterknoten").order
	assert_false(Server.request_tie_knot(PLAYER_ID, "samariterknoten", order).ok, "nur an der Knotentafel")
	await _go_to(_main.get_node("World/Interactables/KnotTableHeim"))
	assert_false(Server.request_tie_knot(PLAYER_ID, "kreuzbund", GameData.get_knot("kreuzbund").order).ok,
		"Mastwurf erst nach den Knoten davor")
	var wrong: PackedInt32Array = order.duplicate()
	wrong.reverse()
	assert_false(Server.request_tie_knot(PLAYER_ID, "samariterknoten", wrong).ok, "falsche Reihenfolge hält nicht")
	var xp_before: int = _state().progression.xp_total
	assert_true(Server.request_tie_knot(PLAYER_ID, "samariterknoten", order).ok)
	assert_eq(_state().progression.get_stat("knots_learned"), 1)
	assert_gt(_state().progression.xp_total, xp_before, "XP für den Knoten")
	assert_true(Server.request_tie_knot(PLAYER_ID, "samariterknoten", order).ok, "nochmals üben geht")
	assert_eq(_state().progression.get_stat("knots_learned"), 1, "gelernt zählt nur einmal")


func test_3_all_knots_and_badge() -> void:
	for knot: KnotData in GameData.get_all_knots():
		assert_true(Server.request_tie_knot(PLAYER_ID, knot.id, knot.order).ok, knot.id)
	assert_eq(_state().progression.get_stat("knots_learned"), 20)
	assert_true(_state().progression.has_badge("knoten_8"), "Abzeichen für alle Knoten")


func test_3b_learned_knots_stay_open() -> void:
	var state := PlayerState.new(99, 10)
	state.progression.add_stat("knot:kreuzbund")
	assert_true(Server.is_knot_unlocked(state, GameData.get_knot("kreuzbund")), "schon gelernt, bleibt offen")
	assert_false(Server.is_knot_unlocked(state, GameData.get_knot("kreisbund")), "Bünde brauchen Mastwurf und Brezel")
	assert_true(Server.is_knot_unlocked(state, GameData.get_knot("palstek")), "die meisten Knoten sind frei wählbar")


func test_4_knot_panel_drives_the_board() -> void:
	var panel: KnotPanel = _main.get_node("HUD/Root/Menus/KnotPanel")
	Events.knots_requested.emit()
	await wait_process_frames(2)
	assert_true(panel.visible, "Knotentafel öffnet das Fenster")
	panel.select_knot("achterknoten")
	var board: KnotBoard = panel.get_board()
	var knot: KnotData = GameData.get_knot("achterknoten")
	var wrong_point: int = knot.order[1]
	assert_false(board.choose_point(wrong_point), "falscher Punkt")
	assert_eq(board.sequence.size(), 0)
	var before: int = _state().progression.get_stat("knot:achterknoten")
	for point: int in knot.order:
		assert_true(board.choose_point(point))
	assert_true(board.is_finished())
	assert_eq(_state().progression.get_stat("knot:achterknoten"), before + 1, "Fenster schickt den Knoten an den Server")
	(_main.get_node("HUD") as Hud).close_panel()


func test_5_knotenkunde_quest() -> void:
	var quest: QuestData = GameData.get_quest("side_knotenkunde")
	assert_eq(quest.required_quests, ["main_1_5"] as Array[String])
	_state().quest_log.load_from_dict({"completed": ["main_1_3"]})
	assert_false(_state().quest_log.can_accept(quest), "zuerst das Feuer mit der Eule")
	_state().quest_log.load_from_dict({"completed": ["main_1_3", "main_1_5"]})
	assert_true(_state().quest_log.accept(quest))
	for knot_id: String in ["samariterknoten", "achterknoten", "mastwurf"]:
		Server.request_tie_knot(PLAYER_ID, knot_id, GameData.get_knot(knot_id).order)
	assert_eq(_state().quest_log.get_step("side_knotenkunde"), 3, "drei Knoten geknüpft, jetzt zur Eule")


func test_5b_show_the_eule_a_knot() -> void:
	var eule: Npc = null
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == "npc_eule" and npc.is_visible_in_tree():
			eule = npc
	await _go_to(eule)
	var talk: TalkResult = Server.request_talk(PLAYER_ID, eule)
	assert_has(["samariterknoten", "achterknoten", "mastwurf"], talk.knot_exam, "die Eule wählt einen der drei Knoten")
	assert_string_contains(talk.text, "Zeig mal", "sie spricht von der laufenden Aufgabe, nicht vom Wetter")
	var knot: KnotData = GameData.get_knot(talk.knot_exam)
	var other: String = "mastwurf" if knot.id != "mastwurf" else "achterknoten"
	assert_false(Server.request_show_knot(PLAYER_ID, other, GameData.get_knot(other).order).ok, "nur der gewünschte Knoten zählt")
	var panel: KnotPanel = _main.get_node("HUD/Root/Menus/KnotPanel")
	Events.knot_exam_requested.emit(knot.id)
	await wait_process_frames(2)
	assert_true(panel.visible)
	assert_false(panel._buttons.visible, "kein Tipp in der Prüfung")
	# Fenster zu, ohne etwas zu zeigen: nichts geschafft, und die Eule fragt wieder danach.
	watch_signals(Events)
	for close: Callable in [(_main.get_node("HUD") as Hud).close_panel, panel.close_requested.emit]:
		Events.knot_exam_requested.emit(knot.id)
		panel.get_board().choose_point(knot.order[0])
		close.call()
		assert_false(panel.visible)
		assert_signal_emitted(Events, "system_message", "man erfährt, dass die Prüfung noch offen ist")
		assert_eq(_state().quest_log.get_step("side_knotenkunde"), 3, "nicht bestanden")
		assert_eq(_state().quest_log.get_progress("side_knotenkunde"), 0)
		talk = Server.request_talk(PLAYER_ID, eule)
		assert_false(talk.knot_exam.is_empty(), "die Eule verlangt die Prüfung weiterhin")
		knot = GameData.get_knot(talk.knot_exam)
	Events.knot_exam_requested.emit(knot.id)
	await wait_process_frames(2)
	panel.get_board().choose_point(knot.order[-1])
	assert_false(panel.visible, "ein falscher Griff beendet die Prüfung")
	assert_eq(_state().quest_log.get_progress("side_knotenkunde"), KnotExamObjective.MUST_PRACTISE)

	talk = Server.request_talk(PLAYER_ID, eule)
	assert_eq(talk.knot_exam, "", "zuerst üben")
	assert_string_contains(talk.text, "Knotentafel")
	assert_string_contains(talk.text, "nochmals sehen", "in eigenen Worten: die Prüfung ist nicht geschafft")
	await _go_to(_main.get_node("World/Interactables/KnotTableHeim"))
	Server.request_tie_knot(PLAYER_ID, knot.id, knot.order)
	assert_eq(_state().quest_log.get_progress("side_knotenkunde"), 0, "geübt")
	await _go_to(eule)
	talk = Server.request_talk(PLAYER_ID, eule)
	Events.knot_exam_requested.emit(talk.knot_exam)
	await wait_process_frames(2)
	for point: int in GameData.get_knot(talk.knot_exam).order:
		panel.get_board().choose_point(point)
	assert_true(_state().quest_log.is_completed("side_knotenkunde"), "geschafft")
	(_main.get_node("HUD") as Hud).close_panel()
	Events.knots_requested.emit()
	await wait_process_frames(2)
	assert_true(panel._buttons.visible, "danach ist es wieder die normale Knotentafel")
	(_main.get_node("HUD") as Hud).close_panel()


func test_5c_print_page_of_a_knot() -> void:
	var knots: Array[KnotData] = [GameData.get_knot("palstek")]
	var picture := Image.create_empty(12, 8, false, Image.FORMAT_RGB8)
	var pictures: Array[Image] = []
	for step: int in knots[0].order.size():
		pictures.append(picture)
	var folder: String = "user://test_druck/"
	var page: String = KnotPrint.write_page(knots, [KnotPrint.section_html(knots[0], pictures)], folder)
	var html: String = FileAccess.get_file_as_string(page)
	assert_eq(html.count("<li>"), knots[0].order.size(), "jeder Schritt steht da")
	assert_eq(html.count("data:image/jpeg"), knots[0].order.size(), "jeder Schritt hat ein Bild")
	for text: String in knots[0].step_texts:
		assert_string_contains(html, text.xml_escape())
	DirAccess.remove_absolute(page)
	DirAccess.remove_absolute(folder)


func test_6_map_and_compass() -> void:
	var small := GameData.map.duplicate() as MapData
	small.resolution = 48
	var world: GameWorld = _main.get_node("World")
	var image: Image = MapImage.build(world.streamer.sampler, small)
	assert_eq(image.get_size(), Vector2i(48, 48))
	assert_almost_eq(MapImage.bearing(Vector3.ZERO, Vector3(0, 0, -10)), 0.0, 0.01, "Norden = −z")
	assert_almost_eq(MapImage.bearing(Vector3.ZERO, Vector3(10, 0, 0)), 90.0, 0.01, "Osten = +x")
	assert_almost_eq(MapImage.heading_of(Vector3(0, 0, 1)), 180.0, 0.01, "Süden")
	var panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	_state().quest_log.load_from_dict({"active": {"main_3_1": {"step": 1, "progress": 0}}})
	assert_eq(panel.quest_targets().size(), 1, "das Wegzeichen ist auf der Karte markiert")
	var compass: CompassStrip = _main.get_node("HUD").find_child("CompassStrip", true, false)
	assert_false(compass.visible, "ohne Kompass kein Kompassband")
	_state().inventory.add("kompass", 1)
	await wait_process_frames(2)
	assert_true(compass.visible, "mit Kompass sichtbar")


func test_7_bearings_in_chapter_3_match_the_world() -> void:
	var w1: Vector3 = _main.get_node("World/Interactables/Wegzeichen1").global_position
	var w2: Vector3 = _main.get_node("World/Interactables/Wegzeichen2").global_position
	var w3: Vector3 = _main.get_node("World/Interactables/Wegzeichen3").global_position
	var text_2: String = GameData.get_quest("main_3_2").offer_text
	var text_3: String = GameData.get_quest("main_3_3").offer_text
	assert_string_contains(text_2, "%d°" % roundi(MapImage.bearing(w1, w2)), "Peilung Zeichen 1 → 2")
	assert_string_contains(text_3, "%d°" % roundi(MapImage.bearing(w2, w3)), "Peilung Zeichen 2 → 3")
	var goal_2 := GameData.get_quest("main_3_2").objectives[0] as GoToObjective
	var goal_3 := GameData.get_quest("main_3_3").objectives[0] as GoToObjective
	assert_eq(goal_2.compass_bearing, roundi(MapImage.bearing(w1, w2)), "eingestellte Peilung 1 → 2")
	assert_eq(goal_3.compass_bearing, roundi(MapImage.bearing(w2, w3)), "eingestellte Peilung 2 → 3")


func test_8_compass_puzzle_has_no_marker_until_the_hint() -> void:
	var markers: QuestMarkers = _main.get_node("QuestMarkers")
	var panel: MapPanel = _main.get_node("HUD/Root/SideMenus/MapPanel")
	var compass: CompassStrip = _main.get_node("HUD").find_child("CompassStrip", true, false)
	_state().quest_log.load_from_dict({"active": {"main_3_2": {"step": 0, "progress": 0}}})
	markers.refresh()
	assert_gt(GameData.get_quest("main_3_2").objectives[0].marker_delay_seconds, 0.0, "Rätsel-Ziel")
	assert_eq(markers.count_markers().y, 0, "kein «▼» über dem Fuchsbau")
	assert_eq(panel.quest_targets().size(), 0, "kein Kreis auf der Karte")
	assert_eq(compass.target_bearing(), 222, "der Kompass zeigt die Peilung")

	markers.reveal_now("main_3_2", 0)  # so, als wäre die Wartezeit vorbei
	assert_eq(markers.count_markers().y, 1, "nach der Wartezeit: Markierung als Hilfe")
	assert_eq(panel.quest_targets().size(), 1, "… auch auf der Karte")

	_state().quest_log.load_from_dict({"active": {"main_3_1": {"step": 1, "progress": 0}}})
	markers.refresh()
	assert_eq(markers.count_markers().y, 1, "normale Ziele sind sofort markiert")
	assert_eq(compass.target_bearing(), -1, "ohne Peilung keine Marke")
