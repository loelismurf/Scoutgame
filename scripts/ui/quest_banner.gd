# Grosses Banner oben in der Mitte, wenn eine Quest abgeschlossen ist:
# «Aufgabe erledigt!», der Quest-Titel und die Belohnung. Blendet ein, bleibt kurz, blendet aus.
class_name QuestBanner
extends VBoxContainer

## So lange bleibt das Banner voll sichtbar.
@export_range(0.5, 15.0, 0.5, "suffix:s") var visible_seconds: float = 3.5

var _heading: Label
var _title: Label
var _rewards: Label
var _tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	_heading = _make_label(22, Color(1.0, 0.82, 0.2))
	_title = _make_label(34, Color(1.0, 0.97, 0.9))
	_rewards = _make_label(18, Color(1.0, 0.97, 0.9))
	modulate.a = 0.0
	Server.quest_completed.connect(_on_quest_completed)


## Zeigt das Banner für eine Quest (auch für Tests und die Bildertour).
func show_quest(quest: QuestData) -> void:
	_heading.text = "Aufgabe erledigt!"
	_title.text = quest.title
	var rewards: PackedStringArray = []
	for reward: ItemAmount in quest.reward_items:
		rewards.append(reward.describe())
	_rewards.text = "Belohnung: " + ", ".join(rewards) if not rewards.is_empty() else ""
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.3)
	_tween.tween_interval(visible_seconds)
	_tween.tween_property(self, "modulate:a", 0.0, 0.8)


func is_showing() -> bool:
	return modulate.a > 0.0


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.04))
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	return label


func _on_quest_completed(player_id: int, quest: QuestData) -> void:
	if player_id == Server.LOCAL_PLAYER_ID:
		show_quest(quest)
