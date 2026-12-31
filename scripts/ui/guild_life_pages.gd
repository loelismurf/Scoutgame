# Seiten «Kleingruppen», «Kalender» und «Abstimmungen» im Abteilungsfenster (GuildPanel).
# Zeigt nur an und fragt an (Client.guild); die Regeln stehen in scripts/guilds/department_life.gd.
class_name GuildLifePages
extends RefCounted


var _panel: GuildPanel
## Angefangene Eingaben: Das Fenster baut sich bei jeder Änderung neu auf und darf sie nicht verlieren.
var _draft: Dictionary = {"name": "", "term": 0, "symbol": 0, "color": 0, "event": "", "days": 1, "hour": 19, "topic": "",
	"options": "", "item": "", "amount": 1, "building": ""}


func _init(panel: GuildPanel) -> void:
	_panel = panel


# --- Kleingruppen -----------------------------------------------------------------------------

func show_groups(department: Department) -> void:
	var own_id: String = _own_account()
	var own_group: String = department.subgroup_of(own_id)
	var scroll: ScrollContainer = _panel._scroll(420)
	var box: Node = scroll.get_child(0)
	if department.subgroups.is_empty():
		box.add_child(_panel.make_label("Noch keine Kleingruppe. Leitungen können eine gründen.", 16))
	for subgroup_id: String in department.subgroups:
		_add_group(box, department, subgroup_id, subgroup_id == own_group, own_group.is_empty())
	if own_group.is_empty() and _panel._can(department, "can_lead_subgroup"):
		_add_group_form(box)
	_panel.add_content(scroll)


func _add_group(box: Node, department: Department, subgroup_id: String, is_own: bool, may_join: bool) -> void:
	var subgroup: Dictionary = department.subgroups[subgroup_id]
	var parts: LogoParts = GameData.logo_parts
	var head := HBoxContainer.new()
	var title: Label = _panel.make_label("%s %s" % [parts.symbols[int(subgroup["symbol"])], DepartmentLife.title_of(subgroup)], 20)
	title.add_theme_color_override("font_color", parts.color_at(int(subgroup["color"])).darkened(0.35))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if may_join:
		head.add_child(_button("Mitmachen", Client.guild.bind("sub_join", [subgroup_id])))
	elif is_own:
		head.add_child(_button("Verlassen", Client.guild.bind("sub_leave", [])))
	box.add_child(head)
	var names: PackedStringArray = []
	for account_id: String in subgroup["members"]:
		names.append(department.member_name(account_id) + (" ★" if account_id == subgroup["lead"] else ""))
	box.add_child(_panel.make_label(_panel.tr("Dabei: %s") % ", ".join(names), 15))
	var leads: bool = subgroup["lead"] == _own_account() or _panel._can(department, "can_manage_subgroups")
	_add_goal(box, subgroup_id, subgroup, leads)
	_add_weekday(box, subgroup_id, subgroup, leads)
	if is_own:
		_add_chest(box, subgroup)
		var book: Array = (subgroup["book"] as Array).slice(-5)
		book.reverse()
		box.add_child(_panel.make_label("Gruppenbuch", 17))
		for entry: Dictionary in book:
			box.add_child(_panel.make_label("%s – %s" % [GuildPanel._date(entry), entry["text"]], 14))
	if leads:
		box.add_child(_confirm_button("Kleingruppe auflösen", "Wirklich auflösen?", Client.guild.bind("sub_dissolve", [subgroup_id])))
	box.add_child(HSeparator.new())


func _add_goal(box: Node, subgroup_id: String, subgroup: Dictionary, leads: bool) -> void:
	var goal: SubgroupGoal = GameData.get_goal(String((subgroup["goal"] as Dictionary).get("id", "")))
	if goal != null:
		box.add_child(_panel.make_label(_panel.tr("Ziel: %s – %s") % [_panel.tr(goal.display_name), _panel.tr(goal.description)], 15))
		var bar := ProgressBar.new()
		bar.max_value = goal.amount
		bar.value = int(subgroup["goal"]["progress"])
		bar.custom_minimum_size = Vector2(0, 22)
		box.add_child(bar)
	elif not leads:
		box.add_child(_panel.make_label("Im Moment kein gemeinsames Ziel.", 15))
	if leads:
		var picker := OptionButton.new()
		picker.name = "GoalPicker"
		picker.add_item(_panel.tr("Neues Ziel wählen …"))
		for option: SubgroupGoal in GameData.get_all_goals():
			picker.add_item("%s: %s" % [_panel.tr(option.display_name), _panel.tr(option.description)])
			picker.set_item_metadata(picker.item_count - 1, option.id)
		picker.item_selected.connect(func(index: int) -> void:
			if index > 0:
				Client.guild("sub_goal", [subgroup_id, String(picker.get_item_metadata(index))]))
		box.add_child(picker)


func _add_weekday(box: Node, subgroup_id: String, subgroup: Dictionary, leads: bool) -> void:
	var days: Array = _weekday_names()
	var day: int = int(subgroup["weekday"])
	if not leads:
		if day >= 0:
			box.add_child(_panel.make_label(_panel.tr("Gruppentag (Spielzeit): %s") % _panel.tr(days[day]), 15))
		return
	var picker := OptionButton.new()
	picker.add_item(_panel.tr("Kein Gruppentag"))
	for index: int in days.size():
		picker.add_item(_panel.tr("Gruppentag (Spielzeit): %s") % _panel.tr(days[index]))
	picker.select(day + 1)
	picker.item_selected.connect(func(index: int) -> void: Client.guild("sub_day", [subgroup_id, index - 1]))
	box.add_child(picker)


# Kiste: herausnehmen, was drin ist, und hineinlegen, was man dabeihat.
func _add_chest(box: Node, subgroup: Dictionary) -> void:
	box.add_child(_panel.make_label("Gruppenkiste (beim Materiallager)", 17))
	var flow := HFlowContainer.new()
	for item_id: String in subgroup["chest"]:
		var item: ItemData = GameData.get_item(item_id)
		if item != null:
			flow.add_child(_button(_panel.tr("Nehmen: %d × %s") % [int(subgroup["chest"][item_id]), _panel.tr(item.display_name)],
				Client.guild.bind("sub_chest", [item_id, -1])))
	box.add_child(flow)
	var state: PlayerState = Client.get_state()
	var give := OptionButton.new()
	give.add_item(_panel.tr("Etwas hineinlegen …"))
	var seen: Dictionary = {}
	for slot: Dictionary in state.inventory.get_slots():
		if not slot.is_empty() and not seen.has(slot["id"]) and not GuildPanel._is_personal(slot["id"]):
			seen[slot["id"]] = true
			give.add_item(_panel.tr("%d × %s") % [state.inventory.count(slot["id"]), _panel.tr(GameData.get_item(slot["id"]).display_name)])
			give.set_item_metadata(give.item_count - 1, slot["id"])
	give.item_selected.connect(func(index: int) -> void:
		if index > 0:
			var item_id: String = give.get_item_metadata(index)
			Client.guild("sub_chest", [item_id, Client.get_state().inventory.count(item_id)]))
	box.add_child(give)


func _add_group_form(box: Node) -> void:
	var parts: LogoParts = GameData.logo_parts
	var terms: Array[String] = GameData.guilds.subgroup_terms
	box.add_child(_panel.make_label("Kleingruppe gründen", 18))
	var row := HBoxContainer.new()
	row.add_child(_picker(terms, "term"))
	row.add_child(_line("name", "Name, z. B. Adler", GameData.guilds.name_max_length))
	row.add_child(_picker(parts.symbols, "symbol"))
	var colors: Array = [int(_draft["color"])]
	var color: Button = _panel._color_button(colors, 0)
	color.pressed.connect(func() -> void:
		_draft["color"] = colors[0]
		_panel.refresh.call_deferred())
	row.add_child(color)
	row.add_child(_button("Gründen", func() -> void:
		Client.guild("sub_found", [{"name": _draft["name"], "term": terms[int(_draft["term"])],
			"symbol": int(_draft["symbol"]), "color": int(_draft["color"])}])))
	box.add_child(row)


# --- Kalender ---------------------------------------------------------------------------------

func show_calendar(department: Department) -> void:
	var scroll: ScrollContainer = _panel._scroll(330)
	var box: Node = scroll.get_child(0)
	var own_id: String = _own_account()
	if department.events.is_empty():
		box.add_child(_panel.make_label("Noch keine Termine.", 16))
	for event: Dictionary in department.events:
		var row := HBoxContainer.new()
		var going: Array = event["going"]
		var names: String = ", ".join(PackedStringArray(going.map(department.member_name)))
		var label: Label = _panel.make_label("%s  ·  %s%s\n%s" % [local_time(int(event["at"])), event["title"],
			_panel.tr(" (Vorschlag von %s)") % event["by_name"] if event["proposed"] else "",
			_panel.tr("Dabei: %s") % (names if not names.is_empty() else "–")], 15)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		if event["proposed"] and _panel._can(department, "can_add_events"):
			row.add_child(_button("Annehmen", Client.guild.bind("event_answer", [event["id"], true])))
			row.add_child(_button("Ablehnen", Client.guild.bind("event_answer", [event["id"], false])))
		else:
			row.add_child(_button("Doch nicht" if own_id in going else "Ich bin dabei", Client.guild.bind("event_going", [event["id"], not own_id in going])))
		if event["by"] == own_id or _panel._can(department, "is_leader"):
			row.add_child(_button("Streichen", Client.guild.bind("event_remove", [event["id"]])))
		box.add_child(row)
	var days: Array = _weekday_names()
	for subgroup: Dictionary in department.subgroups.values():
		if int(subgroup["weekday"]) >= 0:
			box.add_child(_panel.make_label(_panel.tr("Jeden %s in der Spielzeit: %s") % [_panel.tr(days[int(subgroup["weekday"])]), DepartmentLife.title_of(subgroup)], 15))
	_panel.add_content(scroll)
	_panel.add_content(_panel.make_label("Neuer Termin (echte Uhrzeit auf deinem Computer)" if _panel._can(department, "can_add_events")
		else "Termin vorschlagen (echte Uhrzeit auf deinem Computer)", 17))
	var form := HBoxContainer.new()
	form.add_child(_line("event", "Was?", GameData.guilds.poll_text_max_length))
	form.add_child(_number("days", 0, GameData.guilds.max_events_ahead_days - 1, "in %d Tagen"))
	form.add_child(_number("hour", 0, 23, "um %d Uhr"))
	form.add_child(_button("Eintragen", func() -> void:
		Client.guild("event", [_draft["event"], unix_for(int(_draft["days"]), int(_draft["hour"]))])
		_draft["event"] = ""))
	_panel.add_content(form)
	var templates := HFlowContainer.new()
	for title: String in GameData.guilds.event_titles:
		templates.add_child(_button(title, func() -> void:
			_draft["event"] = _panel.tr(title)
			_panel.refresh.call_deferred()))
	_panel.add_content(templates)


## Zeitpunkt «in so vielen Tagen um diese Stunde» nach der Uhr dieses Computers, als Unix-Sekunden.
static func unix_for(days: int, hour: int) -> int:
	var bias: int = int(Time.get_time_zone_from_system()["bias"]) * 60
	var local_now: int = int(Time.get_unix_time_from_system()) + bias
	return floori(local_now / 86400.0) * 86400 + days * 86400 + hour * 3600 - bias


static func local_time(unix: int) -> String:
	var bias: int = int(Time.get_time_zone_from_system()["bias"]) * 60
	var stamp: Dictionary = Time.get_datetime_dict_from_unix_time(unix + bias)
	return "%02d.%02d. %02d:%02d" % [stamp["day"], stamp["month"], stamp["hour"], stamp["minute"]]


# --- Abstimmungen und Kasse -------------------------------------------------------------------

func show_polls(department: Department) -> void:
	var scroll: ScrollContainer = _panel._scroll(430)
	var box: Node = scroll.get_child(0)
	var own_id: String = _own_account()
	for consent: Dictionary in department.consents:
		_add_consent(box, department, consent, own_id)
	if department.polls.is_empty():
		box.add_child(_panel.make_label("Im Moment keine Abstimmung.", 16))
	var polls: Array = department.polls.duplicate()
	polls.reverse()
	for poll: Dictionary in polls:
		_add_poll(box, poll, own_id)
	for building_id: String in department.approved_builds:
		var building: BuildingData = GameData.get_building(building_id)
		if building != null:
			box.add_child(_panel.make_label(_panel.tr("Beschlossen: %s – alle Mitglieder dürfen damit beginnen (Baumenü, Haken «Für die Abteilung»).") % _panel.tr(building.display_name), 15))
	box.add_child(HSeparator.new())
	box.add_child(_panel.make_label("Neue Frage", 17))
	var row := HBoxContainer.new()
	row.add_child(_line("topic", "Worum geht es?", GameData.guilds.poll_text_max_length))
	row.add_child(_line("options", "Antworten mit Komma, leer: Ja/Nein", 200))
	row.add_child(_button("Fragen", func() -> void:
		Client.guild("poll", [_draft["topic"], Array(String(_draft["options"]).split(",", false))])
		_draft["topic"] = ""
		_draft["options"] = ""))
	box.add_child(row)
	_add_build_proposal(box)
	if _panel._can(department, "can_spend"):
		_add_purchase(box, department)
	if _panel._can(department, "is_leader"):
		box.add_child(HSeparator.new())
		box.add_child(_confirm_button("Abteilung auflösen (Abstimmung)", "Wirklich darüber abstimmen lassen?", Client.guild.bind("poll_dissolve", [])))
	_panel.add_content(scroll)


func _add_consent(box: Node, department: Department, consent: Dictionary, own_id: String) -> void:
	var row := HBoxContainer.new()
	var label: Label = _panel.make_label(_panel.tr("Zustimmung nötig: %s (von %s)") % [consent["text"], consent["by_name"]], 15)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var problem: String = DepartmentLife.consent_problem(department, consent, own_id, int(Time.get_unix_time_from_system()))
	if problem.is_empty():
		row.add_child(_button("Zustimmen", Client.guild.bind("consent", [consent["id"], true])))
	if problem.is_empty() or consent["by"] == own_id:
		row.add_child(_button("Zurückziehen" if consent["by"] == own_id else "Ablehnen", Client.guild.bind("consent", [consent["id"], false])))
	box.add_child(row)
	if consent["by"] == own_id and not problem.is_empty():
		box.add_child(_panel.make_label(problem, 13))


func _add_poll(box: Node, poll: Dictionary, own_id: String) -> void:
	var running: bool = int(poll["result"]) == DepartmentLife.RUNNING
	var votes: Dictionary = poll["votes"]
	var topic: String = _panel.tr("Bauen wir «%s»?") % _panel.tr(poll["topic"]) if poll["kind"] == DepartmentLife.POLL_BUILD else String(poll["topic"])
	box.add_child(_panel.make_label(topic, 17))
	var counts: Array[int] = DepartmentLife.count_votes(poll)
	if running:
		box.add_child(_panel.make_label(_panel.tr("Von %s · %d von %d Stimmen · bis %s") % [poll["by_name"], votes.size(),
			(poll["voters"] as Array).size(), local_time(int(poll["ends_at"]))], 14))
	var row := HFlowContainer.new()
	for index: int in counts.size():
		var text: String = "%s (%d)" % [poll["options"][index], counts[index]]
		if running and own_id in poll["voters"]:
			var button: Button = _button(("✔ " if int(votes.get(own_id, -1)) == index else "") + text, Client.guild.bind("poll_vote", [poll["id"], index]))
			row.add_child(button)
		else:
			var label: Label = _panel.make_label(("✔ " if int(poll["result"]) == index else "") + text + "   ", 15)
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(label)
	box.add_child(row)


func _add_build_proposal(box: Node) -> void:
	var picker := OptionButton.new()
	picker.add_item(_panel.tr("Einen Bau vorschlagen …"))
	for building: BuildingData in GameData.get_all_buildings():
		if DepartmentLife.can_propose(building):
			picker.add_item(_panel.tr(building.display_name))
			picker.set_item_metadata(picker.item_count - 1, building.id)
	picker.item_selected.connect(func(index: int) -> void:
		if index > 0:
			Client.guild("poll_build", [String(picker.get_item_metadata(index))]))
	box.add_child(picker)


func _add_purchase(box: Node, department: Department) -> void:
	box.add_child(HSeparator.new())
	box.add_child(_panel.make_label(_panel.tr("Einkaufen aus der Vereinskasse (%d Batzen)") % department.cash, 17))
	var row := HBoxContainer.new()
	var picker := OptionButton.new()
	for item: ItemData in DepartmentLife.items_to_buy():
		picker.add_item(_panel.tr("%s (%d Batzen)") % [_panel.tr(item.display_name), item.buy_price])
		picker.set_item_metadata(picker.item_count - 1, item.id)
		if item.id == _draft["item"]:
			picker.select(picker.item_count - 1)
	_draft["item"] = picker.get_selected_metadata()
	picker.item_selected.connect(func(index: int) -> void: _draft["item"] = picker.get_item_metadata(index))
	row.add_child(picker)
	row.add_child(_number("amount", 1, 99, "%d Stück"))
	row.add_child(_button("Kaufen", func() -> void: Client.guild("spend", [_draft["item"], int(_draft["amount"])])))
	box.add_child(row)
	box.add_child(_panel.make_label("Die Ware kommt ins Materiallager. Grössere Ausgaben braucht eine zweite Person.", 13))


# --- Hilfen -----------------------------------------------------------------------------------

func _own_account() -> String:
	var state: PlayerState = Client.get_state()
	return state.account_id if state != null else ""


func _weekday_names() -> Array:
	return (load(WorldClock.CONFIG_PATH) as TimeConfig).weekday_names


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	return button


# Zweimal drücken: Der erste Klick fragt nach.
func _confirm_button(text: String, question: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.set_meta(&"asked", false)
	button.pressed.connect(func() -> void:
		if button.get_meta(&"asked"):
			action.call()
		button.set_meta(&"asked", true)
		button.text = question)
	return button


func _line(key: String, placeholder: String, max_length: int) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	edit.max_length = max_length
	edit.text = _draft[key]
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_changed.connect(func(text: String) -> void: _draft[key] = text)
	return edit


func _number(key: String, lowest: int, highest: int, pattern: String) -> SpinBox:
	var spin := SpinBox.new()
	var parts: PackedStringArray = _panel.tr(pattern).split("%d")
	spin.prefix = parts[0].strip_edges()
	spin.suffix = parts[1].strip_edges()
	spin.min_value = lowest
	spin.max_value = highest
	spin.value = _draft[key]
	spin.custom_minimum_size = Vector2(150, 0)
	spin.value_changed.connect(func(value: float) -> void: _draft[key] = int(value))
	return spin


func _picker(options: Array, key: String) -> OptionButton:
	var picker := OptionButton.new()
	for option: String in options:
		picker.add_item(_panel.tr(option))
	picker.select(int(_draft[key]))
	picker.item_selected.connect(func(index: int) -> void: _draft[key] = index)
	return picker
