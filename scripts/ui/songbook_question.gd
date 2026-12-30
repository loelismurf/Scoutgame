# Die Frage «Besitzt du das Liederbuch Rondo als gedrucktes Buch?» mit zwei Knöpfen (E-161).
# Lieder mit SongData.needs_printed_book sind nur mit «Ja» spielbar. Gefragt wird beim Gestalten der Figur (CharacterCreator),
# ändern kann man die Antwort in den Einstellungen (SongbookPanel). Gespeichert wird sie im Profil (ClientProfile).
class_name SongbookQuestion
extends VBoxContainer

signal answered(answer: Answer)

enum Answer { NONE, YES, NO }

var answer: Answer = Answer.NONE


func _init(current: Answer = Answer.NONE) -> void:
	answer = current
	add_theme_constant_override("separation", 12)


func _ready() -> void:
	_add_text(tr("Besitzt du das Liederbuch «Rondo» als gedrucktes Buch?"), 20)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 10)
	add_child(buttons)
	var group := ButtonGroup.new()
	buttons.add_child(_make_button("YesButton", tr("Ja, ich habe das Buch"), Answer.YES, group))
	buttons.add_child(_make_button("NoButton", tr("Nein"), Answer.NO, group))
	_add_text(tr("Einige Lieder daraus gibt es im Spiel nur für Leute, denen das Buch gehört. Alle anderen Lieder und die ganze Geschichte kannst du auch ohne Buch spielen."), 15)
	_add_text(tr("Andere Spielende sehen deine Antwort nicht. Du kannst sie später in den Einstellungen bei «Liederbuch Rondo» ändern."), 15)


## Was im Profil steht.
static func saved_answer() -> Answer:
	if not ClientProfile.has_rondo_answer():
		return Answer.NONE
	return Answer.YES if ClientProfile.owns_rondo() else Answer.NO


func _make_button(node_name: String, text: String, value: Answer, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.set_pressed_no_signal(answer == value)
	button.pressed.connect(func() -> void:
		answer = value
		answered.emit(value))
	return button


func _add_text(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
