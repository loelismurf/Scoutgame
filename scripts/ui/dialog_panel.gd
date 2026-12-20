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
	add_content(make_label(_talk.text))
	for quest: QuestData in _talk.offers:
		var button := Button.new()
		button.text = "Aufgabe annehmen: %s" % quest.title
		button.pressed.connect(_on_accept_pressed.bind(quest.id))
		add_content(button)
	if not _talk.shop_id.is_empty():
		var shop_button := Button.new()
		shop_button.text = "Laden ansehen"
		shop_button.pressed.connect(func() -> void: shop_requested.emit(_talk.shop_id))
		add_content(shop_button)
	var bye := Button.new()
	bye.text = "Tschüss!"
	bye.pressed.connect(close_requested.emit)
	add_content(bye)


func _on_accept_pressed(quest_id: String) -> void:
	Client.accept_quest(quest_id)


# Antwort des Servers: angenommen → Fenster schliessen.
func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action == &"accept_quest" and ok and visible:
		close_requested.emit()
