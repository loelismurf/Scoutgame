# Lagerkalender im Stil der eCamp-Programmübersicht: eine Spalte pro Lagertag, darin die Blöcke mit Uhrzeit,
# farbig nach Kategorie (Farben: data/camps/category_mapping.tres). Nur Anzeige – geplant wird im Raster.
#   ✓ = schon gemacht, ▶ = läuft gerade (nur während des Lagers)
class_name CampCalendar
extends HBoxContainer

const EMPTY_COLOR: Color = Color(0.86, 0.83, 0.76)
const DONE_ALPHA: float = 0.45


## Kalender neu aufbauen. done_count: so viele Blöcke (nach Zeit sortiert) sind schon geschafft;
## -1 = Lager läuft noch nicht (Planung).
func show_program(template: CampTemplate, state: CampState, done_count: int = -1) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	add_theme_constant_override("separation", 6)
	var rules: CampRules = GameData.camp_rules
	var sorted: Array[Dictionary] = state.sorted_program()
	for day: int in range(1, template.days + 1):
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 4)
		var header := Label.new()
		header.text = tr("Lagertag %d") % day
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_theme_font_size_override("font_size", 16)
		column.add_child(header)
		for slot: int in rules.slot_names.size():
			var block: Dictionary = state.block_at(day, slot)
			var index: int = sorted.find(block) if not block.is_empty() else -1
			column.add_child(_block_card(template, block, slot, index, done_count))
		add_child(column)


func _block_card(template: CampTemplate, block: Dictionary, slot: int, index: int, done_count: int) -> PanelContainer:
	var rules: CampRules = GameData.camp_rules
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 64)
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 13)
	text.add_theme_color_override("font_color", Color(0.12, 0.1, 0.08))
	var start_hour: float = rules.slot_hours[slot]
	var time: String = "%s–%s" % [_clock(start_hour), _clock(start_hour + Server.ecamp.config.block_duration_hours)]
	if block.is_empty():
		style.bg_color = EMPTY_COLOR
		text.text = "%s  %s\n%s" % [time, rules.slot_names[slot], tr("frei")]
	else:
		var activity: Dictionary = template.get_activity(block["activity"])
		var category: String = String(activity.get("category", ""))
		style.bg_color = GameData.camp_mapping.color_for(category)
		var mark: String = ""
		if done_count >= 0:
			mark = "✓ " if index < done_count else ("▶ " if index == done_count else "")
			if index < done_count:
				style.bg_color.a = DONE_ALPHA
		text.text = "%s  %s\n%s%s" % [time, category, mark, String(activity.get("title", ""))]
	card.add_theme_stylebox_override("panel", style)
	card.add_child(text)
	return card


static func _clock(hour: float) -> String:
	var minutes: int = roundi(hour * 60.0)
	return "%02d:%02d" % [floori(minutes / 60.0) % 24, minutes % 60]
