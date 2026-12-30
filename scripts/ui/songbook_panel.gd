# Fenster «Liederbuch Rondo»: fragt, ob man das gedruckte Buch besitzt, und speichert die Antwort sofort im Profil (E-161).
# Es steht in den Einstellungen (Startmenü und Pausenmenü). Das Startmenü zeigt es ausserdem einmal allen, die ihre Figur
# gestaltet haben, bevor es die Frage gab.
class_name SongbookPanel
extends MenuPanel

## Eine Antwort wurde gewählt und ist gespeichert.
signal answered


func _ready() -> void:
	super()
	set_title("Liederbuch Rondo")


func refresh() -> void:
	clear_content()
	var question := SongbookQuestion.new(SongbookQuestion.saved_answer())
	question.answered.connect(func(answer: SongbookQuestion.Answer) -> void:
		ClientProfile.set_owns_rondo(answer == SongbookQuestion.Answer.YES)
		answered.emit())
	add_content(question)
