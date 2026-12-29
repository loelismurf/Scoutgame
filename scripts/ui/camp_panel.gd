# Lagerfenster (Lagerplanungs-Tafel): die Schritte 1–4 des Lager-Durchstichs und der Lagerplaner (Block E).
#   kein Lager → Vorlagen (Falkennest, eigene Exporte, Lager aus dem Lagerplaner) + Lagerchronik
#   Planung    → Reiter: Programm (Raster) · Kalender (eCamp-Stil) · Ämtli · Budget · Lagerplaner (eCamp, Export)
#   Lager läuft → Reiter: Programm mit Häkchen · Kalender
# Alles geht als Anfrage an den Server (Client.camp); das Fenster zeigt nur den Zustand.
# eCamp selbst sieht das Fenster nie – nur was der Spielserver in den Lagerzustand schreibt.
class_name CampPanel
extends MenuPanel

const GOOD: Color = Color(0.25, 0.5, 0.2)
const BAD: Color = Color(0.7, 0.2, 0.15)

const TAB_PROGRAM: String = "program"
const TAB_CALENDAR: String = "calendar"
const TAB_PLANNER: String = "planner"
const TAB_DUTIES: String = "duties"
const TAB_BUDGET: String = "budget"
## Reiter: ID → Beschriftung (in dieser Reihenfolge)
const PLANNING_TABS: Dictionary = {TAB_PROGRAM: "Programm", TAB_CALENDAR: "Kalender", TAB_DUTIES: "Ämtli",
	TAB_BUDGET: "Budget", TAB_PLANNER: "Lagerplaner"}
const RUNNING_TABS: Dictionary = {TAB_PROGRAM: "Programm", TAB_CALENDAR: "Kalender"}

## Die Aktivität, die man gerade in einen Block setzen will.
var _chosen_activity: String = ""
var _tab: String = TAB_PROGRAM


func _ready() -> void:
	panel_width = 860.0
	super._ready()
	set_title("Lagerplanung")
	Client.needs_changed.connect(_refresh_if_visible)
	Client.inventory_changed.connect(_refresh_if_visible)
	Client.quests_changed.connect(_refresh_if_visible)
	visibility_changed.connect(_on_visibility_changed)


func _refresh_if_visible() -> void:
	if visible:
		refresh()


# Beim Öffnen an der Tafel: den Server bitten, die eigenen Lager aus dem Lagerplaner zu holen.
func _on_visibility_changed() -> void:
	var state: PlayerState = Client.get_state()
	if visible and state != null and state.camp.phase in ["", CampState.PLANNING]:
		Client.camp("ecamp", ["refresh"])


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


## Reiter wechseln (auch für Tests).
func show_tab(tab: String) -> void:
	_tab = tab
	refresh()


# --- Schritt 1: Vorlage wählen ----------------------------------------------------------------

func _show_templates(state: PlayerState) -> void:
	set_title("Lagerplanung")
	add_content(make_label("Wähle ein Lager. Die NPC-Abteilung Falkennest (Luca, Ayla und die Eule) ist dabei.", 17))
	_add_planner_status(state)
	var groups: Dictionary = {CampTemplate.SOURCE_DATA: [], CampTemplate.SOURCE_EXPORT: [], CampTemplate.SOURCE_ECAMP: []}
	for template: CampTemplate in state.camp.available_templates():
		(groups[template.source] as Array).append(template)
	var headings: Dictionary = {CampTemplate.SOURCE_DATA: "Vorlagen der Abteilung Falkennest",
		CampTemplate.SOURCE_EXPORT: "Eigene Vorlagen", CampTemplate.SOURCE_ECAMP: "Aus dem Lagerplaner (eCamp)"}
	for source: String in groups:
		if (groups[source] as Array).is_empty():
			continue
		add_content(make_label(headings[source], 19))
		for template: CampTemplate in groups[source]:
			add_content(_template_row(template))
	_show_chronicle(state)


func _template_row(template: CampTemplate) -> HBoxContainer:
	var row := HBoxContainer.new()
	var info := make_label(tr("%s – «%s»\n%d Lagertage · %s · %d Aktivitäten") % [template.title, template.motto,
		template.days, template.location, template.activities.size()], 16)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var plan := Button.new()
	plan.text = "Dieses Lager planen"
	plan.pressed.connect(Client.camp.bind("select", [template.id]))
	row.add_child(plan)
	return row


# Eine Zeile: Ist der Lagerplaner (eCamp auf dem Spielserver) erreichbar?
func _add_planner_status(state: PlayerState) -> void:
	var row := HBoxContainer.new()
	var label := make_label("● Lagerplaner verbunden – deine Lager aus eCamp stehen unten." if state.camp.ecamp_online
		else "○ Lagerplaner nicht erreichbar – du planst mit den Vorlagen (geht auch offline).", 14)
	label.add_theme_color_override("font_color", GOOD if state.camp.ecamp_online else Color(0.4, 0.36, 0.3))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var update := Button.new()
	update.text = "Aktualisieren"
	update.pressed.connect(Client.camp.bind("ecamp", ["refresh"]))
	row.add_child(update)
	add_content(row)


func _show_chronicle(state: PlayerState) -> void:
	add_content(HSeparator.new())
	add_content(make_label("Lagerchronik", 20))
	if state.camp.chronicle.is_empty():
		add_content(make_label("Noch kein Lager erlebt.", 15))
		return
	for entry: Dictionary in state.camp.chronicle:
		var text: String = tr("⛺ %s – «%s» (Spieltag %d)\nProgramm: %s\nDabei: %s") % [entry.get("title", ""),
			entry.get("motto", ""), int(entry.get("game_day", 0)), ", ".join(entry.get("activities", [])),
			", ".join(entry.get("participants", []))]
		if not (entry.get("duties", []) as Array).is_empty():
			text += "\n" + tr("Ämtli: %s") % ", ".join(entry["duties"])
		if entry.has("surplus"):
			text += "\n" + tr("Lagerkasse: %d Batzen Überschuss") % int(entry["surplus"])
		add_content(make_label(text, 15))


# --- Schritte 2–4: Programm, Material, Start --------------------------------------------------

func _show_planning(state: PlayerState) -> void:
	var template: CampTemplate = state.camp.template()
	if template == null:
		return
	set_title(tr("Lagerplanung – %s") % template.title)
	_add_tabs(PLANNING_TABS)
	match _tab:
		TAB_CALENDAR:
			add_content(make_label("So sieht dein Programm im Lagerplaner aus – Blöcke farbig nach Kategorie.", 15))
			var calendar := CampCalendar.new()
			calendar.show_program(template, state.camp)
			add_content(calendar)
		TAB_DUTIES:
			_show_duties(state)
		TAB_BUDGET:
			_show_budget(state)
		TAB_PLANNER:
			_show_planner(state, template)
		_:
			_show_program_grid(state, template)
	_add_planning_buttons(state, template)


func _show_program_grid(state: PlayerState, template: CampTemplate) -> void:
	var rules: CampRules = GameData.camp_rules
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
		material.add_child(ItemIcon.with_label(item, 26.0, line) if item != null else line)
	add_content(make_label("Lebensmittel kommen beim Start in die Lagerküche, Werkzeug und Baumaterial bleiben im Rucksack.", 13))


# Reiter «Lagerplaner»: Speichern in eCamp (läuft auf dem Spielserver, nicht beim Spieler).
func _show_planner(state: PlayerState, template: CampTemplate) -> void:
	add_content(make_label("Der Lagerplaner ist eCamp – das Planungswerkzeug vieler Pfadi-Leitungen. Er läuft auf dem Spielserver. Deine Planung wird dort unter einem Spielkonto ohne echte Daten gespeichert.", 15))
	_add_planner_status(state)
	if template.source == CampTemplate.SOURCE_ECAMP:
		add_content(make_label("Dieses Lager kommt aus dem Lagerplaner.", 15))
	var saved: bool = not state.camp.ecamp_camp_id.is_empty() and state.camp.ecamp_template_id == template.id
	var saved_label := make_label(tr("Gespeichert im Lagerplaner (Lager %s). Beim Lagerstart wird es aktualisiert.")
		% state.camp.ecamp_camp_id if saved else "Noch nicht im Lagerplaner gespeichert – das passiert spätestens beim Lagerstart.", 15)
	saved_label.add_theme_color_override("font_color", GOOD if saved else Color(0.4, 0.36, 0.3))
	add_content(saved_label)
	var save := Button.new()
	save.text = "Im Lagerplaner speichern"
	save.disabled = not state.camp.ecamp_online or state.camp.program.is_empty()
	save.pressed.connect(Client.camp.bind("ecamp", ["save"]))
	add_content(save)

	add_content(HSeparator.new())
	add_content(make_label("Als eigene Vorlage speichern", 18))
	add_content(make_label("Speichert dieses Lager mit deinem Programm auf deinem Computer. Im Solo-Spiel steht es dann unter «Eigene Vorlagen» – auch ohne Server und Lagerplaner.", 14))
	var export := Button.new()
	export.text = "Als Vorlage für Solo speichern"
	export.disabled = state.camp.program.is_empty()
	export.pressed.connect(export_plan)
	add_content(export)


## Planung als eigene Vorlage speichern (lokal, auch für Tests). Gibt die neue Vorlage zurück.
func export_plan() -> CampTemplate:
	var state: PlayerState = Client.get_state()
	if state == null:
		return null
	# Im eigenen Spiel (Solo/Gastgeber) sofort wählbar; als Gast erst im Solo-Spiel.
	var exported: CampTemplate = CampExport.export_plan(state.camp.template(), state.camp.program, Network.is_server())
	Events.system_message.emit(tr("Gespeichert als eigene Vorlage «%s».") % exported.title if exported != null
		else tr("Speichern als Vorlage hat nicht geklappt."))
	refresh()
	return exported


# Reiter «Ämtli»: wer macht Küche, Feuer, Material, Sanität? Eigene Ämtli werden Aufgaben im Lager.
func _show_duties(state: PlayerState) -> void:
	var rules: CampRules = GameData.camp_rules
	add_content(make_label(tr("Verteile die Ämtli. Was du selbst übernimmst, wird im Lager zu einer Aufgabe im Tagebuch. Höchstens %d Ämtli pro Person.") % rules.max_duties_per_person, 15))
	var people: Array[String] = [CampState.ME]
	people.append_array(rules.npc_participants)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	for duty: CampDutyData in GameData.get_camp_duties():
		grid.add_child(_short_label(duty.display_name))
		var info := make_label(duty.description, 14)
		info.custom_minimum_size.x = 430
		grid.add_child(info)
		var choice := OptionButton.new()
		choice.add_theme_font_size_override("font_size", 15)
		for person: String in people:
			choice.add_item(tr("Ich") if person == CampState.ME else person)
		choice.selected = people.find(String(state.camp.duties.get(duty.id, "")))
		choice.item_selected.connect(func(index: int) -> void: Client.camp("duty", [duty.id, people[index]]))
		grid.add_child(choice)
	add_content(grid)
	var problem: String = state.camp.duties_problem(rules)
	var label := make_label(problem if not problem.is_empty() else "Ämtli sind verteilt.", 15)
	label.add_theme_color_override("font_color", BAD if not problem.is_empty() else GOOD)
	add_content(label)


# Reiter «Budget»: Lagerbeitrag einstellen, Einnahmen und Ausgaben, Saldo.
func _show_budget(state: PlayerState) -> void:
	var rules: CampRules = GameData.camp_rules
	var budget: Dictionary = CampService.current_budget(state)
	add_content(make_label("Das Budget muss aufgehen. Ein kleiner Überschuss ist gut – zu viel Lagerbeitrag ist unfair.", 15))
	var row := HBoxContainer.new()
	var title := _short_label(tr("Lagerbeitrag pro Person:"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var less := Button.new()
	less.text = "–"
	less.disabled = state.camp.contribution - rules.contribution_step < rules.contribution_min
	less.pressed.connect(Client.camp.bind("contribution", [state.camp.contribution - rules.contribution_step]))
	row.add_child(less)
	row.add_child(_short_label(tr("%d Batzen") % state.camp.contribution))
	var more := Button.new()
	more.text = "+"
	more.disabled = state.camp.contribution + rules.contribution_step > rules.contribution_max
	more.pressed.connect(Client.camp.bind("contribution", [state.camp.contribution + rules.contribution_step]))
	row.add_child(more)
	add_content(row)

	var table := GridContainer.new()
	table.columns = 2
	table.add_theme_constant_override("h_separation", 40)
	for section: Array in [["Einnahmen", budget["income"], budget["total_income"]],
			["Ausgaben", budget["expenses"], budget["total_expenses"]]]:
		table.add_child(make_label(section[0], 17))
		table.add_child(_short_label(""))
		for line: Dictionary in section[1]:
			table.add_child(_short_label("  " + String(line["label"])))
			table.add_child(_short_label(tr("%d Batzen") % int(line["amount"])))
		table.add_child(_short_label("  " + tr("Total")))
		table.add_child(_short_label(tr("%d Batzen") % int(section[2])))
	add_content(table)

	var balance: int = int(budget["balance"])
	var verdict: String
	if balance < 0:
		verdict = tr("Es fehlen %d Batzen – erhöhe den Lagerbeitrag oder plane günstiger.") % -balance
	elif CampBudget.is_fair(balance, rules):
		verdict = tr("Überschuss %d Batzen – faires Budget!") % balance
	else:
		verdict = tr("Überschuss %d Batzen – geht auf, aber der Beitrag könnte tiefer sein.") % balance
	var result := make_label(verdict, 16)
	result.add_theme_color_override("font_color", BAD if balance < 0 else GOOD)
	add_content(result)
	add_content(make_label(tr("Beim Start zahlst du deinen Beitrag (%d Batzen). Die Lebensmittel bringst du mit – dafür bekommst du %d Batzen aus der Lagerkasse zurück. Der Überschuss geht am Schluss in die Vereinskasse.") % [state.camp.contribution, int(budget["food"])], 13))


func _add_planning_buttons(state: PlayerState, _template: CampTemplate) -> void:
	add_content(HSeparator.new())
	var problem: String = CampService.start_problem(state)
	if not problem.is_empty() and _tab != TAB_PROGRAM:
		var hint := make_label(tr("Vor dem Start: %s") % problem, 14)
		hint.add_theme_color_override("font_color", BAD)
		add_content(hint)
	var buttons := HBoxContainer.new()
	var suggest := Button.new()
	suggest.text = "Vorschlag übernehmen"
	suggest.pressed.connect(Client.camp.bind("suggest", []))
	buttons.add_child(suggest)
	var start := Button.new()
	start.text = "Lager starten"
	start.disabled = not problem.is_empty()
	start.pressed.connect(Client.camp.bind("start", []))
	buttons.add_child(start)
	var cancel := Button.new()
	cancel.text = "Planung verwerfen"
	cancel.pressed.connect(Client.camp.bind("cancel", []))
	buttons.add_child(cancel)
	add_content(buttons)


func _add_tabs(tabs: Dictionary) -> void:
	if not tabs.has(_tab):
		_tab = TAB_PROGRAM
	var bar := HBoxContainer.new()
	for tab: String in tabs:
		var button := Button.new()
		button.text = tabs[tab]
		button.toggle_mode = true
		button.button_pressed = tab == _tab
		button.pressed.connect(show_tab.bind(tab))
		bar.add_child(button)
	add_content(bar)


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
	var template: CampTemplate = state.camp.template()
	if template == null:
		return
	set_title(tr("%s – «%s»") % [template.title, template.motto])
	var host: CampHostData = state.camp.host()
	add_content(make_label("Das Lager läuft. Den Platz wählst du im Baumenü, die Programmpunkte stehen im Tagebuch (J)." if host == null
		else tr("Das Lager läuft auf dem Lagerplatz beim Dorf %s. Die Programmpunkte stehen im Tagebuch (J).") % host.display_name, 16))
	_add_tabs(RUNNING_TABS)
	if _tab == TAB_CALENDAR:
		var calendar := CampCalendar.new()
		calendar.show_program(template, state.camp, state.camp.block_index)
		add_content(calendar)
	else:
		for line: String in progress_lines(state):
			add_content(make_label(line, 16))


## Das laufende Lager Zeile für Zeile: ✓ geschafft, ▶ jetzt, · kommt noch (auch für OpenCampPanel).
static func progress_lines(state: PlayerState) -> Array[String]:
	var lines: Array[String] = []
	var camp: CampState = state.camp
	var sorted: Array[Dictionary] = camp.sorted_program()
	for index: int in sorted.size():
		lines.append(block_line("✓" if index < camp.block_index else ("▶" if index == camp.block_index else "·"), camp.template(), sorted[index]))
	var is_last_evening: bool = camp.phase == CampState.RUNNING and camp.block_index >= sorted.size()
	if state.pfadiname.is_empty() or is_last_evening:  # mehr verrät das Programm nicht (Taufe, E-144)
		lines.append("%s  %s" % ["▶" if is_last_evening else "·", TranslationServer.translate("Letzter Abend: Lagerfeuer")])
	if camp.phase == CampState.TEARDOWN:
		lines.append(TranslationServer.translate("▶  Abbau: Zelte abbauen, Platz aufräumen, verabschieden."))
	return lines


static func block_line(mark: String, template: CampTemplate, block: Dictionary) -> String:
	return TranslationServer.translate("%s  Tag %d, %s: %s") % [mark, block["day"], TranslationServer.translate(GameData.camp_rules.slot_names[block["slot"]]),
		template.get_activity(block["activity"]).get("title", "")]
