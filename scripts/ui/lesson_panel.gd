# Kursfenster am Übungsposten: links die Kurse des Themas, rechts der laufende Schritt.
# Falsch ist nie schlimm: Man probiert nochmals. Sind alle Schritte gelöst, gehen die Antworten an den Server.
# Kurse mit Karte (Morsen) haben zwei Modi: Beim Üben steht die Karte neben der Aufgabe, und beim Abspielen und Morsen
# leuchtet darauf der Weg zum Zeichen. Nur beim Empfangen bleibt sie zu, bis man die Lösung hat: Dann geht sie auf und spielt
# das Gehörte nochmals vor. Wer sie vorher selbst öffnet, sieht den Weg schon beim ersten Abspielen. Bei der Prüfung gibt es weder Karte noch Hinweise: Da muss man es wissen oder die
# Karte ausgedruckt haben.
# Vor der ersten Aufgabe steht die Theorie (HandbookPage mit der Kennung des Kurses). Beim Üben kann man sie jederzeit
# nachlesen, bei der Prüfung nicht.
class_name LessonPanel
extends MenuPanel

const DONE_COLOR: Color = Color(0.2, 0.5, 0.2)
const PANEL_WIDTH: float = 960.0
## Breite des Fensters und der Karte zum Kurs (PrintSheet), wenn die Karte neben der Aufgabe steht.
const SHEET_PANEL_WIDTH: float = 1200.0
const SHEET_WIDTH: float = 650.0
const WRONG_COLOR: Color = Color(0.7, 0.25, 0.1)

var topic: String = "erste_hilfe"
## Prüfung statt Üben?
var exam: bool = false

var _lesson: LessonData
var _answers: PackedStringArray = PackedStringArray()
var _mistakes: int = 0
var _list: VBoxContainer
var _card: VBoxContainer
var _morse_card: MorseCard
var _toggle: Button
# Will man die Karte beim Üben sehen? Falsch, sobald man sie selbst ausblendet.
var _wants_card: bool = true
# Ist sie nur für die Lösung aufgegangen? Dann geht sie bei der nächsten Aufgabe wieder zu.
var _card_for_solution: bool = false
var _task: VBoxContainer
var _order: PackedStringArray = PackedStringArray()


func _ready() -> void:
	panel_width = PANEL_WIDTH
	super._ready()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	add_content(row)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(290, 0)
	row.add_child(_list)
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 8)
	_card.hide()
	row.add_child(_card)
	_task = VBoxContainer.new()
	_task.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task.custom_minimum_size = Vector2(0, 420)
	_task.add_theme_constant_override("separation", 8)
	row.add_child(_task)
	# Geschlossen bleibt die Liste, wie sie ist: Neu füllen kostet Zeit und würde bei jeder Entdeckung ruckeln (E-122). Beim Öffnen macht es refresh().
	Client.progression_changed.connect(func() -> void:
		if visible:
			_fill_list())


## Das Fenster zu einem Thema vorbereiten (vom HUD, bevor es aufgeht).
func open_topic(new_topic: String) -> void:
	topic = new_topic
	_lesson = null


func refresh() -> void:
	set_title(tr("Übungsposten: %s") % tr(LessonData.TOPICS[topic]))
	_fill_list()
	if _lesson != null:
		return
	var lessons: Array[LessonData] = GameData.get_lessons(topic)
	for lesson: LessonData in lessons:
		if _times(lesson) == 0:
			start(lesson)
			return
	start(lessons[0])


func start(lesson: LessonData, as_exam: bool = false) -> void:
	_lesson = lesson
	exam = as_exam and not lesson.sheet.is_empty()
	_answers = PackedStringArray()
	_mistakes = 0
	show_sheet(_card.visible)
	if exam or theory() == null:
		_show_step()
	else:
		show_theory()


## Die Theorie zum laufenden Kurs (null = keine).
func theory() -> HandbookPage:
	return GameData.get_handbook_page(_lesson.id) if _lesson != null else null


## Theorie zeigen; der Knopf darunter führt zur laufenden Aufgabe.
func show_theory() -> void:
	show_sheet(false)
	_clear_task()
	_task.add_child(make_label(tr("%s – Theorie") % tr(_lesson.display_name), 22))
	if _answers.is_empty():
		_task.add_child(make_label(_lesson.intro, 16))
	HandbookPanel.add_page_to(_task, theory(), self)
	_add_button(tr("Zu den Aufgaben") if _answers.is_empty() else tr("Zurück zur Aufgabe"), _show_step).grab_focus()


## Der laufende Schritt (null = Kurs fertig).
func current_step() -> LessonStep:
	return _lesson.steps[_answers.size()] if _lesson != null and _answers.size() < _lesson.steps.size() else null


## Eine Antwort geben (auch für Tests). Gibt zurück, ob sie richtig war.
func give_answer(answer: String) -> bool:
	var step: LessonStep = current_step()
	if step == null:
		return false
	if not step.is_right(answer):
		_mistakes += 1
		_show_step(tr("Das stimmt noch nicht – überleg nochmals."))
		return false
	_answers.append(answer)
	if current_step() == null:
		Client.finish_lesson(_lesson.id, _answers, exam)
	_show_solved(step)
	return true


func _times(lesson: LessonData) -> int:
	return Client.get_state().progression.get_stat(LessonData.PREFIX + lesson.id)


func _has_passed_exam(lesson: LessonData) -> bool:
	return Client.get_state().progression.get_stat(LessonData.EXAM_PREFIX + lesson.id) > 0


func _fill_list() -> void:
	if _list == null or Client.get_state() == null:
		return
	for child: Node in _list.get_children():
		child.queue_free()
	for other: String in LessonData.TOPICS:
		var tab := Button.new()
		tab.text = LessonData.TOPICS[other]
		tab.disabled = other == topic
		tab.pressed.connect(func() -> void:
			open_topic(other)
			refresh())
		_list.add_child(tab)
	var book := Button.new()
	book.text = "Pfadibüchlein"
	book.tooltip_text = "Alle Theorie zum Nachlesen"
	book.pressed.connect(func() -> void: Events.handbook_requested.emit(_lesson.id if _lesson != null else ""))
	_list.add_child(book)
	_list.add_child(HSeparator.new())
	var lessons: Array[LessonData] = GameData.get_lessons(topic)
	var done: int = lessons.filter(func(lesson: LessonData) -> bool: return _times(lesson) > 0).size()
	_list.add_child(make_label(tr("%d von %d Kursen geschafft") % [done, lessons.size()], 15))
	for lesson: LessonData in lessons:
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var mark: String = "★ " if _has_passed_exam(lesson) else "✓ " if _times(lesson) > 0 else "○ "
		button.text = mark + tr(lesson.display_name)
		button.clip_text = true
		button.tooltip_text = lesson.intro
		button.pressed.connect(start.bind(lesson))
		_list.add_child(button)


func _clear_task() -> void:
	_show_path("", false, false)
	for child: Node in _task.get_children():
		_task.remove_child(child)
		child.queue_free()


func _show_step(remark: String = "") -> void:
	if _card_for_solution:
		show_sheet(false)
	_clear_task()
	_add_mode_row()
	var step: LessonStep = current_step()
	_task.add_child(make_label(tr("%s – Schritt %d von %d") % [tr(_lesson.display_name), _answers.size() + 1, _lesson.steps.size()], 15))
	if _answers.is_empty() and exam:
		_task.add_child(make_label("Prüfung: Hier gibt es keine Karte und keine Hinweise. Du weisst es auswendig oder hast die Karte ausgedruckt.", 16))
	_add_picture(step)
	_task.add_child(make_label(step.exam_prompt if exam and not step.exam_prompt.is_empty() else step.prompt, 19))
	if not remark.is_empty():
		var wrong: Label = make_label(remark, 16)
		wrong.add_theme_color_override("font_color", WRONG_COLOR)
		_task.add_child(wrong)
	_add_signs(step)
	if not step.received.is_empty() or (step.kind == LessonStep.Kind.MORSE and not exam):
		var playback: MorsePlayback = _add_playback(step.morse_code())
		if playback != null and step.received.is_empty():
			playback.started.connect(_open_card)  # beim Senden macht sie es vor; beim Empfangen würde sie die Lösung verraten
	if step.kind == LessonStep.Kind.MORSE:
		_open_card()
	match step.kind:
		LessonStep.Kind.CHOICE:
			for option: String in _shuffled(step):
				_add_button(option, give_answer.bind(option), true)
		LessonStep.Kind.ORDER:
			_order = PackedStringArray()
			_fill_order(step)
		LessonStep.Kind.TEXT:
			_add_text_field()
		LessonStep.Kind.MORSE:
			_add_morse_key(step)
		LessonStep.Kind.ASSIGN:
			_add_assign_board(step)


func _show_solved(step: LessonStep) -> void:
	_clear_task()
	_add_mode_row()
	_add_picture(step)
	var praise: Label = make_label("Richtig!", 20)
	praise.add_theme_color_override("font_color", DONE_COLOR)
	_task.add_child(praise)
	_task.add_child(make_rich_label(step.explanation, 18))
	var code: String = step.morse_code()
	if not exam and not code.is_empty():
		_add_signs(step)
		var playback: MorsePlayback = _add_playback(code) if step.shown.is_empty() else null
		# Richtig empfangen: Jetzt darf man es sehen. Die Karte geht auf, und das Zeichen kommt nochmals, mit dem Weg darauf.
		var replays: bool = playback != null and not step.received.is_empty()
		if replays and not _card.visible:
			show_sheet(true)
			_card_for_solution = true
		_show_path(code.get_slice(" ", code.get_slice_count(" ") - 1), false, true)
		if replays and is_visible_in_tree():
			playback.start()
	if current_step() != null:
		_add_button(tr("Weiter"), _show_step).grab_focus()
	else:
		var result: String = tr("Prüfung bestanden: %s") if exam else tr("Kurs geschafft: %s")
		_task.add_child(make_label(result % tr(_lesson.display_name), 20))
		if exam:
			_task.add_child(make_label(tr("Fehlversuche: %d") % _mistakes, 16))
			_add_button(tr("Prüfung nochmals machen"), start.bind(_lesson, true))
		else:
			if not _lesson.sheet.is_empty():
				_add_button(tr("Zur Prüfung"), start.bind(_lesson, true))
			_add_button(tr("Kurs nochmals machen"), start.bind(_lesson))


# Kurse mit Karte: oben zwischen Üben und Prüfung wählen (beginnt neu). Die Karte gibt es nur beim Üben.
func _add_mode_row() -> void:
	var row := HFlowContainer.new()  # neben der Karte ist es schmal: Dann rutscht der letzte Knopf auf die nächste Zeile
	row.add_theme_constant_override("h_separation", 8)
	_task.add_child(row)
	if not exam and theory() != null:
		var read := Button.new()
		read.name = "Theory"
		read.text = "Theorie nachlesen"
		read.pressed.connect(show_theory)
		row.add_child(read)
	if _lesson.sheet.is_empty():
		return
	for mode: Array in [[tr("Üben"), false], [tr("Prüfung"), true]]:
		var button := Button.new()
		button.text = mode[0]
		button.disabled = mode[1] == exam
		button.pressed.connect(start.bind(_lesson, mode[1]))
		row.add_child(button)
	if exam:
		return
	_toggle = Button.new()
	_toggle.pressed.connect(func() -> void:
		_wants_card = not _card.visible
		show_sheet(_wants_card))
	row.add_child(_toggle)
	_update_toggle()


func _update_toggle() -> void:
	if is_instance_valid(_toggle) and not _lesson.sheet.is_empty():
		_toggle.text = (tr("%s ausblenden") if _card.visible else tr("%s zeigen")) % tr(PrintSheet.title(_lesson.sheet))


# Vorspielen. Ist die Karte offen, zeigt sie den Weg zu jedem Zeichen. null = in diesem Kurs gibt es nichts zu hören.
func _add_playback(code: String) -> MorsePlayback:
	if code.is_empty() or _lesson.sheet.is_empty():
		return null
	var playback := MorsePlayback.new()
	playback.code = code
	playback.progressed.connect(_show_path)
	_task.add_child(playback)
	return playback


# Übersetzen: Punkte und Striche zum Anklicken, die Karte zeigt den Weg dazu. Bei Flaggen klickt man die Figuren an.
func _add_signs(step: LessonStep) -> void:
	if step.shown.is_empty() or step.picture.begins_with("flagge:"):
		return
	var signs := MorseSigns.new()
	signs.code = step.shown
	signs.clickable = not exam
	signs.picked.connect(_show_picked)
	_task.add_child(signs)


func _show_picked(path: String, is_done: bool) -> void:
	_open_card()
	_show_path(path, false, is_done)


func _open_card() -> void:
	if _wants_card and not _card.visible:
		show_sheet(true)


func _show_path(path: String, is_lit: bool, is_done: bool) -> void:
	if _morse_card != null:
		_morse_card.show_path(path, is_lit, is_done)


## Die Karte zum Kurs neben der Aufgabe zeigen oder wegnehmen. Solange sie da ist, macht die Kursliste Platz.
func show_sheet(open: bool) -> void:
	_card_for_solution = false
	open = open and not exam and not _lesson.sheet.is_empty()
	if open and not _card.visible:
		_fill_card()
	_card.visible = open
	_list.visible = not open
	_update_toggle()
	panel_width = SHEET_PANEL_WIDTH if open else PANEL_WIDTH
	_fit_height()


func _fill_card() -> void:
	for child: Node in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	var path: String = _morse_card.path if _morse_card != null else ""
	var is_done: bool = _morse_card != null and _morse_card.done
	_morse_card = MorseCard.new()
	_morse_card.texture = PrintSheet.texture(_lesson.sheet)
	_morse_card.custom_minimum_size = Vector2(SHEET_WIDTH, SHEET_WIDTH / MorseTree.PAGE.aspect())
	_morse_card.show_path(path, false, is_done)
	_card.add_child(_morse_card)
	_card.add_child(make_label(tr("Zum Drucken öffnet sich dein Browser. Wähle dort «Tatsächliche Grösse» oder 100 %, dann wird die Karte genau A6."), 15))
	var print_button := Button.new()
	print_button.text = tr("Drucken (A6)")
	print_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	print_button.pressed.connect(PrintSheet.open_for_printing.bind(_lesson.sheet))
	_card.add_child(print_button)


func _add_picture(step: LessonStep) -> void:
	if step.picture.is_empty():
		return
	var picture := LessonPicture.new()
	picture.picture = step.picture
	if not exam and not step.shown.is_empty() and step.picture.begins_with("flagge:"):
		picture.clickable = true
		picture.sign_clicked.connect(func(index: int) -> void:
			_show_picked(MorseTree.path_at(step.shown, index), MorseTree.is_letter_end(step.shown, index)))
	_task.add_child(picture)


func _add_button(text: String, action: Callable, wraps: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	if wraps:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(400, 0)
	else:
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_task.add_child(button)
	return button


# Immer gleich gemischt, damit die Antworten nach einem Fehler nicht springen.
func _shuffled(step: LessonStep) -> Array[String]:
	var mixed: Array[String] = step.options.duplicate()
	mixed.sort_custom(func(a: String, b: String) -> bool: return hash(a + step.prompt) < hash(b + step.prompt))
	if step.kind in [LessonStep.Kind.ORDER, LessonStep.Kind.ASSIGN] and mixed == step.options:
		mixed.reverse()
	return mixed


# Reihenfolge: Man klickt die Karten der Reihe nach an; gewählte stehen oben mit Nummer.
func _fill_order(step: LessonStep) -> void:
	for child: Node in _task.get_children():
		if child.has_meta(&"order"):
			_task.remove_child(child)
			child.queue_free()
	for index: int in _order.size():
		var chosen: Label = make_label("%d. %s" % [index + 1, tr(_order[index])], 17)
		chosen.add_theme_color_override("font_color", DONE_COLOR)
		chosen.set_meta(&"order", true)
		_task.add_child(chosen)
	for option: String in _shuffled(step):
		if option in _order:
			continue
		_add_button(option, func() -> void:
			_order.append(option)
			if _order.size() == step.options.size():
				give_answer("|".join(_order))
			else:
				_fill_order(step), true).set_meta(&"order", true)


func _add_assign_board(step: LessonStep) -> void:
	var board := AssignBoard.new()
	board.name = "AssignBoard"
	board.targets = step.targets
	board.colors = step.target_colors
	board.cards = _shuffled(step)
	board.completed.connect(give_answer)
	_task.add_child(board)


func _add_text_field() -> void:
	var field := LineEdit.new()
	field.placeholder_text = "Deine Antwort"
	field.max_length = 40
	field.custom_minimum_size = Vector2(320, 0)
	field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	field.text_submitted.connect(func(text: String) -> void: give_answer(text))
	_task.add_child(field)
	_add_button(tr("Prüfen"), func() -> void: give_answer(field.text))
	field.grab_focus()


func _add_morse_key(step: LessonStep) -> void:
	var shown: Label = make_label(" ", 30)
	var key := MorseKey.new()
	key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var target: String = step.answer.replace(" ", "")
	key.sent.connect(func(code: String) -> void:
		shown.text = code.replace(".", "•").replace("-", "—") + " "
		var plain: String = code.replace(" ", "")
		if target.begins_with(plain):
			_show_key_path(step, plain.length())
		if plain == target:
			give_answer.call_deferred(code)
		elif not target.begins_with(plain):
			_mistakes += 1
			_show_step.call_deferred(tr("Das war ein anderes Zeichen. Kurz = Punkt, lang = Strich. Nochmals von vorne.")))
	key.holding.connect(func(sign_text: String) -> void: _show_held_path(step, key.code.replace(" ", "").length(), sign_text))
	_task.add_child(shown)
	_task.add_child(key)
	_add_button(tr("Neu beginnen"), key.clear)
	key.grab_focus()


# Beim Morsen den Weg der schon richtig gesendeten Signale zeigen (count = alle bisherigen, über alle Buchstaben).
func _show_key_path(step: LessonStep, count: int) -> void:
	for letter: String in step.answer.split(" "):
		if count <= letter.length():
			_show_path(letter.left(count), false, count == letter.length())
			return
		count -= letter.length()


# Während man die Taste drückt, leuchtet schon die Linie zum nächsten Zeichen: zuerst die für Punkt, dann die für Strich.
func _show_held_path(step: LessonStep, count: int, sign_text: String) -> void:
	for letter: String in step.answer.split(" "):
		if count < letter.length():
			_show_path(letter.left(count) + sign_text, true, false)
			return
		count -= letter.length()
