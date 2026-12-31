# Dialogfenster: zeigt, was eine Figur sagt, und bietet Quests zum Annehmen an.
# Gefüllt mit einer TalkResult-Antwort des Servers (über Events.dialog_requested).
class_name DialogPanel
extends MenuPanel

## «Laden ansehen» wurde gedrückt – das HUD öffnet das Laden-Fenster.
signal shop_requested(shop_id: String)

var _talk: TalkResult
# Holt man sich gerade Unterschriften für den Pfadi-Pass? Dann zeigt das Fenster Frage um Frage.
var _in_exam: bool = false
# Eben richtig beantwortet: Die Erklärung bleibt stehen, bis man weitergeht.
var _answered: KnowledgeData = null
var _asked: KnowledgeData = null
# Zuletzt gesprochene Frage oder Erklärung (Pfadi-Pass).
var _spoken: String = ""


func _ready() -> void:
	super()
	Client.request_finished.connect(_on_request_finished)


func show_talk(talk: TalkResult) -> void:
	_talk = talk
	_in_exam = false
	_answered = null
	_spoken = ""
	refresh()


func refresh() -> void:
	clear_content()
	if _talk == null:
		return
	set_title(_talk.npc_name)
	if _in_exam:
		_fill_exam()
		return
	add_content(make_label(InputNames.fill(_talk.text)))
	_add_repeat_button()
	for quest: QuestData in _talk.offers:
		var button := Button.new()
		button.text = tr("Aufgabe annehmen: %s") % quest.title
		button.pressed.connect(_on_accept_pressed.bind(quest.id))
		add_content(button)
	if _talk.choose_pfadiname:
		_add_pfadiname_choice()
	if not _talk.knot_exam.is_empty():
		var show_knot := Button.new()
		show_knot.text = tr("Knoten zeigen: %s") % tr(GameData.get_knot(_talk.knot_exam).display_name)
		show_knot.pressed.connect(func() -> void: Events.knot_exam_requested.emit(_talk.knot_exam))
		add_content(show_knot)
	if _talk.companion == "come":
		var come := Button.new()
		come.text = tr("%s, kommst du mit?") % _talk.npc_name
		come.tooltip_text = tr("Begleiter helfen bei Koop-Missionen, wenn du allein spielst.")
		come.pressed.connect(func() -> void:
			Client.companion("come", _talk.npc_id)
			close_requested.emit())
		add_content(come)
	elif _talk.companion == "dismiss":
		var dismiss := Button.new()
		dismiss.text = "Danke, du kannst zurück."
		dismiss.pressed.connect(func() -> void:
			Client.companion("dismiss")
			close_requested.emit())
		add_content(dismiss)
	var open: int = PassExam.open_questions(Client.get_state().progression, _talk.npc_id).size() if _talk.signs_pass else 0
	if open > 0:
		var sign_pass := Button.new()
		sign_pass.name = "SignPass"
		sign_pass.text = tr("Unterschrift für den Pfadi-Pass holen (%d offen)") % open
		sign_pass.pressed.connect(func() -> void:
			_in_exam = true
			refresh())
		add_content(sign_pass)
	if not _talk.shop_id.is_empty():
		var shop_button := Button.new()
		shop_button.text = "Laden ansehen"
		shop_button.pressed.connect(func() -> void: shop_requested.emit(_talk.shop_id))
		add_content(shop_button)
	if not _talk.host_id.is_empty():
		var camps := Button.new()
		camps.text = "Offene Lager ansehen"
		camps.pressed.connect(func() -> void: Events.open_camps_requested.emit(_talk.host_id))
		add_content(camps)
	var bye := Button.new()
	bye.text = "Tschüss!"
	bye.pressed.connect(close_requested.emit)
	add_content(bye)


# Pfadi-Pass: Die Figur stellt eine Frage nach der anderen und unterschreibt, was stimmt. Der Server prüft (Server.request_answer).
func _fill_exam() -> void:
	if _answered != null:
		add_content(make_label("✓ " + tr(_answered.answers[_answered.correct]), 18))
		add_content(make_label(_answered.explanation))
		_speak(_answered.explanation)
		add_content(make_label(tr("%s unterschreibt in deinem Pfadi-Pass.") % tr(_talk.npc_name), 15))
	var open: Array[KnowledgeData] = PassExam.open_questions(Client.get_state().progression, _talk.npc_id)
	if _answered != null and not open.is_empty():
		_add_exam_button(tr("Nächste Frage (%d offen)") % open.size(), func() -> void:
			_answered = null
			refresh())
	elif not open.is_empty():
		_asked = open[0]
		add_content(make_label(_asked.question, 19))
		_speak(_asked.question)
		for index: int in _asked.answers.size():
			_add_exam_button(tr(_asked.answers[index]), Client.answer.bind(_asked.id, index)).name = "Answer%d" % index
		var page: HandbookPage = GameData.get_handbook_page_for(_asked.id)
		if page != null:
			_add_exam_button(tr("Im Pfadibüchlein nachlesen: %s") % tr(page.title), Events.handbook_requested.emit.bind(page.id)).flat = true
	_add_exam_button(tr("Danke, das reicht für heute."), close_requested.emit)


# Beim Pfadi-Pass spricht die Figur jede Frage und Erklärung einmal, auch wenn das Fenster neu gefüllt wird.
func _speak(text: String) -> void:
	if text != _spoken:
		_spoken = text
		Voices.say(_talk.npc_id, _talk.npc_name, text)


func _add_repeat_button() -> void:
	if Voices.clips_for(Voices.voice_of(_talk.npc_id, _talk.npc_name), _talk.text).is_empty() or not Voices.is_audible():
		return
	var repeat := Button.new()
	repeat.name = "Repeat"
	repeat.text = "Nochmals anhören"
	repeat.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	repeat.pressed.connect(Voices.repeat)
	add_content(repeat)


func _add_exam_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action)
	add_content(button)
	return button


# Taufe: alle erlaubten Pfadinamen als Knöpfe (Liste in data/story/pfadinamen.tres).
func _add_pfadiname_choice() -> void:
	add_content(make_label("Welcher Pfadiname passt zu dir?", 18))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for pfadiname: String in GameData.pfadinamen.names:
		var button := Button.new()
		button.text = pfadiname
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			Client.choose_pfadiname(pfadiname)
			close_requested.emit())
		grid.add_child(button)
	add_content(grid)


func _on_accept_pressed(quest_id: String) -> void:
	Client.accept_quest(quest_id)


# Antwort des Servers: angenommen → Fenster schliessen.
func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action == &"accept_quest" and ok and visible:
		close_requested.emit()
	elif action == &"answer" and ok and _in_exam:
		_answered = _asked
		refresh()
