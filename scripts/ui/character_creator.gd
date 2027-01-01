# Figur gestalten: führt neue Spielerinnen und Spieler Schritt für Schritt zu ihrer Figur
# (Name → Krawatte → Körper → Gesicht → Haare → Kleider → Liederbuch), bevor das erste Abenteuer beginnt.
#
# Das Startmenü zeigt das Fenster vor einem neuen Sologame und nach dem Anlegen eines Kontos auf einem Server. Dort steht der Name
# schon fest, und der erste Schritt fällt weg (asks_name). Jede neue Figur beginnt in der Wolfstufe; eine Uniform wählt man nicht
# (E-175). Vorschau und Auswahl kommen vom Fenster «Aussehen» (LookPanel). «Fertig» meldet die Figur mit dem Signal finished, das
# Startmenü speichert sie; «Schliessen» bricht ab.
# Die Frage nach dem Liederbuch muss man beantworten, vorher bleibt «Fertig» gesperrt (E-161).
class_name CharacterCreator
extends LookPanel

## «Fertig» gedrückt. player_name ist leer, wenn das Fenster nicht danach gefragt hat.
signal finished(player_name: String, look: CharacterLook)

## Fragt zuerst nach dem Namen (Sologame).
var asks_name: bool = true
## Name, der beim Öffnen im Feld steht.
var start_name: String = ""

var _name_edit: LineEdit
var _name_box: VBoxContainer
var _step: int = 0
var _songbook_answer: SongbookQuestion.Answer = SongbookQuestion.Answer.NONE
var _step_label: Label
var _back_button: Button
var _next_button: Button


func _ready() -> void:
	preview_size = Vector2i(320, 520)
	shows_locked = false
	always_wears_tie = true
	super()
	custom_minimum_size.x = 960.0
	set_title("Gestalte deine Figur")


func refresh() -> void:
	if person == null:
		person = PlayerState.new(Server.LOCAL_PLAYER_ID, GameData.rules.backpack_slots)  # ganz am Anfang: Wolfstufe, Kleider von Anfang an
	_step = 0
	_songbook_answer = SongbookQuestion.saved_answer()
	super()
	if not _look.garments.has(&"hals"):  # zur Uniform gehört die Krawatte, von Anfang an
		_look.wear(&"hals", GameData.default_look.garments[&"hals"])
		_figure.look = _look


## Aktueller Schritt, ab 0 (für Tests).
func get_step() -> int:
	return _step


## Name und Seite jedes Schritts.
func _get_steps() -> Array[Array]:
	var steps: Array[Array] = [
		[tr("Name"), _show_start],
		[tr("Um den Hals"), _show_garments.bind(&"hals")],
		[tr("Körper"), _show_body],
		[tr("Gesicht"), _show_faces],
		[tr("Haare"), _show_hair],
		[tr("Kleider"), _show_clothes],
		[tr("Liederbuch"), _show_songbook],
	]
	return steps if asks_name else steps.slice(1)


func _show_start() -> void:
	_focus(VIEW_BODY)
	_choices.add_child(make_label("Dein Abenteuer beginnt in der Wolfstufe. Mit deinen Abzeichen steigst du später zu den Pfadis, Pios und Rovern auf und bekommst jedes Mal die Uniform der neuen Stufe.", 16))
	_choices.add_child(make_label("In den nächsten Schritten gestaltest du deine Figur. Alles ausser dem Namen kannst du später im Spiel ändern.", 16))


func _build_side(right: VBoxContainer) -> void:
	_step_label = make_label("", 20)
	right.add_child(_step_label)
	_name_box = VBoxContainer.new()
	_name_box.add_child(make_label("Wie heisst du im Spiel? (kein echter Name)"))
	_name_edit = LineEdit.new()
	_name_edit.max_length = NameFilter.MAX_LENGTH
	_name_edit.placeholder_text = "z. B. Fuchs"
	_name_edit.text = start_name
	_name_box.add_child(_name_edit)
	right.add_child(_name_box)
	_add_choice_area(right)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	right.add_child(buttons)
	var random_button := Button.new()
	random_button.name = "RandomButton"
	random_button.text = "Zufällig"
	random_button.tooltip_text = "Körper, Gesicht und Haare auswürfeln"
	random_button.pressed.connect(_randomize_look)
	buttons.add_child(random_button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(gap)
	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "Zurück"
	_back_button.pressed.connect(func() -> void: _show_step(_step - 1))
	buttons.add_child(_back_button)
	_next_button = Button.new()
	_next_button.name = "NextButton"
	_next_button.pressed.connect(_on_next_pressed)
	buttons.add_child(_next_button)
	_show_step(0)


func _show_step(index: int) -> void:
	var steps: Array[Array] = _get_steps()
	_step = clampi(index, 0, steps.size() - 1)
	_step_label.text = tr("Schritt %d von %d: %s") % [_step + 1, steps.size(), steps[_step][0]]
	_name_box.visible = asks_name and _step == 0
	_back_button.disabled = _step == 0
	_next_button.text = "Weiter"
	if _step == steps.size() - 1:
		_next_button.text = "Fertig"
	_clear_choices()
	(steps[_step][1] as Callable).call()
	_update_next_button()


# Alle Plätze untereinander, aber nur Stücke, die schon im Schrank sind. Den Rest gibt es im Spiel zu entdecken.
func _show_clothes() -> void:
	for slot: StringName in GameData.look_options.slots:
		if slot != &"hals" and GameData.get_garments_for(slot).any(func(garment: GarmentData) -> bool: return person.wardrobe.has(garment.id)):
			_show_garments(slot)
	_focus(VIEW_BODY)
	_choices.add_child(make_label("Weitere Kleider findest du in den Läden und als Belohnung.", 15))


func _show_songbook() -> void:
	_focus(VIEW_BODY)
	var question := SongbookQuestion.new(_songbook_answer)
	question.answered.connect(func(answer: SongbookQuestion.Answer) -> void:
		_songbook_answer = answer
		_update_next_button())
	_choices.add_child(question)


# Ohne Antwort zum Liederbuch geht es nicht weiter.
func _update_next_button() -> void:
	_next_button.disabled = _step == _get_steps().size() - 1 and _songbook_answer == SongbookQuestion.Answer.NONE


func _randomize_look() -> void:
	var options: LookOptions = GameData.look_options
	_look.body = randi() % options.body_shapes.size()
	_look.face = randi() % options.face_icons.size()
	_look.skin = randi() % options.skin_colors.size()
	_look.eyes = randi() % options.eye_colors.size()
	_look.hair = options.hair_ids.pick_random()
	_look.hair_color = randi() % options.hair_colors.size()
	_figure.look = _look
	_show_step(_step)


func _on_next_pressed() -> void:
	if _step < _get_steps().size() - 1:
		_show_step(_step + 1)
		return
	ClientProfile.set_owns_rondo(_songbook_answer == SongbookQuestion.Answer.YES)
	hide()
	finished.emit(_name_edit.text.strip_edges() if asks_name else "", _look)


# Anders als beim Fenster «Aussehen» gilt beim Schliessen nichts.
func _on_visibility_changed() -> void:
	pass
