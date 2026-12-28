# Endlose Geschichte im echten Spiel (E-039): Entdeckungsorte ab Kapitel 1, Entdecken durch Hingehen,
# neuer Ort nach dem Erledigen, Episoden ohne Ende nach dem letzten Kapitel, Spielstand, Karte und Tagebuch.
# Gelöst wird über die Server-Anfragen – genau wie Welt-Objekte und Fenster es tun.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const CHAPTER_1: Array[String] = ["main_1_1", "main_1_2", "main_1_3", "main_1_4", "main_1_5", "main_1_6"]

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


func _thread() -> StoryThread:
	return _state().story_thread


func _map() -> MapPanel:
	return _main.get_node("HUD/Root/SideMenus/MapPanel") as MapPanel


## Wimpel auf der Karte: Quest-ID → «schon entdeckt?»
func _map_marks() -> Dictionary:
	var result: Dictionary = {}
	for mark: Dictionary in _map().story_site_marks():
		result[mark["id"]] = mark["known"]
	return result


# Alle Texte im Tagebuch-Fenster, zu einem String verbunden.
func _journal_text() -> String:
	var journal: JournalPanel = _main.get_node("HUD").get_node("%JournalPanel")
	journal.refresh()
	var texts: PackedStringArray = []
	for label: Node in journal.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	return "\n".join(texts)


func _sites() -> StorySites:
	return _main.get_node("World/StorySites") as StorySites


func _complete(quest_ids: Array[String]) -> void:
	_state().quest_log.load_from_dict({"active": {}, "completed": quest_ids})
	Server.start_story(PLAYER_ID)
	await wait_physics_frames(3)  # Orte entstehen am Ende des Bildes


func _place_player(position: Vector3) -> void:
	_player.global_position = position + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(6)


func _go_to(target: Node3D) -> void:
	var away: Vector3 = target.global_basis.z
	away.y = 0.0
	await _place_player(target.global_position + away.normalized() * 1.3)


## Löst eine erfundene Quest Schritt für Schritt (höchstens 15 Schritte).
func _solve(quest_id: String) -> void:
	var quest_log: QuestLog = _state().quest_log
	for attempt: int in 15:
		if not quest_log.is_active(quest_id):
			return
		var objective: QuestObjective = quest_log.get_current_objective(quest_id)
		if objective is GoToObjective:
			var site: Node3D = _sites().get_site(quest_id)
			assert_not_null(site, "Ort steht in der Welt")
			await _place_player(site.global_position)
		elif objective is InteractObjective:
			var target: Interactable = _find_interactable((objective as InteractObjective).interaction_id)
			assert_not_null(target, "Arbeitsstelle am Ort")
			await _go_to(target)
			Server.request_interact(PLAYER_ID, target)
		elif objective is CollectObjective:
			var collect := objective as CollectObjective
			_state().inventory.add(collect.item.id, collect.amount)
			Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
		elif objective is TalkObjective or objective is DeliverObjective:
			var npc: Npc = _find_npc(objective.get("npc_id"))
			assert_not_null(npc, "Figur %s gefunden" % objective.get("npc_id"))
			await _go_to(npc)
			Server.request_talk(PLAYER_ID, npc)
		else:
			fail_test("Unerwarteter Zieltyp %s" % objective.get_type_name())
			return
	fail_test("%s nicht in 15 Schritten gelöst" % quest_id)


func _find_interactable(interaction_id: String) -> Interactable:
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		if (node as Interactable).interaction_id == interaction_id:
			return node
	return null


func _find_npc(npc_id: String) -> Npc:
	for node: Node in get_tree().get_nodes_in_group(Npc.GROUP):
		if (node as Npc).data.id == npc_id:
			return node
	return null


func test_1_nothing_before_chapter_1() -> void:
	assert_true(_thread().open_discoveries.is_empty(), "noch keine Entdeckungsorte")
	assert_true(_map().story_site_marks().is_empty(), "keine Wimpel auf der Karte")
	assert_false(_journal_text().contains("Erlebte Geschichten"), "noch nichts erlebt")
	for quest_id: String in _state().quest_log.get_active_ids():
		assert_false(StoryWeaver.is_generated(quest_id), "keine erfundenen Quests am Anfang")


func test_2_discoveries_appear_after_chapter_1() -> void:
	await _complete(CHAPTER_1)
	assert_eq(_thread().open_discoveries.size(), GameData.story_weaver.config.discovery_count)
	assert_ne(_thread().seed_value, 0, "Startwert gesetzt")
	for number: int in _thread().open_discoveries:
		var quest_id: String = StoryWeaver.discovery_id(_thread().seed_value, number)
		var site: Node3D = _sites().get_site(quest_id)
		assert_not_null(site, "%s steht in der Welt" % quest_id)
		if site != null:
			assert_true(site.visible, "eigener Ort ist sichtbar")
			assert_not_null(site.get_node_or_null("Beacon"), "mit Wimpel")
		assert_false(_state().quest_log.is_active(quest_id), "noch nicht entdeckt")
	for quest_id: String in _state().quest_log.get_active_ids():
		assert_false(quest_id.begins_with("gen_ep_"), "die endlose Geschichte wartet aufs letzte Kapitel")
	var marks: Dictionary = _map_marks()
	assert_eq(marks.size(), GameData.story_weaver.config.discovery_count, "jeder Ort als Wimpel auf der Karte")
	assert_false(true in marks.values(), "unentdeckte Orte zeigen nur «?»")
	# Einmal zeichnen lassen (ohne das Kartenbild zu rechnen) – darf keinen Fehler geben.
	_map().show()
	await wait_process_frames(2)
	_map().hide()


func test_3_discover_solve_and_replace() -> void:
	var number: int = _thread().open_discoveries[0]
	var quest_id: String = StoryWeaver.discovery_id(_thread().seed_value, number)
	var site: Node3D = _sites().get_site(quest_id)
	await _place_player(site.global_position)
	assert_true(_state().quest_log.is_active(quest_id), "Hingehen = entdecken, die Aufgabe beginnt")
	assert_eq(_state().progression.get_stat("places_discovered"), 1)
	assert_true(_map_marks()[quest_id], "entdeckter Ort mit Namen auf der Karte")
	assert_string_contains(_journal_text(), "Entdeckte Orte: 1")
	await _solve(quest_id)
	assert_false(_state().quest_log.is_active(quest_id), "Aufgabe erledigt")
	assert_false(number in _thread().open_discoveries, "erledigter Ort ist weg")
	assert_eq(_thread().open_discoveries.size(), GameData.story_weaver.config.discovery_count,
		"dafür ist anderswo ein neuer entstanden")
	await wait_physics_frames(3)
	assert_null(_sites().get_site(quest_id), "der alte Ort verschwindet aus der Welt")
	var newest: String = StoryWeaver.discovery_id(_thread().seed_value, _thread().next_discovery - 1)
	assert_not_null(_sites().get_site(newest), "der neue Ort steht in der Welt")


func test_4_story_never_ends() -> void:
	var all_main: Array[String] = []
	for chapter: StoryChapterData in GameData.get_story_chapters():
		all_main.append_array(chapter.quest_ids)
	await _complete(all_main)
	for episode: int in 4:
		var quest_id: String = StoryWeaver.episode_id(_thread().seed_value, episode)
		assert_true(_state().quest_log.is_active(quest_id), "Episode %d läuft von selbst" % episode)
		await wait_physics_frames(3)
		assert_not_null(_sites().get_site(quest_id), "Episode %d hat ihren Ort" % episode)
		await _solve(quest_id)
		assert_eq(_thread().episode, episode + 1, "Faden weitergezählt")
	assert_eq(_thread().chronicle.size(), 1, "nach drei Episoden ist eine Geschichte abgeschlossen")
	assert_eq(_state().progression.get_stat("stories_completed"), 1)
	assert_true(_state().quest_log.is_active(StoryWeaver.episode_id(_thread().seed_value, 4)),
		"und die nächste Geschichte geht schon weiter")
	var journal: String = _journal_text()
	assert_string_contains(journal, "Erlebte Geschichten")
	assert_string_contains(journal, _thread().chronicle[0], "Titel der Geschichte im Tagebuch")
	assert_true(_map_marks().get(StoryWeaver.episode_id(_thread().seed_value, 4), false),
		"Ort der laufenden Episode auf der Karte")


func test_5_thread_survives_save_and_load() -> void:
	var restored := PlayerState.new(99, 30)
	restored.load_from_dict(_state().to_dict())
	assert_eq(restored.story_thread.to_dict(), _thread().to_dict(), "Faden im Spielstand")
	var running: String = StoryWeaver.episode_id(_thread().seed_value, _thread().episode)
	assert_true(restored.quest_log.is_active(running), "laufende Episode kommt aus der ID zurück")
	assert_eq(restored.quest_log.get_current_objective(running).description,
		_state().quest_log.get_current_objective(running).description)
	assert_false(JSON.stringify(_state().to_dict()).contains("Geschichte «"),
		"erfundene Texte stehen nicht im Spielstand")
