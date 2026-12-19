# Dialogfenster: zeigt, was eine Figur sagt, und bietet Quests zum Annehmen an.
# Gefüllt mit einer TalkResult-Antwort des Servers (über Events.dialog_requested).
class_name DialogPanel
extends MenuPanel

var _talk: TalkResult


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
	var bye := Button.new()
	bye.text = "Tschüss!"
	bye.pressed.connect(close_requested.emit)
	add_content(bye)


func _on_accept_pressed(quest_id: String) -> void:
	var result: RequestResult = Server.request_accept_quest(Server.LOCAL_PLAYER_ID, quest_id)
	if result.ok:
		close_requested.emit()
