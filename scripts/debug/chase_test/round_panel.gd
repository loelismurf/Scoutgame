# Fenster nach einer Runde des Fangtests: Was ist passiert, wie schnell war es, und «Nochmals» mit einem Knopf.
class_name RoundPanel
extends MenuPanel

signal again_requested


func _ready() -> void:
	panel_width = 460.0
	super()


func refresh() -> void:
	clear_content()
	var chase: ChaseRound = ChaseRound.current
	if chase == null:
		return
	set_title("Geschafft!" if chase.has_won else "Knapp!")
	add_content(make_label(chase.result_text(), 20))
	if chase.has_won:
		add_content(make_label("Zeit: %s%s" % [RoundDisplay.time_text(chase.seconds), "  ·  Bestzeit!" if chase.is_best else ""], 20))
	if ChaseRound.best_times.has(chase.data.id) and not chase.is_best:
		add_content(make_label("Bestzeit: %s" % RoundDisplay.time_text(ChaseRound.best_times[chase.data.id]), 17))
	add_content(make_label("Runde %d" % ChaseRound.starts[chase.data.id], 15))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_content(row)
	var again: Button = _make_button("Nochmals", again_requested.emit)
	again.name = "AgainButton"
	row.add_child(again)
	row.add_child(_make_button("Genug", close_requested.emit))
	again.grab_focus.call_deferred()


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 52.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	return button
