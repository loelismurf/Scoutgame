# Pfadi-Pass (E-157): Wissensfragen beantwortet man bei der Figur, die sie abnimmt. Der Pass sagt, zu wem, und ein Zeiger führt hin.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID

var _main: Node3D
var _hud: Hud
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false


func after_all() -> void:
	SaveSession.enabled = true


func before_each() -> void:
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_hud = _main.get_node("HUD")
	_player = _main.get_node("Player")
	await wait_physics_frames(6)


func after_each() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()


func _npc(npc_id: String) -> Npc:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id and npc.is_visible_in_tree():
			return npc
	return null


func _go_to(npc: Npc) -> void:
	_player.global_position = npc.global_position + npc.global_basis.z * -1.3
	await wait_physics_frames(3)


func test_everyone_who_signs_lives_in_the_valley() -> void:
	for file: String in GameData.list_resource_files("res://data/knowledge/"):
		var knowledge := load(file) as KnowledgeData
		assert_not_null(_npc(knowledge.examiner), "%s: %s ist von Anfang an im Tal" % [knowledge.id, knowledge.examiner])


func test_answer_only_at_the_right_person() -> void:
	var knowledge: KnowledgeData = GameData.get_knowledge("sos")
	var progression: Progression = Server.get_state(PLAYER_ID).progression
	await _go_to(_npc("npc_eule"))
	assert_false(Server.request_answer(PLAYER_ID, "sos", knowledge.correct).ok, "die Eule nimmt das nicht ab")
	await _go_to(_npc(knowledge.examiner))
	assert_false(Server.request_answer(PLAYER_ID, "sos", (knowledge.correct + 1) % 3).ok, "falsch")
	assert_eq(progression.get_stat("wissen:sos"), 0)
	assert_false(Server.request_answer(PLAYER_ID, "sos", 9).ok)
	assert_false(Server.request_answer(PLAYER_ID, "gibt_es_nicht", 0).ok)
	var later: KnowledgeData = GameData.get_knowledge("massstab")
	assert_eq(later.examiner, knowledge.examiner)
	assert_false(Server.request_answer(PLAYER_ID, later.id, later.correct).ok, "gehört nicht zur Wolfstufe")
	assert_true(Server.request_answer(PLAYER_ID, "sos", knowledge.correct).ok)
	assert_eq(progression.get_stat("wissen:sos"), 1)


func test_dialog_asks_and_signs() -> void:
	var eule: Npc = _npc("npc_eule")
	await _go_to(eule)
	Client.talk(eule)
	await wait_process_frames(2)
	var dialog := _hud.get_open_panel() as DialogPanel
	assert_not_null(dialog)
	(dialog.find_child("SignPass", true, false) as Button).pressed.emit()
	var progression: Progression = Client.get_state().progression
	var asked: KnowledgeData = PassExam.open_questions(progression, "npc_eule")[0]
	var before: int = PassExam.open_questions(progression, "npc_eule").size()
	(dialog.find_child("Answer%d" % ((asked.correct + 1) % 3), true, false) as Button).pressed.emit()
	assert_eq(PassExam.open_questions(progression, "npc_eule").size(), before, "falsch: keine Unterschrift")
	(dialog.find_child("Answer%d" % asked.correct, true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_eq(PassExam.open_questions(progression, "npc_eule").size(), before - 1)
	assert_true(dialog.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == asked.explanation), "Erklärung")
	assert_null(dialog.find_child("Answer0", true, false), "zuerst die Erklärung, dann weiter")


func test_pass_leads_to_the_person() -> void:
	var markers := get_tree().get_first_node_in_group(QuestMarkers.GROUP) as QuestMarkers
	var pass_panel := _hud.find_child("ProfilePanel", true, false) as ProfilePanel
	_hud.open_panel(pass_panel)
	pass_panel.show_badge("wolf_samariter")
	var asks: Array[Node] = pass_panel.find_children("Ask", "Button", true, false)
	assert_false(asks.is_empty())
	(asks[0] as Button).pressed.emit()
	assert_true(pass_panel.find_children("Answer*", "Button", true, false).is_empty(), "im Pass wird nichts beantwortet")
	assert_ne(markers.guided_npc, "")
	var person: Npc = _npc(markers.guided_npc)
	assert_has(markers.pointer_targets(), person, "ein Zeiger führt hin")
	await _go_to(person)
	Client.talk(person)
	assert_eq(markers.guided_npc, "", "angekommen: Zeiger weg")
