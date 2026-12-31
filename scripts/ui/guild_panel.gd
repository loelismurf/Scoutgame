# Abteilungsfenster (Taste G, Abteilungstafel, Materiallager).
#   ohne Abteilung → Verzeichnis (beitreten) und Gründen (Name, Logo-Editor, Fahne, Krawatteneditor, Beschreibung)
#   mit Abteilung  → Übersicht, Mitglieder (Anfragen, Rollen), Lager, Protokoll, Einstellungen
# Alles geht als Anfrage an den Server (Client.guild); das Fenster zeigt nur den Zustand.
class_name GuildPanel
extends MenuPanel

const PAGE_DIRECTORY: String = "directory"
const PAGE_FOUND: String = "found"
const PAGE_OVERVIEW: String = "overview"
const PAGE_MEMBERS: String = "members"
const PAGE_STORAGE: String = "storage"
const PAGE_LOG: String = "log"
const PAGE_GROUPS: String = "groups"
const PAGE_CALENDAR: String = "calendar"
const PAGE_POLLS: String = "polls"
const PAGE_SETTINGS: String = "settings"
const ACTIVE: Color = Color(0.25, 0.5, 0.2)
## Symbol je Art von Chronik-Eintrag (DepartmentRegistry.CHRONICLE_…)
const CHRONICLE_SYMBOLS: Dictionary = {DepartmentRegistry.CHRONICLE_CAMP: "⛺", DepartmentRegistry.CHRONICLE_BUILDING: "⌂",
	DepartmentRegistry.CHRONICLE_MILESTONE: "✦", DepartmentRegistry.CHRONICLE_LEADERSHIP: "⚑"}
const INACTIVE: Color = Color(0.45, 0.4, 0.35)

var page: String = ""
## Entwurf für Gründen und Einstellungen (wird erst mit «Gründen»/«Speichern» an den Server geschickt).
var draft: Dictionary = {}
## Seiten Kleingruppen, Kalender und Abstimmungen
var _life: GuildLifePages
## Der Krawatteneditor ist offen (statt Gründen oder Einstellungen).
var _edits_tie: bool = false


func _ready() -> void:
	panel_width = 820.0
	super._ready()
	set_title("Abteilungen")
	Client.department_changed.connect(_refresh_if_visible)
	Client.inventory_changed.connect(_refresh_if_visible)
	reset_draft()
	_life = GuildLifePages.new(self)


func _refresh_if_visible() -> void:
	if visible and not _edits_tie:  # beim Malen würde ein Neuaufbau den Pinsel aus der Hand nehmen
		refresh()


## Seite wählen (Tafel → Übersicht, Materiallager → Lager). Auch für Tests.
func show_page(new_page: String) -> void:
	page = new_page
	_edits_tie = false
	refresh()


func reset_draft() -> void:
	draft = {"name": "", "description": "", "logo": {"shape": 0, "pattern": 1, "symbol": 0, "colors": [2, 4, 3]},
		"tie_colors": [2, 4], "ties": Department.ties_from_colors([2, 4]), "focus": GameData.logo_parts.focuses[0], "open": true}


func refresh() -> void:
	clear_content()
	var department: Department = Client.get_department()
	var pages: Array = [[PAGE_DIRECTORY, "Verzeichnis"], [PAGE_FOUND, "Gründen"]]
	if department != null:
		pages = [[PAGE_OVERVIEW, "Übersicht"], [PAGE_MEMBERS, "Mitglieder"], [PAGE_STORAGE, "Lager"],
			[PAGE_GROUPS, "Kleingruppen"], [PAGE_CALENDAR, "Kalender"], [PAGE_POLLS, "Abstimmungen"], [PAGE_LOG, "Protokoll"], [PAGE_DIRECTORY, "Verzeichnis"]]
		if _can(department, "can_edit_settings"):
			pages.append([PAGE_SETTINGS, "Einstellungen"])
	var page_ids: Array = pages.map(func(entry: Array) -> String: return entry[0])
	if not page in page_ids:
		page = pages[0][0]
	var tabs := HFlowContainer.new()
	for entry: Array in pages:
		var tab := Button.new()
		tab.text = entry[1]
		tab.toggle_mode = true
		tab.button_pressed = entry[0] == page
		tab.pressed.connect(show_page.bind(entry[0]))
		tabs.add_child(tab)
	add_content(tabs)
	set_title(department.name if department != null else tr("Abteilungen"))
	match page:
		PAGE_DIRECTORY: _show_directory(department)
		PAGE_FOUND: _show_editor(true)
		PAGE_OVERVIEW: _show_overview(department)
		PAGE_MEMBERS: _show_members(department)
		PAGE_STORAGE: _show_storage(department)
		PAGE_GROUPS: _life.show_groups(department)
		PAGE_CALENDAR: _life.show_calendar(department)
		PAGE_POLLS: _life.show_polls(department)
		PAGE_LOG: _show_log(department)
		PAGE_SETTINGS: _show_editor(false)


# --- Verzeichnis ------------------------------------------------------------------------------

func _show_directory(own: Department) -> void:
	var listing: Array = Client.get_department_public().get("directory", [])
	if listing.is_empty():
		add_content(make_label("Noch keine Abteilung auf diesem Server. Gründe die erste!", 17))
	var scroll := _scroll(380)
	for entry: Dictionary in listing:
		var row := HBoxContainer.new()
		row.add_child(LogoView.new(entry.get("logo", {}), 52))
		var info := make_label(tr("%s · %s · Mitglieder: %d · %s\n%s") % [entry.get("name", ""), tr(entry.get("focus", "")),
			int(entry.get("members", 0)), tr("offen") if entry.get("open", true) else tr("auf Anfrage"),
			entry.get("description", "")], 15)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		if own == null:
			var join := Button.new()
			join.text = "Beitreten" if entry.get("open", true) else "Anfragen"
			join.pressed.connect(Client.guild.bind("join", [entry.get("id", "")]))
			row.add_child(join)
		scroll.get_child(0).add_child(row)
	add_content(scroll)


# --- Gründen und Einstellungen (Logo-Editor) --------------------------------------------------

func _show_editor(founding: bool) -> void:
	var department: Department = Client.get_department()
	if not founding and department != null and draft.get("_from", "") != department.id:
		draft = {"_from": department.id, "description": department.description, "logo": department.logo.duplicate(true),
			"tie_colors": department.tie_colors.duplicate(), "ties": department.ties.duplicate(true), "focus": department.focus, "open": department.open}
	var state: PlayerState = Client.get_state()
	if founding and state != null and state.progression.get_stat("story_chapter") < GameData.guilds.found_after_chapter:
		add_content(make_label(tr("Eine Abteilung gründen kannst du nach Kapitel %d der Geschichte. Beitreten geht schon jetzt.") % GameData.guilds.found_after_chapter, 17))
		return
	if _edits_tie:
		_show_tie_editor()
		return
	var parts: LogoParts = GameData.logo_parts
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	var preview := VBoxContainer.new()
	var logo_view := LogoView.new(draft["logo"], 140)
	preview.add_child(logo_view)
	preview.add_child(make_label("Krawatte", 15))
	var tie_views := HBoxContainer.new()
	for pattern: Dictionary in [draft["ties"]["members"], draft["ties"]["leaders"]]:
		if not pattern.is_empty():
			tie_views.add_child(TieView.new(pattern, 68.0 if not (draft["ties"]["leaders"] as Dictionary).is_empty() else 140.0))
	preview.add_child(tie_views)
	var design := Button.new()
	design.name = "DesignTie"
	design.text = "Krawatte gestalten"
	design.pressed.connect(func() -> void:
		_edits_tie = true
		refresh())
	preview.add_child(design)
	preview.add_child(make_label("Fahne", 15))
	var tie_row := HBoxContainer.new()
	for slot: int in 2:
		tie_row.add_child(_color_button(draft["tie_colors"], slot))
	preview.add_child(tie_row)
	columns.add_child(preview)

	var form := VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if founding:
		var name_edit := LineEdit.new()
		name_edit.placeholder_text = tr("Name der Abteilung (z. B. Pfadi Bergfalken)")
		name_edit.max_length = GameData.guilds.name_max_length
		name_edit.text = draft.get("name", "")
		name_edit.text_changed.connect(func(text: String) -> void: draft["name"] = text)
		form.add_child(name_edit)
	var logo: Dictionary = draft["logo"]
	var pickers := GridContainer.new()
	pickers.columns = 2
	pickers.add_child(_cycle_button(tr("Form: %s"), parts.shapes, logo, "shape"))
	pickers.add_child(_cycle_button(tr("Muster: %s"), parts.patterns, logo, "pattern"))
	pickers.add_child(_cycle_button(tr("Symbol: %s"), parts.symbols, logo, "symbol"))
	var focus := OptionButton.new()
	for index: int in parts.focuses.size():
		focus.add_item(tr("Schwerpunkt: %s") % tr(parts.focuses[index]))
		if parts.focuses[index] == draft["focus"]:
			focus.select(index)
	focus.item_selected.connect(func(index: int) -> void: draft["focus"] = parts.focuses[index])
	pickers.add_child(focus)
	form.add_child(pickers)
	var color_row := HBoxContainer.new()
	var colors_label := make_label("Farben:", 15)
	colors_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	color_row.add_child(colors_label)
	for slot: int in 3:
		color_row.add_child(_color_button(logo["colors"], slot))
	var open_box := CheckBox.new()
	open_box.text = "Offen (ohne Anfrage beitreten)"
	open_box.button_pressed = draft["open"]
	open_box.toggled.connect(func(on: bool) -> void: draft["open"] = on)
	color_row.add_child(open_box)
	form.add_child(color_row)
	var description := LineEdit.new()
	description.placeholder_text = tr("Kurze Beschreibung (oder Bausteine unten antippen)")
	description.max_length = GameData.guilds.description_max_length
	description.text = draft["description"]
	description.text_changed.connect(func(text: String) -> void: draft["description"] = text)
	form.add_child(description)
	var snippets := HFlowContainer.new()
	for snippet: String in parts.description_snippets:
		var snippet_button := Button.new()
		snippet_button.text = snippet
		snippet_button.add_theme_font_size_override("font_size", 13)
		snippet_button.pressed.connect(func() -> void:
			draft["description"] = (String(draft["description"]) + " " + tr(snippet)).strip_edges().left(GameData.guilds.description_max_length)
			refresh())
		snippets.add_child(snippet_button)
	form.add_child(snippets)
	columns.add_child(form)
	add_content(columns)

	var submit := Button.new()
	submit.text = "Abteilung gründen" if founding else "Speichern"
	submit.pressed.connect(func() -> void:
		var settings: Dictionary = draft.duplicate(true)
		settings.erase("_from")
		if founding:
			Client.guild("found", [settings])
		else:
			settings.erase("name")
			Client.guild("settings", [department.version, settings]))
	add_content(submit)
	add_content(make_label("Kein Bild-Upload: Logos entstehen nur aus diesen Bausteinen. Namen und Texte prüft der Server (keine persönlichen Daten).", 13))


func _show_tie_editor() -> void:
	var editor := TieEditor.new(draft["ties"])
	editor.closed.connect(func() -> void:
		_edits_tie = false
		refresh())
	add_content(editor)


func _cycle_button(pattern: String, options: Array, target: Dictionary, key: String) -> Button:
	var button := Button.new()
	button.text = pattern % tr(String(options[int(target[key]) % options.size()]))
	button.pressed.connect(func() -> void:
		target[key] = (int(target[key]) + 1) % options.size()
		refresh())
	return button


func _color_button(target: Array, slot: int) -> Button:
	var parts: LogoParts = GameData.logo_parts
	var button := Button.new()
	button.custom_minimum_size = Vector2(34, 30)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = parts.color_at(target[slot])
	style.set_border_width_all(2)
	style.border_color = Color(0.15, 0.1, 0.05)
	for state_name: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state_name, style)
	button.tooltip_text = tr("Farbe wechseln")
	button.pressed.connect(func() -> void:
		target[slot] = (int(target[slot]) + 1) % parts.colors.size()
		refresh())
	return button


# --- Mit Abteilung ----------------------------------------------------------------------------

func _show_overview(department: Department) -> void:
	var now: int = int(Time.get_unix_time_from_system())
	var cfg: GuildConfig = GameData.guilds
	var head_row := HBoxContainer.new()
	head_row.add_child(LogoView.new(department.logo, 96))
	var plot_text: String = tr(String(cfg.plots.get(department.plot_id, ""))) if not department.plot_id.is_empty() else tr("noch keiner – auf der Abteilungswiese wählen")
	if HomeService.plot_of(get_tree(), Permissions.department_owner(department.id)) != null:
		plot_text = tr("beim Pfadiheim")
	var about := make_label(tr("%s\nSchwerpunkt: %s · %s · Mitglieder: %d\nMateriallagerplatz: %s · Vereinskasse: %d Batzen\nGegründet von %s") % [
		department.description, tr(department.focus), tr("offen") if department.open else tr("auf Anfrage"),
		department.members.size(), plot_text, department.cash, department.founder_name], 15)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(about)
	add_content(head_row)
	var head: String = department.head()
	if not department.election.is_empty():
		add_content(make_label(tr("Leitungswahl läuft: %d von %d Stimmen. Wähle unter «Mitglieder».") % [
			(department.election.get("votes", {}) as Dictionary).size(), (department.election.get("voters", []) as Array).size()], 16))
	elif head.is_empty() or not department.is_active_member(head, now, cfg.inactive_days):
		var election := Button.new()
		election.text = "Leitungswahl starten (Abteilungsleitung inaktiv)"
		election.pressed.connect(Client.guild.bind("election", []))
		add_content(election)
	var leave := Button.new()
	leave.text = "Austreten"
	leave.tooltip_text = tr("Eingelagertes Material bleibt bei der Abteilung.")
	leave.pressed.connect(func() -> void:
		if leave.text == tr("Wirklich austreten? (Material bleibt hier)"):
			Client.guild("leave", [])
		else:
			leave.text = tr("Wirklich austreten? (Material bleibt hier)"))
	if department.members.size() == 1:
		add_content(make_label(tr("Du bist das letzte Mitglied. Trittst du aus, kann niemand mehr beitreten, und nach %d Tagen wird die Abteilung mit allen Bauten gelöscht.")
			% cfg.empty_delete_days, 15))
	add_content(leave)


func _show_members(department: Department) -> void:
	var now: int = int(Time.get_unix_time_from_system())
	var cfg: GuildConfig = GameData.guilds
	var own_id: String = Client.get_state().account_id
	if not department.join_requests.is_empty() and _can(department, "can_accept_members"):
		add_content(make_label("Beitrittsanfragen", 18))
		for account_id: String in department.join_requests:
			var row := HBoxContainer.new()
			var who := make_label(String(department.join_requests[account_id].get("name", "?")), 16)
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(who)
			for answer: Array in [["Aufnehmen", true], ["Ablehnen", false]]:
				var button := Button.new()
				button.text = answer[0]
				button.pressed.connect(Client.guild.bind("answer", [account_id, answer[1]]))
				row.add_child(button)
			add_content(row)
	var voting: bool = not department.election.is_empty() and own_id in department.election.get("voters", [])
	var scroll := _scroll(340)
	var ids: Array = department.members.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _role_order(department.role_of(a)) < _role_order(department.role_of(b)))
	for account_id: String in ids:
		var active: bool = department.is_active_member(account_id, now, cfg.inactive_days)
		var row := HBoxContainer.new()
		var role: RoleData = GameData.get_role(department.role_of(account_id))
		var who := make_label(tr("%s – %s%s") % [department.member_name(account_id), role.display_name if role != null else "?",
			"" if active else tr(" (länger nicht da)")], 15)
		who.add_theme_color_override("font_color", ACTIVE if active else INACTIVE)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		if voting and active:
			var vote := Button.new()
			vote.text = "Wählen"
			vote.pressed.connect(Client.guild.bind("vote", [account_id]))
			row.add_child(vote)
		if account_id != own_id and _can(department, "can_assign_roles"):
			var roles := OptionButton.new()
			for option: RoleData in GameData.get_all_roles():
				if option.id == Department.ROLE_LEADER:
					continue
				roles.add_item(option.display_name)
				roles.set_item_metadata(roles.item_count - 1, option.id)
				if option.id == department.role_of(account_id):
					roles.select(roles.item_count - 1)
			roles.item_selected.connect(func(index: int) -> void:
				Client.guild("role", [department.version, account_id, String(roles.get_item_metadata(index))]))
			row.add_child(roles)
		if account_id != own_id and department.role_of(account_id) != Department.ROLE_LEADER \
				and (_can(department, "can_remove_members") or _can(department, "can_propose_removal")):
			var reason := LineEdit.new()
			reason.placeholder_text = tr("Begründung")
			reason.custom_minimum_size = Vector2(150, 0)
			row.add_child(reason)
			var remove := Button.new()
			remove.text = "Entfernen" if _can(department, "can_remove_members") else "Entfernen vorschlagen"
			remove.pressed.connect(func() -> void: Client.guild("remove", [account_id, reason.text]))
			row.add_child(remove)
		scroll.get_child(0).add_child(row)
	add_content(scroll)


func _show_storage(department: Department) -> void:
	add_content(make_label(tr("Einlagern kann jedes Mitglied. Entnehmen: %d Sachen pro Tag (Materialverantwortung unbegrenzt). Alles steht im Protokoll.") % GameData.guilds.withdraw_daily_limit, 14))
	add_content(CashBoxRow.new(department, Client.get_state().progression.batzen))
	_add_home_goal(department)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	columns.add_child(_item_column(tr("Im Materiallager"), department.storage, "withdraw", tr("Nehmen")))
	var backpack: Dictionary = {}
	var state: PlayerState = Client.get_state()
	for slot: Dictionary in state.inventory.get_slots():
		if not slot.is_empty() and not _is_personal(slot["id"]):
			backpack[slot["id"]] = state.inventory.count(slot["id"])
	columns.add_child(_item_column(tr("Im Rucksack"), backpack, "deposit", tr("Einlagern")))
	add_content(columns)


# Dinge, die einer Person gehören, nimmt kein Lager der Abteilung an. Darum stehen sie dort gar nicht zur Wahl.
static func _is_personal(item_id: String) -> bool:
	var item: ItemData = GameData.get_item(item_id)
	return item != null and item.is_personal


# Solange es kein Pfadiheim gibt: Was dafür schon beisammen ist.
func _add_home_goal(department: Department) -> void:
	if HomeService.plot_of(get_tree(), Permissions.department_owner(department.id)) != null:
		return
	for building: BuildingData in GameData.get_all_buildings():
		if building is HomePlotData and (building as HomePlotData).kind == HomePlotData.Kind.CLUB:
			var parts: PackedStringArray = [tr("Batzen %d/%d") % [department.cash, (building as HomePlotData).cash_cost]]
			for cost: ItemAmount in building.costs:
				parts.append("%s %d/%d" % [tr(cost.item.display_name), int(department.storage.get(cost.item.id, 0)), cost.amount])
			add_content(make_label(tr("Für das Grundstück eures Pfadiheims: %s") % " · ".join(parts), 14))


func _item_column(title: String, items: Dictionary, action: String, verb: String) -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(make_label(title, 18))
	if items.is_empty():
		column.add_child(make_label("leer", 15))
	var scroll := _scroll(320)
	for item_id: String in items:
		var item: ItemData = GameData.get_item(item_id)
		if item == null:
			continue
		var row := HBoxContainer.new()
		var label := make_label(tr("%d × %s") % [int(items[item_id]), item.display_name], 15)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(ItemIcon.with_label(item, 26.0, label))
		for amount: int in [1, mini(int(items[item_id]), 10)]:
			var button := Button.new()
			button.text = tr("%s %d") % [verb, amount]
			button.pressed.connect(Client.guild.bind(action, [item_id, amount]))
			row.add_child(button)
			if int(items[item_id]) <= 1:
				break
		scroll.get_child(0).add_child(row)
	column.add_child(scroll)
	return column


func _show_log(department: Department) -> void:
	var scroll := _scroll(400)
	var box: VBoxContainer = scroll.get_child(0)
	box.add_child(make_label("Chronik", 18))
	if department.chronicle.is_empty():
		box.add_child(make_label("Noch keine Erinnerungen.", 14))
	# Neueste zuerst; das Symbol zeigt die Art (Lager, Bau, Meilenstein …).
	var memories: Array = department.chronicle.duplicate()
	memories.reverse()
	for entry: Dictionary in memories:
		var symbol: String = CHRONICLE_SYMBOLS.get(String(entry.get("kind", "")), "★")
		box.add_child(make_label("%s %s – %s" % [symbol, _date(entry), entry.get("text", "")], 14))
	box.add_child(HSeparator.new())
	box.add_child(make_label("Protokoll (für alle Mitglieder sichtbar)", 18))
	var entries: Array = department.log.duplicate()
	entries.reverse()
	for entry: Dictionary in entries:
		box.add_child(make_label("%s – %s" % [_date(entry), entry.get("text", "")], 14))
	add_content(scroll)


# --- Hilfen -----------------------------------------------------------------------------------

func _can(department: Department, permission: String) -> bool:
	var state: PlayerState = Client.get_state()
	var role: RoleData = GameData.get_role(department.role_of(state.account_id)) if state != null else null
	return role != null and bool(role.get(permission))


func _role_order(role_id: String) -> int:
	var role: RoleData = GameData.get_role(role_id)
	return role.order if role != null else 99


func _scroll(height: float) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return scroll


static func _date(entry: Dictionary) -> String:
	var stamp: Dictionary = Time.get_datetime_dict_from_unix_time(int(entry.get("time", 0)))
	return "%02d.%02d.%d" % [stamp["day"], stamp["month"], stamp["year"]]
