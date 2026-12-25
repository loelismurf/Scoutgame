# Kursfenster am Übungsposten: links die Kurse des Themas, rechts der laufende Schritt.
# Falsch ist nie schlimm: Man probiert nochmals. Sind alle Schritte gelöst, gehen die Antworten an den Server.
class_name LessonPanel
extends MenuPanel

const DONE_COLOR: Color = Color(0.2, 0.5, 0.2)
const WRONG_COLOR: Color = Color(0.7, 0.25, 0.1)

var topic: String = "erste_hilfe"

var _lesson: LessonData
var _answers: PackedStringArray = PackedStringArray()
var _list: VBoxContainer
var _task: VBoxContainer
var _order: PackedStringArray = PackedStringArray()


func _ready() -> void:
	panel_width = 960.0
	super._ready()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	add_content(row)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(290, 0)
	row.add_child(_list)
	_task = VBoxContainer.new()
	_task.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task.custom_minimum_size = Vector2(0, 420)
	_task.add_theme_constant_override("separation", 8)
	row.add_child(_task)
	Client.progression_changed.connect(_fill_list)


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


func start(lesson: LessonData) -> void:
	_lesson = lesson
	_answers = PackedStringArray()
	_show_step()


## Der laufende Schritt (null = Kurs fertig).
func current_step() -> LessonStep:
	return _lesson.steps[_answers.size()] if _lesson != null and _answers.size() < _lesson.steps.size() else null


## Eine Antwort geben (auch für Tests). Gibt zurück, ob sie richtig war.
func give_answer(answer: String) -> bool:
	var step: LessonStep = current_step()
	if step == null:
		return false
	if not step.is_right(answer):
		_show_step(tr("Das stimmt noch nicht – überleg nochmals."))
		return false
	_answers.append(answer)
	if current_step() == null:
		Client.finish_lesson(_lesson.id, _answers)
	_show_solved(step)
	return true


func _times(lesson: LessonData) -> int:
	return Client.get_state().progression.get_stat(LessonData.PREFIX + lesson.id)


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
	_list.add_child(HSeparator.new())
	var lessons: Array[LessonData] = GameData.get_lessons(topic)
	var done: int = lessons.filter(func(lesson: LessonData) -> bool: return _times(lesson) > 0).size()
	_list.add_child(make_label(tr("%d von %d Kursen geschafft") % [done, lessons.size()], 15))
	for lesson: LessonData in lessons:
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = ("✓ " if _times(lesson) > 0 else "○ ") + tr(lesson.display_name)
		button.clip_text = true
		button.tooltip_text = lesson.intro
		button.pressed.connect(start.bind(lesson))
		_list.add_child(button)


func _clear_task() -> void:
	for child: Node in _task.get_children():
		_task.remove_child(child)
		child.queue_free()


func _show_step(remark: String = "") -> void:
	_clear_task()
	var step: LessonStep = current_step()
	_task.add_child(make_label(tr("%s – Schritt %d von %d") % [tr(_lesson.display_name), _answers.size() + 1, _lesson.steps.size()], 15))
	if _answers.is_empty():
		_task.add_child(make_label(_lesson.intro, 16))
	_add_picture(step)
	_task.add_child(make_label(step.prompt, 19))
	if not remark.is_empty():
		var wrong: Label = make_label(remark, 16)
		wrong.add_theme_color_override("font_color", WRONG_COLOR)
		_task.add_child(wrong)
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


func _show_solved(step: LessonStep) -> void:
	_clear_task()
	_add_picture(step)
	var praise: Label = make_label("Richtig!", 20)
	praise.add_theme_color_override("font_color", DONE_COLOR)
	_task.add_child(praise)
	_task.add_child(make_label(step.explanation, 18))
	if current_step() != null:
		_add_button(tr("Weiter"), _show_step).grab_focus()
	else:
		_task.add_child(make_label(tr("Kurs geschafft: %s") % tr(_lesson.display_name), 20))
		_add_button(tr("Kurs nochmals machen"), start.bind(_lesson))


func _add_picture(step: LessonStep) -> void:
	if step.picture.is_empty():
		return
	var picture := LessonPicture.new()
	picture.picture = step.picture
	_task.add_child(picture)


func _add_button(text: String, action: Callable, wraps: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	if wraps:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(560, 0)
	else:
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_task.add_child(button)
	return button


# Immer gleich gemischt, damit die Antworten nach einem Fehler nicht springen.
func _shuffled(step: LessonStep) -> Array[String]:
	var mixed: Array[String] = step.options.duplicate()
	mixed.sort_custom(func(a: String, b: String) -> bool: return hash(a + step.prompt) < hash(b + step.prompt))
	if step.kind == LessonStep.Kind.ORDER and mixed == step.options:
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
		if plain == target:
			give_answer.call_deferred(code)
		elif not target.begins_with(plain):
			_show_step.call_deferred(tr("Das war ein anderes Zeichen. Kurz = Punkt, lang = Strich. Nochmals von vorne.")))
	_task.add_child(shown)
	_task.add_child(key)
	_add_button(tr("Neu beginnen"), key.clear)
	key.grab_focus()
