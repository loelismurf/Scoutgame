# Baumenü: alle Baupläne als kleine Bilder. Mit der Maus darüber (oder mit den Pfeiltasten darauf) zeigt das Feld
# darunter, was der Bau braucht. Für Touch hat jedes Bild ein kleines «i»: Antippen hält die Angaben fest.
# Klick auf das Bild startet die Vorschau (BuildPlacer an der Spielerfigur), wenn alles da ist.
class_name BuildMenuPanel
extends MenuPanel

## Wird gesendet, wenn ein Bauplan gewählt wurde. Das HUD startet damit die Vorschau.
signal building_chosen(building: BuildingData)

const COLUMNS: int = 6
const TILE_SIZE := Vector2(98, 104)
const ICON_SIZE: float = 68.0
const INFO_BUTTON_SIZE: float = 30.0
const MATERIAL_ICON_SIZE: float = 30.0
const INFO_HEIGHT: float = 210.0
const LOCKED_TINT := Color(1, 1, 1, 0.62)
const HINT: String = "Fahr mit der Maus über ein Bild oder tippe auf «i»: Dann siehst du, was der Bau braucht."

# Feld unter den Bildern und was es gerade zeigt.
var _info: VBoxContainer
var _shown: BuildingData = null
# Mit «i» (oder Klick auf etwas, das noch nicht geht) festgehalten: bleibt stehen, wenn die Maus weggeht.
var _pinned: BuildingData = null


func _ready() -> void:
	panel_width = COLUMNS * (TILE_SIZE.x + 8.0) + 24.0
	super()
	set_title("Bauen")


func refresh() -> void:
	clear_content()
	_shown = null
	_pinned = null
	add_content(make_label("Gebaut wird in einer Bauzone oder im Lager auf deinem Lagerfeld – Baumhäuser an einem Baumhaus-Baum, Heime in jedem Dorf im offenen Land.", 14))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_content(grid)
	for building: BuildingData in _sorted_buildings():
		grid.add_child(_make_tile(building))
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, INFO_HEIGHT)
	add_content(frame)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 5)
	frame.add_child(_info)
	show_info(null)


## Zeigt im Feld unter den Bildern, was dieser Bau braucht (null = Hinweis zur Bedienung).
func show_info(building: BuildingData) -> void:
	_shown = building
	for child: Node in _info.get_children():
		_info.remove_child(child)
		child.queue_free()
	if building == null:
		_info.add_child(make_label(HINT, 15))
		return
	var state: PlayerState = Client.get_state()
	_info.add_child(make_label(building.display_name, 19))
	_info.add_child(make_label(building.description, 14))
	if building.is_project():
		_info.add_child(make_label(tr("Baustelle in %d Etappen – das Material bringt ihr nach und nach:") % building.stages.size(), 14))
	_info.add_child(_make_materials(_needed_material(building), state.inventory, building.is_project()))
	if not building.required_skill.is_empty():
		var skill: SkillData = GameData.get_skill(building.required_skill)
		var need: Label = make_label(tr("Braucht %s Stufe %d (du: %d)") % [skill.display_name if skill != null else building.required_skill,
			building.required_level, state.progression.skill_level(building.required_skill)], 14)
		if not _has_skill(building):
			need.add_theme_color_override("font_color", CraftingPanel.MISSING_COLOR)
		_info.add_child(need)
	if not building.anchor_hint.is_empty():
		_info.add_child(make_label(building.anchor_hint, 14))
	if not building.is_allowed_in(BuildZone.Kind.PUBLIC):
		_info.add_child(make_label("Lagerbau: nur auf deinem Lagerfeld, solange das Lager läuft. Am Schluss baust du ihn ab und bekommst alles zurück.", 14))
	if building is HomePlotData:
		_info.add_child(make_label("Du hast schon ein Grundstück: Mit einem Klick ziehst du um, kostenlos und mit allem, was darauf steht."
			if _moves_house(building) else "Geh in ein Dorf im offenen Land und such dir die Stelle selbst aus.", 14))


## Bauplan, dessen Angaben gerade zu sehen sind (null = keiner).
func shown_building() -> BuildingData:
	return _shown


## Reicht alles, um diesen Bau zu beginnen? Der Server prüft es beim Bauen noch einmal.
func can_start(building: BuildingData) -> bool:
	return _has_skill(building) and (Client.get_state().inventory.has_all(building.costs) or _moves_house(building))


func _sorted_buildings() -> Array:
	var buildings: Array = GameData.get_all_buildings().filter(func(building: BuildingData) -> bool: return not building.community)
	buildings.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.display_name < b.display_name)
	return buildings


func _make_tile(building: BuildingData) -> Control:
	var tile := Button.new()
	tile.name = building.id
	tile.theme_type_variation = &"PictureButton"
	tile.custom_minimum_size = TILE_SIZE
	tile.pressed.connect(_choose.bind(building))
	tile.mouse_entered.connect(show_info.bind(building))
	tile.focus_entered.connect(show_info.bind(building))
	tile.mouse_exited.connect(_leave.bind(building))

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.modulate = Color.WHITE if can_start(building) else LOCKED_TINT
	column.add_child(IconView.create(building.icon, ICON_SIZE))
	var label: Label = make_label(building.display_name, 13)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	tile.add_child(column)

	var info_button := Button.new()
	info_button.name = "Info"
	info_button.text = "i"
	info_button.focus_mode = Control.FOCUS_NONE
	info_button.add_theme_font_size_override("font_size", 15)
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		info_button.add_theme_stylebox_override(state, _round_box(Color(0.29, 0.42, 0.22) if state == &"normal" else Color(0.38, 0.54, 0.28)))
	info_button.size = Vector2.ONE * INFO_BUTTON_SIZE
	info_button.position = Vector2(TILE_SIZE.x - INFO_BUTTON_SIZE + 4.0, -4.0)
	info_button.pressed.connect(pin_info.bind(building))
	info_button.mouse_entered.connect(show_info.bind(building))
	tile.add_child(info_button)
	return tile


## Hält die Angaben fest, bis etwas anderes gezeigt wird («i» auf dem Bild).
func pin_info(building: BuildingData) -> void:
	_pinned = building
	show_info(building)


func _leave(_building: BuildingData) -> void:
	show_info(_pinned)


# Geht es noch nicht, zeigt der Klick, was fehlt.
func _choose(building: BuildingData) -> void:
	if can_start(building):
		building_chosen.emit(building)
	else:
		pin_info(building)


# Steht schon ein Grundstück dieser Art? Dann zieht man damit um (kostenlos).
func _moves_house(building: BuildingData) -> bool:
	var data := building as HomePlotData
	if data == null:
		return false
	var owner_text: String = Permissions.player_owner(Client.get_state().account_id)
	if data.kind == HomePlotData.Kind.CLUB:
		var department: Department = Client.get_department()
		if department == null:
			return false
		owner_text = Permissions.department_owner(department.id)
	return HomeService.plot_of(get_tree(), owner_text) != null


func _has_skill(building: BuildingData) -> bool:
	return building.required_skill.is_empty() \
		or Client.get_state().progression.skill_level(building.required_skill) >= building.required_level


# Gegenstand-Id → Menge, für einfache Bauten und für alle Etappen zusammen.
func _needed_material(building: BuildingData) -> Dictionary:
	if building.is_project():
		return building.total_stage_costs()
	var needed: Dictionary = {}
	for cost: ItemAmount in building.costs:
		needed[cost.item.id] = cost.amount
	return needed


# Bild, Name und «hast/braucht». Fehlendes ist rot – ausser bei Baustellen, dort bringt man es später.
func _make_materials(needed: Dictionary, inventory: Inventory, later: bool) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 18)
	for item_id: String in needed:
		var item: ItemData = GameData.get_item(item_id)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 16)
		label.text = "%s %d/%d" % [tr(item.display_name), inventory.count(item_id), needed[item_id]]
		if not later and inventory.count(item_id) < int(needed[item_id]):
			label.add_theme_color_override("font_color", CraftingPanel.MISSING_COLOR)
		var part: HBoxContainer = ItemIcon.with_label(item, MATERIAL_ICON_SIZE, label)
		part.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_child(part)
	return row


func _round_box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = Color(0.95, 0.9, 0.78)
	box.set_border_width_all(2)
	box.set_corner_radius_all(roundi(INFO_BUTTON_SIZE / 2.0))
	return box
