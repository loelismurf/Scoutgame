# Baustellenfenster (gemeinsames Bauen): Etappen mit Fortschritt, Material der laufenden Etappe
# (bringen), Mitarbeiten, Beitragsliste mit Anteilen und – für den Besitzer – wer mithelfen darf.
# Alles geht als Anfrage an den Server (Client.project); das Fenster zeigt nur den Stand der Baustelle.
class_name ProjectPanel
extends MenuPanel

const DONE: Color = Color(0.25, 0.5, 0.2)
const OPEN: Color = Color(0.45, 0.4, 0.35)

var site: BuildProject


func _ready() -> void:
	panel_width = 760.0
	super._ready()
	set_title("Baustelle")
	Server.building_changed.connect(func(instance: Node3D) -> void:
		if visible and instance == site:
			refresh())
	Client.inventory_changed.connect(func() -> void:
		if visible:
			refresh())


func open_site(new_site: BuildProject) -> void:
	site = new_site


func refresh() -> void:
	clear_content()
	if site == null or not is_instance_valid(site):
		return
	var building: BuildingData = site.get_building()
	var project: Dictionary = site.get_project()
	set_title(building.display_name)
	var current: int = int(project.get("stage", 0))
	var done: bool = site.is_done()
	var steps := HBoxContainer.new()
	for index: int in building.stages.size():
		var stage: BuildStageData = building.stages[index]
		var mark: String = "✔" if done or index < current else ("▶" if index == current else "○")
		var label := make_label("%s %s" % [mark, stage.display_name], 16)
		label.add_theme_color_override("font_color", DONE if done or index < current else OPEN)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		steps.add_child(label)
	add_content(steps)
	if done:
		add_content(make_label(tr("Fertig gebaut! Die Namen aller Helfenden stehen auf der Ehrentafel."), 16))
	else:
		_show_stage(building, project, building.stages[current])
	_show_contributions(project)
	_show_access()


func _show_stage(building: BuildingData, project: Dictionary, stage: BuildStageData) -> void:
	var inventory: Inventory = Client.get_state().inventory
	var missing: Dictionary = ProjectService.missing_for(building, project)
	add_content(make_label(tr("Etappe «%s» – Material:") % stage.display_name, 18))
	var grid := GridContainer.new()
	grid.columns = 3
	for cost: ItemAmount in stage.costs:
		var still: int = int(missing.get(cost.item.id, 0))
		var label := make_label(tr("%s: %d / %d (hast %d)") % [cost.item.display_name, cost.amount - still, cost.amount,
			inventory.count(cost.item.id)], 15)
		label.add_theme_color_override("font_color", DONE if still == 0 else OPEN)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(ItemIcon.with_label(cost.item, TilePanel.MATERIAL_ICON_SIZE, label))
		for amount: int in [1, still]:
			var button := Button.new()
			button.text = tr("Bringen %d") % amount
			button.disabled = still == 0 or inventory.count(cost.item.id) == 0
			button.pressed.connect(Client.project.bind("donate", site, [cost.item.id, maxi(amount, 1)]))
			grid.add_child(button)
	add_content(grid)
	var work := Button.new()
	work.text = tr("Mitarbeiten: %s (%d / %d)") % [stage.work_text, int(project.get("work", 0)), stage.work_steps]
	work.disabled = not missing.is_empty()
	work.pressed.connect(Client.project.bind("work", site, []))
	add_content(work)
	if not missing.is_empty():
		add_content(make_label("Mitarbeiten geht, sobald das Material dieser Etappe da ist.", 13))


func _show_contributions(project: Dictionary) -> void:
	add_content(HSeparator.new())
	add_content(make_label("Beitragsliste", 18))
	var contributions: Dictionary = project.get("contributions", {})
	if contributions.is_empty():
		add_content(make_label("Noch niemand – sei die oder der Erste!", 15))
		return
	var share_of: Dictionary = ProjectService.shares(project)
	var own_id: String = Client.get_state().account_id
	var ids: Array = contributions.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(share_of[a]) > float(share_of[b]))
	for account_id: String in ids:
		var entry: Dictionary = contributions[account_id]
		var text: String = tr("%s – %d Punkte (%d %%)") % [entry.get("name", "?"), int(entry.get("points", 0)),
			roundi(float(share_of[account_id]) * 100.0)]
		var label := make_label(("➤ " if account_id == own_id else "   ") + text, 15)
		add_content(label)


func _show_access() -> void:
	var state: PlayerState = Client.get_state()
	if site.is_done() or String(site.get_meta(&"owner", "")) != Permissions.player_owner(state.account_id):
		return
	var row := HBoxContainer.new()
	var who := make_label("Mithelfen dürfen:", 15)
	who.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(who)
	var access: String = String(site.get_meta(&"access", Permissions.ACCESS_OWNER))
	for option: Array in [[Permissions.ACCESS_OWNER, "nur ich"], [Permissions.ACCESS_DEPARTMENT, "meine Abteilung"],
			[Permissions.ACCESS_ALL, "alle"]]:
		var button := Button.new()
		button.text = option[1]
		button.toggle_mode = true
		button.button_pressed = access == option[0]
		button.pressed.connect(Client.project.bind("access", site, [option[0]]))
		row.add_child(button)
	add_content(row)
