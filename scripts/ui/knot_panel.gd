# Knotenfenster (Knotentafel): links die Knotenkunde (15 Knoten und 5 Bünde), rechts das Brett.
# Die Anleitung zum aktuellen Schritt steht über dem Brett; «Tipp» lässt den richtigen Punkt blinken und zeigt das
# nächste Stück Seil blass voraus.
class_name KnotPanel
extends MenuPanel

var _board: KnotBoard
var _step_label: Label
var _list: VBoxContainer
var _summary: Label
var _knot: KnotData


func _ready() -> void:
	panel_width = 960.0
	super._ready()
	set_title("Knotentafel")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_content(row)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(300, 0)
	row.add_child(left)
	_summary = make_label("", 15)
	left.add_child(_summary)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_list)
	left.add_child(scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_step_label = make_label("", 18)
	_step_label.custom_minimum_size = Vector2(0, 80)
	right.add_child(_step_label)
	_board = KnotBoard.new()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_board)
	var buttons := HBoxContainer.new()
	right.add_child(buttons)
	var hint := Button.new()
	hint.text = "Tipp"
	hint.pressed.connect(func() -> void: _board.show_hint = true)
	buttons.add_child(hint)
	var again := Button.new()
	again.text = "Neu beginnen"
	again.pressed.connect(func() -> void: _select(_knot))
	buttons.add_child(again)
	_board.step_done.connect(func(_done: int) -> void: _update_step())
	_board.mistake.connect(func() -> void: _step_label.text = "Hm, so hält das nicht. " + _current_step_text())
	_board.finished.connect(_on_finished)
	# Geschlossen bleibt die Liste, wie sie ist: Neu füllen kostet Zeit und würde bei jeder Entdeckung ruckeln (E-122). Beim Öffnen macht es refresh().
	Client.progression_changed.connect(func() -> void:
		if visible:
			_fill_list())


func refresh() -> void:
	_fill_list()
	if _knot == null or not _is_unlocked(_knot):
		var knots: Array[KnotData] = GameData.get_all_knots()
		for knot: KnotData in knots:
			if _is_unlocked(knot) and Client.get_state().progression.get_stat("knot:" + knot.id) == 0:
				_select(knot)
				return
		_select(knots[0])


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
	var done: int = _board.sequence.size()
	return _knot.step_texts[done] if done < _knot.step_texts.size() else ""


func _update_step() -> void:
	if _knot == null:
		return
	var done: int = _board.sequence.size()
	if done == 0:
		_step_label.text = tr("%s – %s\n%s") % [_knot.display_name, _knot.use_text, _current_step_text()]
	elif not _board.is_finished():
		_step_label.text = tr("Schritt %d/%d: %s") % [done + 1, _knot.order.size(), _current_step_text()]


func _on_finished(sequence: PackedInt32Array) -> void:
	_step_label.text = tr("Geschafft! %s: Das hält.") % tr(_knot.display_name)
	Client.tie_knot(_knot.id, sequence)
