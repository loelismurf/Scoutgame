# Kurze Meldungen rechts am Rand («+2 Holz», «Rucksack voll»), die nach ein paar Sekunden verblassen.
class_name NotificationFeed
extends VBoxContainer

## So lange bleibt eine Meldung sichtbar, bevor sie verblasst.
@export_range(0.5, 20.0, 0.5, "suffix:s") var visible_seconds: float = 3.0
## Höchstens so viele Meldungen gleichzeitig.
@export_range(1, 20) var max_entries: int = 6

## Mit Touch weniger: Dort stehen sie mitten im Bild, und lange brechen um.
@export_range(1, 20) var max_entries_touch: int = 4


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	Client.notified.connect(show_text)
	Events.system_message.connect(show_text)


func show_text(text: String) -> void:
	var label := Label.new()
	label.text = InputNames.fill(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if InputMode.is_touch:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	while get_child_count() > (max_entries_touch if InputMode.is_touch else max_entries):
		get_child(0).free()
	var tween: Tween = label.create_tween()
	tween.tween_interval(visible_seconds)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(label.queue_free)
