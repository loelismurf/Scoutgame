# Baumenü: listet alle Baupläne mit Kosten. «Bauen» schliesst das Menü und startet die Vorschau
# (BuildPlacer an der Spielerfigur). Gebaut wird erst, wenn man in der Vorschau klickt.
class_name BuildMenuPanel
extends MenuPanel

## Wird gesendet, wenn ein Bauplan gewählt wurde. Das HUD startet damit die Vorschau.
signal building_chosen(building: BuildingData)


func _ready() -> void:
	super()
	set_title("Bauen")


func refresh() -> void:
	clear_content()
	var inventory: Inventory = Client.get_state().inventory
	add_content(make_label("Gebaut wird in einer Bauzone – Baumhäuser an einem Baumhaus-Baum, Heime in jedem Dorf im offenen Land.", 14))
	var buildings: Array = GameData.get_all_buildings()
	buildings.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.display_name < b.display_name)
	for building: BuildingData in buildings:
		add_content(_make_row(building, inventory))


func _make_row(building: BuildingData, inventory: Inventory) -> Control:
	var row := HBoxContainer.new()
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(make_label(building.display_name, 18))
	texts.add_child(make_label(building.description, 14))
	var allowed: bool = inventory.has_all(building.costs) or (building is HomePlotData and _has_plot(building as HomePlotData))
	if building.is_project():
		var parts: PackedStringArray = []
		var total: Dictionary = building.total_stage_costs()
		for item_id: String in total:
			parts.append(tr("%d %s") % [total[item_id], GameData.get_item(item_id).display_name])
		texts.add_child(make_label(tr("Baustelle in %d Etappen, gemeinsam: %s") % [building.stages.size(), ", ".join(parts)], 14))
	else:
		texts.add_child(CraftingPanel.make_ingredient_label(building.costs, inventory, self))
	if not building.anchor_hint.is_empty():
		texts.add_child(make_label(building.anchor_hint, 14))
	if not building.required_skill.is_empty():
		var skill: SkillData = GameData.get_skill(building.required_skill)
		var level: int = Client.get_state().progression.skill_level(building.required_skill)
		var need := make_label(tr("Braucht %s Stufe %d (du: %d)") % [skill.display_name if skill != null else building.required_skill,
			building.required_level, level], 14)
		if level < building.required_level:
			need.add_theme_color_override("font_color", CraftingPanel.MISSING_COLOR)
			allowed = false
		texts.add_child(need)
	var button := Button.new()
	button.text = "Baustelle einrichten" if building.is_project() else "Bauen"
	if building is HomePlotData:
		button.text = "Umziehen" if _has_plot(building as HomePlotData) else "Platz suchen"
	button.disabled = not allowed
	button.pressed.connect(building_chosen.emit.bind(building))
	row.add_child(button)
	return row


# Steht schon ein Grundstück dieser Art? Dann zieht man damit um (kostenlos).
func _has_plot(data: HomePlotData) -> bool:
	var owner_text: String = Permissions.player_owner(Client.get_state().account_id)
	if data.kind == HomePlotData.Kind.CLUB:
		var department: Department = Client.get_department()
		if department == null:
			return false
		owner_text = Permissions.department_owner(department.id)
	return HomeService.plot_of(get_tree(), owner_text) != null
