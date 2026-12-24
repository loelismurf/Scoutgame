# Quest-Anzeige oben links: für jede laufende Quest der Titel und das aktuelle Ziel.
# Liest nur – aktualisiert sich, wenn der Server Änderungen an Quests oder Rucksack meldet.
class_name QuestTracker
extends VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Client.quests_changed.connect(_on_changed)
	Client.inventory_changed.connect(_on_changed)
	refresh()


func refresh() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var state: PlayerState = Client.get_state()
	if state == null:
		return
	for quest_id: String in state.quest_log.get_active_ids():
		var quest: QuestData = GameData.get_quest(quest_id)
		var objective: QuestObjective = state.quest_log.get_current_objective(quest_id)
		add_child(_make_label(quest.title, 19))
		if objective != null:
			add_child(_make_label("• " + _describe(objective, state, quest_id), 16))


func _describe(objective: QuestObjective, state: PlayerState, quest_id: String) -> String:
	var required: int = objective.get_required_amount()
	var status: String = objective.get_status(state)
	if not status.is_empty():
		return "%s (%s)" % [objective.description, status]
	if required <= 1:
		return objective.description
	return tr("%s (%d/%d)") % [objective.description, state.quest_log.get_progress(quest_id), required]


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


func _on_changed() -> void:
	refresh.call_deferred()
