# Quest-Tagebuch (Taste J): alle laufenden Quests mit Beschreibung, erledigten Schritten und dem
# aktuellen Ziel; darunter die abgeschlossenen Quests. Künftige Schritte bleiben verborgen (keine Spoiler).
# Liest nur – ändert nichts am Spielstand.
class_name JournalPanel
extends MenuPanel

const DONE_COLOR: Color = Color(0.35, 0.45, 0.3)
const CURRENT_COLOR: Color = Color(0.18, 0.13, 0.08)


func _ready() -> void:
	super()
	set_title("Tagebuch")


func refresh() -> void:
	clear_content()
	var quest_log: QuestLog = Server.get_state(Server.LOCAL_PLAYER_ID).quest_log
	var active_ids: Array[String] = quest_log.get_active_ids()
	if active_ids.is_empty():
		add_content(make_label("Keine laufenden Aufgaben. Figuren mit einem «!» haben etwas für dich.", 16))
	for quest_id: String in active_ids:
		_add_active_quest(GameData.get_quest(quest_id), quest_log)

	var completed_ids: Array[String] = quest_log.get_completed_ids()
	if not completed_ids.is_empty():
		add_content(HSeparator.new())
		add_content(make_label("Erledigt", 20))
		for quest_id: String in completed_ids:
			var quest: QuestData = GameData.get_quest(quest_id)
			add_content(_colored(make_label("✓  " + quest.title, 15), DONE_COLOR))


func _add_active_quest(quest: QuestData, quest_log: QuestLog) -> void:
	add_content(make_label(quest.title, 20))
	add_content(make_label(quest.description, 14))
	var step: int = quest_log.get_step(quest.id)
	for index: int in range(mini(step + 1, quest.objectives.size())):
		var objective: QuestObjective = quest.objectives[index]
		if index < step:
			add_content(_colored(make_label("✓  " + objective.description, 15), DONE_COLOR))
		else:
			var text: String = "→  " + objective.description
			var required: int = objective.get_required_amount()
			if required > 1:
				text += " (%d/%d)" % [quest_log.get_progress(quest.id), required]
			add_content(_colored(make_label(text, 16), CURRENT_COLOR))


func _colored(label: Label, color: Color) -> Label:
	label.add_theme_color_override("font_color", color)
	return label
