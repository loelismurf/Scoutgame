# Lagerfenster (Lagerplanungs-Tafel): die Schritte 1–4 des Lager-Durchstichs im Spiel.
#   kein Lager → Vorlagen zur Auswahl + Lagerchronik
#   Planung    → Programm-Raster (Lagertage × Blöcke), Aktivitäten, Materialliste, «Lager starten»
#   Lager läuft → Programm mit Häkchen, aktueller Block
# Alles geht als Anfrage an den Server (Client.camp); das Fenster zeigt nur den Zustand.
class_name CampPanel
extends MenuPanel

const GOOD: Color = Color(0.25, 0.5, 0.2)
const BAD: Color = Color(0.7, 0.2, 0.15)

## Die Aktivität, die man gerade in einen Block setzen will.
var _chosen_activity: String = ""


func _ready() -> void:
	panel_width = 820.0
	super._ready()
	set_title("Lagerplanung")
	Client.needs_changed.connect(_refresh_if_visible)
	Client.inventory_changed.connect(_refresh_if_visible)
	Client.quests_changed.connect(_refresh_if_visible)


func _refresh_if_visible() -> void:
	if visible:
		refresh()


func refresh() -> void:
	clear_content()
	var state: PlayerState = Client.get_state()
	if state == null:
		return
	match state.camp.phase:
		CampState.PLANNING:
			_show_planning(state)
		CampState.RUNNING, CampState.TEARDOWN:
			_show_running(state)
		_:
			_show_templates(state)


## Aktivität für den nächsten Klick ins Raster wählen (auch für Tests).
func choose_activity(activity_id: String) -> void:
	_chosen_activity = activity_id
	refresh()


# --- Schritt 1: Vorlage wählen ----------------------------------------------------------------

func _show_templates(state: PlayerState) -> void:
	add_content(make_label("Wähle ein Lager. Die NPC-Abteilung Falkennest (Luca, Ayla und die Eule) ist dabei.", 17))
	for template: CampTemplate in GameData.get_all_camp_templates():
		var row := HBoxContainer.new()
		var info := make_label(tr("%s – «%s»\n%d Lagertage · %s · %d Aktivitäten") % [template.title, template.motto,
			template.days, template.location, template.activities.size()], 17)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var plan := Button.new()
		plan.text = "Dieses Lager planen"
		plan.pressed.connect(Client.camp.bind("select", [template.id]))
		row.add_child(plan)
		add_content(row)
	_show_chronicle(state)


func _show_chronicle(state: PlayerState) -> void:
	add_content(HSeparator.new())
	add_content(make_label("Lagerchronik", 20))
	if state.camp.chronicle.is_empty():
		add_content(make_label("Noch kein Lager erlebt.", 15))
		return
	for entry: Dictionary in state.camp.chronicle:
		add_content(make_label(tr("⛺ %s – «%s» (Spieltag %d)\nProgramm: %s\nDabei: %s") % [entry.get("title", ""),
			entry.get("motto", ""), int(entry.get("game_day", 0)), ", ".join(entry.get("activities", [])),
			", ".join(entry.get("participants", []))], 15))


# --- Schritte 2–4: Programm, Material, Start --------------------------------------------------

func _show_planning(state: PlayerState) -> void:
	var template: CampTemplate = GameData.get_camp_template(state.camp.template_id)
	var rules: CampRules = GameData.camp_rules
	if template == null:
		return
	set_title(tr("Lagerplanung – %s") % template.title)
	add_content(make_label("1. Aktivität wählen, 2. in einen Block klicken. Klick auf einen vollen Block leert ihn.", 15))
	var activities := HFlowContainer.new()
	for activity: Dictionary in template.activities:
		var button := Button.new()
		var planned: bool = state.camp.program.any(func(b: Dictionary) -> bool: return b["activity"] == activity["id"])
		button.text = ("✓ " if planned else "") + String(activity["title"])
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 15)
		button.button_pressed = _chosen_activity == activity["id"]
		button.pressed.connect(choose_activity.bind(activity["id"]))
		activities.add_child(button)
	add_content(activities)

	var grid := GridContainer.new()
	grid.columns = rules.slot_names.size() + 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.add_child(_short_label(""))
	for slot_name: String in rules.slot_names:
		grid.add_child(_short_label(slot_name))
	for day: int in range(1, template.days + 1):
		grid.add_child(_short_label(tr("Tag %d") % day))
		for slot: int in rules.slot_names.size():
			var block: Dictionary = state.camp.block_at(day, slot)
			var button := Button.new()
			button.custom_minimum_size = Vector2(230, 34)
			button.clip_text = true
			button.add_theme_font_size_override("font_size", 14)
			if block.is_empty():
				button.text = "+"
				button.pressed.connect(_place.bind(day, slot))
			else:
				button.text = String(template.get_activity(block["activity"]).get("title", ""))
				button.pressed.connect(Client.camp.bind("block", ["", day, slot]))
			grid.add_child(button)
	add_content(grid)

	var problem: String = state.camp.program_problem(rules)
	var problem_label := make_label(problem if not problem.is_empty() else "Programm ist bereit.", 15)
	problem_label.add_theme_color_override("font_color", BAD if not problem.is_empty() else GOOD)
	add_content(problem_label)

	add_content(make_label("Materialliste", 18))
	var needed: Dictionary = template.material_for(state.camp.program)
	var missing: Dictionary = CampService.missing_material(state)
	if needed.is_empty():
		add_content(make_label("Noch nichts geplant.", 15))
	var material := GridContainer.new()
	material.columns = 2
	material.add_theme_constant_override("h_separation", 24)
	add_content(material)
	for item_id: String in needed:
		var item: ItemData = GameData.get_item(item_id)
		var name: String = item.display_name if item != null else item_id
		var line := make_label(tr("%s: %d von %d %s") % [name, state.inventory.count(item_id), needed[item_id],
			"✓" if not missing.has(item_id) else tr("– fehlt %d") % missing[item_id]], 15)
		line.add_theme_color_override("font_color", BAD if missing.has(item_id) else GOOD)
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		material.add_child(line)
	add_content(make_label("Lebensmittel kommen beim Start in die Lagerküche, Werkzeug und Baumaterial bleiben im Rucksack.", 13))

	var buttons := HBoxContainer.new()
	var suggest := Button.new()
	suggest.text = "Vorschlag übernehmen"
	suggest.pressed.connect(Client.camp.bind("suggest", []))
	buttons.add_child(suggest)
	var start := Button.new()
	start.text = "Lager starten"
	start.disabled = not problem.is_empty() or not missing.is_empty()
	start.pressed.connect(Client.camp.bind("start", []))
	buttons.add_child(start)
	var cancel := Button.new()
	cancel.text = "Planung verwerfen"
	cancel.pressed.connect(Client.camp.bind("cancel", []))
	buttons.add_child(cancel)
	add_content(buttons)


# Kurzer Text ohne Zeilenumbruch (Spalten- und Zeilenköpfe im Raster).
func _short_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _place(day: int, slot: int) -> void:
	if _chosen_activity.is_empty():
		return
	Client.camp("block", [_chosen_activity, day, slot])
	_chosen_activity = ""


# --- Schritt 5: Lager läuft -------------------------------------------------------------------

func _show_running(state: PlayerState) -> void:
	var template: CampTemplate = GameData.get_camp_template(state.camp.template_id)
	var rules: CampRules = GameData.camp_rules
	if template == null:
		return
	set_title(tr("%s – «%s»") % [template.title, template.motto])
	add_content(make_label(tr("Das Lager läuft auf der %s. Die Programmpunkte stehen im Tagebuch (J).") % template.location, 16))
	var sorted: Array[Dictionary] = state.camp.sorted_program()
	for index: int in sorted.size():
		var block: Dictionary = sorted[index]
		var mark: String = "✓" if index < state.camp.block_index else ("▶" if index == state.camp.block_index else "·")
		add_content(make_label(tr("%s  Tag %d, %s: %s") % [mark, block["day"], rules.slot_names[block["slot"]],
			template.get_activity(block["activity"]).get("title", "")], 16))
	if state.camp.phase == CampState.TEARDOWN:
		add_content(make_label("▶  Abbau: Zelte abbauen, Platz aufräumen, verabschieden.", 16))
