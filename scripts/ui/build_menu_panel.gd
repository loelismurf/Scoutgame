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

# Wo die Figur steht: Danach richtet sich, was es zu bauen gibt.
var _place: BuildPlace.Kind = BuildPlace.Kind.OPEN

## Haken «Für die Abteilung bauen»: Der nächste Bau gehört der Abteilung.
var for_department: bool = false


func _ready() -> void:
	panel_width = COLUMNS * (TILE_SIZE.x + 8.0) + 24.0
	super()
	set_title("Bauen")


func refresh() -> void:
	clear_content()
	_shown = null
	_pinned = null
	var figure := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	_place = BuildPlace.at(get_tree(), Client.get_state(), figure.global_position) if figure != null else BuildPlace.Kind.OPEN
	add_content(make_label(BuildPlace.hint(_place), 14))
	_add_department_choice()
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
	if building is HomePlotData and _has_plot(building as HomePlotData):
		_info.add_child(make_label("Dein Grundstück steht schon. Ein Klick aufs Bild zieht damit um – das kostet nichts.", 14))
	else:
		var reason: String = _club_problem(building)
		if not reason.is_empty():
			var note: Label = make_label(reason, 14)
			note.add_theme_color_override("font_color", CraftingPanel.MISSING_COLOR)
			_info.add_child(note)
		_info.add_child(_make_materials(_needed_material(building), building))
	if not building.required_skill.is_empty():
		var need: Label = make_label(tr("Braucht %s (du: %d)") % [GameData.skill_text(building.required_skill, building.required_level),
			state.progression.skill_level(building.required_skill)], 14)
		if not _has_skill(building):
			need.add_theme_color_override("font_color", CraftingPanel.MISSING_COLOR)
		_info.add_child(need)
	if not building.anchor_hint.is_empty():
		_info.add_child(make_label(building.anchor_hint, 14))
	if building.is_for_camp() and not building.is_free() and not building.is_camp_site:
		_info.add_child(make_label("Lagerbau: nur rund um dein Lager, solange es läuft. Am Schluss baust du ihn ab und bekommst alles zurück.", 14))


## Bauplan, dessen Angaben gerade zu sehen sind (null = keiner).
func shown_building() -> BuildingData:
	return _shown


## Reicht alles, um diesen Bau zu beginnen? Der Server prüft es beim Bauen noch einmal.
func can_start(building: BuildingData) -> bool:
	if building is HomePlotData and _has_plot(building as HomePlotData):
		return true
	return _has_skill(building) and _club_problem(building).is_empty() and building.costs.all(func(cost: ItemAmount) -> bool:
		return _owned(cost.item.id, building) >= cost.amount)


func _sorted_buildings() -> Array:
	var buildings: Array = GameData.get_all_buildings().filter(func(building: BuildingData) -> bool:
		return BuildPlace.offers(_place, building, Client.get_state().camp))
	buildings.sort_custom(func(a: BuildingData, b: BuildingData) -> bool:
		if a.is_camp_site != b.is_camp_site:
			return a.is_camp_site  # wer ein Lager hat, sucht zuerst das
		if a.is_free() != b.is_free():
			return b.is_free()  # was es nur hier gibt, steht vorne
		return a.display_name < b.display_name)
	return buildings


# Nur wer für seine Abteilung bauen darf, sieht den Haken.
func _add_department_choice() -> void:
	var department: Department = Client.get_department()
	var role: RoleData = GameData.get_role(department.role_of(Client.get_state().account_id)) if department != null else null
	if role == null or not role.can_build and department.approved_builds.is_empty():
		for_department = false
		return
	var choice := CheckBox.new()
	choice.name = "ForDepartment"
	choice.text = tr("Für «%s» bauen (gehört dann der Abteilung)") % department.name
	choice.button_pressed = for_department
	choice.toggled.connect(func(on: bool) -> void: for_department = on)
	add_content(choice)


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
func _has_plot(data: HomePlotData) -> bool:
	var owner_text: String = Permissions.player_owner(Client.get_state().account_id)
	if data.kind == HomePlotData.Kind.CLUB:
		var department: Department = Client.get_department()
		if department == null:
			return false
		owner_text = Permissions.department_owner(department.id)
	return HomeService.plot_of(get_tree(), owner_text) != null


# Was dem Pfadiheim noch im Weg steht: keine Abteilung, falsche Rolle oder zu wenig in der Vereinskasse.
func _club_problem(building: BuildingData) -> String:
	var data := building as HomePlotData
	if data == null or data.kind != HomePlotData.Kind.CLUB:
		return ""
	var department: Department = Client.get_department()
	if department == null:
		return "Ein Pfadiheim baut man nur als Abteilung. Gründe eine oder tritt einer bei – an der Abteilungstafel."
	var role: RoleData = GameData.get_role(department.role_of(Client.get_state().account_id))
	if role == null or not role.can_choose_plot:
		return "Den Platz fürs Pfadiheim bestimmt die Leitung eurer Abteilung."
	if department.cash < data.cash_cost:
		return tr("Vereinskasse: %d von %d Batzen. Alle können bei der Vereinskiste einzahlen.") % [department.cash, data.cash_cost]
	return ""


# Fürs Pfadiheim zählt auch, was in der Vereinskiste liegt.
func _owned(item_id: String, building: BuildingData) -> int:
	var count: int = Client.get_state().inventory.count(item_id)
	var data := building as HomePlotData
	if data != null and data.kind == HomePlotData.Kind.CLUB and Client.get_department() != null:
		count += int(Client.get_department().storage.get(item_id, 0))
	return count


func _has_skill(building: BuildingData) -> bool:
	return Client.get_state().progression.has_skill(building.required_skill, building.required_level)


# Gegenstand-Id → Menge, für einfache Bauten und für alle Etappen zusammen.
func _needed_material(building: BuildingData) -> Dictionary:
	if building.is_project():
		return building.total_stage_costs()
	var needed: Dictionary = {}
	for cost: ItemAmount in building.costs:
		needed[cost.item.id] = cost.amount
	return needed


# Bild, Name und «hast/braucht». Fehlendes ist rot – ausser bei Baustellen, dort bringt man es später.
func _make_materials(needed: Dictionary, building: BuildingData) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 18)
	for item_id: String in needed:
		var item: ItemData = GameData.get_item(item_id)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 16)
		label.text = "%s %d/%d" % [tr(item.display_name), _owned(item_id, building), needed[item_id]]
		if not building.is_project() and _owned(item_id, building) < int(needed[item_id]):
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
