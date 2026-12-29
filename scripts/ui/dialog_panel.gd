# Dialogfenster: zeigt, was eine Figur sagt, und bietet Quests zum Annehmen an.
# Gefüllt mit einer TalkResult-Antwort des Servers (über Events.dialog_requested).
class_name DialogPanel
extends MenuPanel

## «Laden ansehen» wurde gedrückt – das HUD öffnet das Laden-Fenster.
signal shop_requested(shop_id: String)

var _talk: TalkResult


func _ready() -> void:
	super()
	Client.request_finished.connect(_on_request_finished)


func show_talk(talk: TalkResult) -> void:
	_talk = talk
	refresh()


func refresh() -> void:
	clear_content()
	if _talk == null:
		return
	set_title(_talk.npc_name)
	add_content(make_label(InputNames.fill(_talk.text)))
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
