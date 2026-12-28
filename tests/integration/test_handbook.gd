# Pfadibüchlein: Zu jedem Kurs und jeder Wissensfrage gibt es Theorie, und man kommt von dort hin, wo man sie braucht.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID

var _main: Node3D
var _hud: Hud


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_hud = _main.get_node("HUD")
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func test_every_course_and_question_has_theory() -> void:
	for lesson: LessonData in GameData.get_lessons():
		var page: HandbookPage = GameData.get_handbook_page(lesson.id)
		assert_not_null(page, lesson.id)
		assert_gt(page.text.length(), 200, lesson.id)
	for file: String in GameData.list_resource_files("res://data/knowledge/"):
		assert_not_null(GameData.get_handbook_page_for(file.get_file().get_basename()), file)


func test_book_opens_from_the_pass_and_keeps_its_place() -> void:
	Events.handbook_requested.emit(GameData.get_handbook_page_for("druckverband").id)
	var panel: HandbookPanel = _hud.find_child("HandbookPanel", true, false)
	assert_true(panel.visible)
	assert_eq(panel.page().id, "eh_wunden")
	_hud.close_panel()
	Events.handbook_requested.emit("")
	assert_eq(panel.page().id, "eh_wunden", "ohne Wunschseite geht es dort weiter, wo man war")
	for page: HandbookPage in GameData.get_handbook_pages():
		panel.open_page(page.id)
		panel.refresh()
	_hud.close_panel()


func test_course_starts_with_theory_but_the_exam_does_not() -> void:
	Events.lessons_requested.emit("uebermitteln")
	var panel: LessonPanel = _hud.find_child("LessonPanel", true, false)
	panel.start(GameData.get_lesson("ue_morsen"))
	assert_not_null(_label_with(panel, "Theorie"), "zuerst die Theorie")
	panel.start(GameData.get_lesson("ue_morsen"), true)
	assert_null(panel.find_child("Theory", true, false), "in der Prüfung lässt sich nichts nachlesen")
	_hud.close_panel()


func test_traffic_light_keeps_its_colours_and_takes_the_cards() -> void:
	Events.lessons_requested.emit("erste_hilfe")
	var panel: LessonPanel = _hud.find_child("LessonPanel", true, false)
	panel.start(GameData.get_lesson("eh_notfall"))
	panel._show_step()
	var step: LessonStep = panel.current_step()
	assert_eq(step.kind, LessonStep.Kind.ASSIGN)
	assert_eq(step.targets, ["Rot", "Gelb", "Grün"] as Array[String])
	var board: AssignBoard = panel.find_child("AssignBoard", true, false)
	board.place(step.options[1], 0)
	board.place(step.options[0], 1)
	board.place(step.options[2], 2)
	await wait_process_frames(2)
	assert_eq(panel.current_step(), step, "vertauscht: nochmals")
	board = panel.find_child("AssignBoard", true, false)
	for index: int in 3:
		board.place(step.options[index], index)
	await wait_process_frames(2)
	assert_ne(panel.current_step(), step, "richtig zugeordnet")
	_hud.close_panel()


func test_emergency_call_has_the_right_order() -> void:
	var steps: Array[LessonStep] = GameData.get_lesson("eh_notfall").steps
	var starts: Array = steps[-1].options.map(func(text: String) -> String: return text.get_slice(" ", 0))
	assert_eq(starts, ["Wo", "Wer", "Was", "Wie", "Warten"])


func _label_with(panel: Node, text: String) -> Label:
	for label: Label in panel.find_children("*", "Label", true, false):
		if text in label.text:
			return label
	return null
