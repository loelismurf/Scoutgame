# Fenster «Rückmeldung»: Art wählen, Text schreiben, abschicken. Speichern tut der Server (FeedbackService).
class_name FeedbackPanel
extends MenuPanel

var _kind: String = "fehler"
var _draft: String = ""


func _ready() -> void:
	panel_width = 640.0
	super()
	set_title("Rückmeldung")
	Client.request_finished.connect(func(action: StringName, ok: bool, _target: Variant) -> void:
		if action == &"feedback" and ok:
			_draft = ""
			if visible:
				close_requested.emit())


func refresh() -> void:
	clear_content()
	add_content(make_label("Was sollen wir wissen? Schreib keine Namen, Adressen oder Telefonnummern.", 16))
	var group := ButtonGroup.new()
	for id: String in GameData.feedback.kinds:
		var choice := CheckBox.new()
		choice.name = id
		choice.text = GameData.feedback.kinds[id]
		choice.button_group = group
		choice.button_pressed = id == _kind
		choice.pressed.connect(func() -> void: _kind = id)
		add_content(choice)
	var edit := TextEdit.new()
	edit.name = "Text"
	edit.custom_minimum_size = Vector2(0, 150)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.placeholder_text = "Was hast du gemacht, und was ist passiert?"
	edit.text = _draft
	edit.text_changed.connect(func() -> void: _draft = edit.text)
	add_content(edit)
	add_content(make_label("Mitgeschickt werden Spielversion, Grafikprofil, Bildrate und das Gebiet. Es geht nur an den Server, auf dem du spielst. Dein Name steht nicht dabei.", 14))
	var send := Button.new()
	send.name = "Send"
	send.text = "Abschicken"
	send.pressed.connect(_send)
	add_content(send)


func _send() -> void:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	Client.feedback(_kind, _draft, {"profile": Graphics.current_profile().id, "fps": Engine.get_frames_per_second(),
		"place": PhotoMode.place_name(player.global_position) if player != null else ""})
