# Knotenfenster (Knotentafel): links die Knotenkunde (15 Knoten und 5 Bünde), rechts das Brett.
# Die Anleitung zum aktuellen Schritt steht über dem Brett; «Tipp» lässt den richtigen Punkt blinken und zeigt das
# nächste Stück Seil blass voraus. Drucken: eine Anleitung mit einem Bild pro Schritt (KnotPrint).
#
# Prüfung (start_exam): Eine Figur möchte einen Knoten sehen. Dann gibt es nur das Brett, keinen Tipp, und nach dem
# ersten falschen Griff ist Schluss (Client.show_knot, KnotExamObjective). Wer das Fenster vorher schliesst, hat nichts gezeigt:
# Die Prüfung bleibt offen, und die Figur fragt beim nächsten Gespräch wieder danach.
class_name KnotPanel
extends MenuPanel

## Ab diesem Knopf der Zeile geht es ums Drucken.
const PRINT_BUTTONS_FROM: int = 2

var _board: KnotBoard
var _step_label: Label
var _list: VBoxContainer
var _summary: Label
var _knot: KnotData
var _left: VBoxContainer
var _right: VBoxContainer
var _buttons: HBoxContainer
var _exam: bool = false
# Hat man in dieser Prüfung schon etwas gezeigt (richtig oder falsch)?
var _exam_answered: bool = false


func _ready() -> void:
	panel_width = 960.0
	super._ready()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_content(row)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left = VBoxContainer.new()
	_left.custom_minimum_size = Vector2(300, 0)
	row.add_child(_left)
	_summary = make_label("", 15)
	_left.add_child(_summary)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_list)
	_left.add_child(scroll)
	_right = VBoxContainer.new()
	var right: VBoxContainer = _right
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_step_label = make_label("", 18)
	_step_label.custom_minimum_size = Vector2(0, 80)
	right.add_child(_step_label)
	_board = KnotBoard.new()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_board)
	_buttons = HBoxContainer.new()
	right.add_child(_buttons)
	_add_button("Tipp", func() -> void: _board.show_hint = true)
	_add_button("Neu beginnen", func() -> void: _select(_knot))
	_add_button("Diesen Knoten drucken", func() -> void: KnotPrint.open([_knot] as Array[KnotData], self))
	_add_button("Alle drucken", func() -> void: KnotPrint.open(GameData.get_all_knots(), self))
	_board.step_done.connect(func(_done: int) -> void: _update_step())
	_board.mistake.connect(_on_mistake)
	_board.finished.connect(_on_finished)
	visibility_changed.connect(_on_visibility_changed)
	# Geschlossen bleibt die Liste, wie sie ist: Neu füllen kostet Zeit und würde bei jeder Entdeckung ruckeln (E-122). Beim Öffnen macht es refresh().
	Client.progression_changed.connect(func() -> void:
		if visible:
			_fill_list())


func _add_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	_buttons.add_child(button)


## Prüfung: diesen Knoten ohne Tipp knüpfen. Danach das Fenster öffnen.
func start_exam(knot_id: String) -> void:
	_exam = true
	_exam_answered = false
	_select(GameData.get_knot(knot_id))


## Wieder die normale Knotentafel.
func end_exam() -> void:
	if _exam:
		_exam = false
		_select(_knot)


func refresh() -> void:
	set_title("Zeig, was du kannst" if _exam else "Knotentafel")
	_left.visible = not _exam
	_buttons.visible = not _exam
	_arrange()
	if _exam:
		return
	_fill_list()
	if _knot == null or not _is_unlocked(_knot):
		var knots: Array[KnotData] = GameData.get_all_knots()
		for knot: KnotData in knots:
			if _is_unlocked(knot) and Client.get_state().progression.get_stat("knot:" + knot.id) == 0:
				_select(knot)
				return
		_select(knots[0])


# Mit Touch ist das Brett so hoch wie das Fenster: Die Knöpfe stehen darum links unter der Liste, und Drucken fällt weg.
func _arrange() -> void:
	var home: VBoxContainer = _left if InputMode.is_touch else _right
	if _buttons.get_parent() != home:
		_buttons.reparent(home, false)
	for index: int in _buttons.get_child_count():
		(_buttons.get_child(index) as Control).visible = not InputMode.is_touch or index < PRINT_BUTTONS_FROM
	_step_label.custom_minimum_size.y = 52.0 if InputMode.is_touch else 80.0
	_board.custom_minimum_size.x = 420.0 if InputMode.is_touch else 560.0


## Den gerade gezeigten Knoten (für Tests).
func get_board() -> KnotBoard:
	return _board


func select_knot(knot_id: String) -> void:
	_select(GameData.get_knot(knot_id))


func _fill_list() -> void:
	if _list == null or Client.get_state() == null:
		return
	for child: Node in _list.get_children():
		child.queue_free()
	var learned: int = 0
	var in_lashings: bool = false
	_list.add_child(make_label("Knoten", 18))
	for knot: KnotData in GameData.get_all_knots():
		var times: int = Client.get_state().progression.get_stat("knot:" + knot.id)
		learned += 1 if times > 0 else 0
		if knot.is_lashing and not in_lashings:
			in_lashings = true
			_list.add_child(make_label("Bünde", 18))
		var button := Button.new()
		button.clip_text = true
		button.tooltip_text = _tooltip(knot)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var mark: String = "✓ " if times > 0 else ("○ " if _is_unlocked(knot) else "🔒 ")
		button.text = mark + tr(knot.display_name)
		button.disabled = not _is_unlocked(knot)
		button.pressed.connect(_select.bind(knot))
		_list.add_child(button)
	_summary.text = tr("%d von %d gelernt") % [learned, GameData.get_all_knots().size()]


# Wofür der Knoten gut ist, bei gesperrten zusätzlich, was man zuerst können muss.
func _tooltip(knot: KnotData) -> String:
	if _is_unlocked(knot):
		return tr(knot.use_text)
	var names: Array = knot.needs.map(func(id: String) -> String: return tr(GameData.get_knot(id).display_name))
	return tr("Lerne zuerst: %s") % ", ".join(names)


func _is_unlocked(knot: KnotData) -> bool:
	return Server.is_knot_unlocked(Client.get_state(), knot)


func _select(knot: KnotData) -> void:
	_knot = knot
	_board.start(knot)
	_update_step()


func _current_step_text() -> String:
	var step: int = _knot.next_step(_board.sequence)
	return _knot.step_texts[step] if step >= 0 else ""


func _update_step() -> void:
	if _knot == null:
		return
	var done: int = _board.sequence.size()
	if _exam:
		_step_label.text = tr("%s: Schritt %d von %d. Ein falscher Griff, und du übst zuerst nochmals an der Knotentafel.") % [
			tr(_knot.display_name), mini(done + 1, _knot.order.size()), _knot.order.size()]
	elif done == 0 and InputMode.is_touch:  # ohne Zweck des Knotens, sonst passt das Brett nicht ins Bild
		_step_label.text = "%s\n%s" % [tr(_knot.display_name), tr(_current_step_text())]
	elif done == 0:
		_step_label.text = tr("%s – %s\n%s") % [_knot.display_name, _knot.use_text, _current_step_text()]
	elif not _board.is_finished():
		_step_label.text = tr("Schritt %d/%d: %s") % [done + 1, _knot.order.size(), _current_step_text()]


# Geschlossen, ohne den Knoten zu zeigen: Das zählt nicht als bestanden, und man soll es auch wissen.
func _on_visibility_changed() -> void:
	if visible or not _exam:
		return
	if not _exam_answered:
		Events.system_message.emit(tr("Du hast den Knoten noch nicht gezeigt. Sprich nochmals mit der Figur, wenn du bereit bist."))
	end_exam()


func _on_mistake() -> void:
	if not _exam:
		_step_label.text = tr("Hm, so hält das nicht.") + " " + tr(_current_step_text())
		return
	_exam_answered = true
	Client.show_knot(_knot.id, _board.sequence)  # unfertig, der Server sagt, was jetzt zu tun ist
	close_requested.emit()


func _on_finished(sequence: PackedInt32Array) -> void:
	_step_label.text = tr("Geschafft! %s: Das hält.") % tr(_knot.display_name)
	if _exam:
		_exam_answered = true
		Client.show_knot(_knot.id, sequence)
	else:
		Client.tie_knot(_knot.id, sequence)
