# Heim-Fenster (Schild am Gartentor oder Taste B auf dem eigenen Grundstück). Seiten:
#   Bauen      alle Bauelemente nach Kategorie, mit Suche und Vorschau
#   Räume      welche Räume es gibt und was für den nächsten noch fehlt
#   Ausbau     Obergeschoss, Keller, Estrich freischalten; umziehen
#   Baupläne   fertige Häuser für ein leeres Grundstück
#   Material   Vorrat des Heims
class_name HomePanel
extends MenuPanel

## Ein Bauteil wurde gewählt – das HUD startet die Vorschau.
signal element_chosen(element: HomeElementData)
signal demolish_chosen
## Bänke, Feuerstellen und andere Bauten: das gewöhnliche Baumenü.
signal objects_chosen
signal move_chosen(data: HomePlotData)

const PAGES: Dictionary[String, String] = {"build": "Bauen", "rooms": "Räume", "stage": "Ausbau", "plans": "Baupläne", "store": "Material"}
const LIST_HEIGHT: float = 380.0

var plot: HomePlot = null
var page: String = "build"
var category: int = 0
var search: String = ""

var _list: VBoxContainer
var _preview: HomePreview
var _preview_text: Label


func _init() -> void:
	panel_width = 880.0


func _ready() -> void:
	super()
	Client.request_finished.connect(func(action: StringName, _ok: bool, _target: Variant) -> void:
		if visible and action == &"home":
			refresh())


func open_plot(new_plot: HomePlot) -> void:
	plot = new_plot


func refresh() -> void:
	clear_content()
	if not is_instance_valid(plot):
		return
	set_title(String(plot.get_project().get("name", "")))
	if not _may_build():
		add_content(make_label("Willkommen! Schau dich gern um. Bauen dürfen hier nur die Leute, denen das Heim gehört."))
		_add_rooms()
		return
	var tabs := HBoxContainer.new()
	add_content(tabs)
	for id: String in PAGES:
		var tab := Button.new()
		tab.text = PAGES[id]
		tab.toggle_mode = true
		tab.button_pressed = id == page
		tab.pressed.connect(func() -> void:
			page = id
			refresh())
		tabs.add_child(tab)
	match page:
		"build": _add_catalog()
		"rooms": _add_rooms()
		"stage": _add_stages()
		"plans": _add_plans()
		"store": _add_store()


func _may_build() -> bool:
	return HomeService.may_build(plot, Client.get_state().account_id)


func _store() -> Dictionary:
	return HomeService.store_of(plot, Client.get_department())


# Rucksack und Lager zusammen.
func _owned(item_id: String) -> int:
	return Client.get_state().inventory.count(item_id) + int(_store().get(item_id, 0))


func _has_all(costs: Array[ItemAmount]) -> bool:
	return costs.all(func(cost: ItemAmount) -> bool: return _owned(cost.item.id) >= cost.amount)


func _cost_text(costs: Array[ItemAmount]) -> String:
	var parts: PackedStringArray = []
	for cost: ItemAmount in costs:
		parts.append(tr("%d %s (%d da)") % [cost.amount, tr(cost.item.display_name), _owned(cost.item.id)])
	return ", ".join(parts)


# --------------------------------------------------------------------------------------------
# Bauen
# --------------------------------------------------------------------------------------------

func _add_catalog() -> void:
	var tools := HBoxContainer.new()
	add_content(tools)
	var field := LineEdit.new()
	field.placeholder_text = tr("Suchen, z. B. Sofa")
	field.text = search
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(func(text: String) -> void:
		search = text
		_fill_list())
	tools.add_child(field)
	var demolish := Button.new()
	demolish.text = "Abbauen"
	demolish.pressed.connect(demolish_chosen.emit)
	tools.add_child(demolish)
	var objects := Button.new()
	objects.name = "Objects"
	objects.text = "Andere Bauten"
	objects.tooltip_text = tr("Sitzbank, Feuerstelle, Nähtisch und mehr für den Garten")
	objects.pressed.connect(objects_chosen.emit)
	tools.add_child(objects)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_content(row)
	var categories: VBoxContainer = _scroll(row, 190.0)
	for index: int in GameData.homes.categories.size():
		var button := Button.new()
		button.text = GameData.homes.categories[index].name
		button.toggle_mode = true
		button.button_pressed = index == category
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(func() -> void:
			category = index
			search = ""
			refresh())
		categories.add_child(button)
	_list = _scroll(row, 0.0)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 230.0
	row.add_child(side)
	_preview = HomePreview.new()
	_preview.custom_minimum_size = Vector2(230, 230)
	side.add_child(_preview)
	_preview_text = make_label("", 14)
	side.add_child(_preview_text)
	_fill_list()


func _fill_list() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	var found: Array[HomeElementData] = matching(search, category)
	for element: HomeElementData in found:
		var button := Button.new()
		button.text = element.display_name
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.modulate.a = 1.0 if _has_all(element.costs) else 0.55
		button.mouse_entered.connect(_show_element.bind(element))
		button.focus_entered.connect(_show_element.bind(element))
		button.pressed.connect(element_chosen.emit.bind(element))
		_list.add_child(button)
	if found.is_empty():
		_list.add_child(make_label("Dazu gibt es nichts.", 16))
	else:
		_show_element(found[0])


## Elemente zur Suche (über alle Kategorien) oder die der gewählten Kategorie.
static func matching(text: String, in_category: int) -> Array[HomeElementData]:
	var wanted: String = text.strip_edges().to_lower()
	var result: Array[HomeElementData] = []
	if wanted.is_empty():
		result.assign(GameData.homes.categories[in_category].elements)
		return result
	for element: HomeElementData in GameData.homes.all_elements():
		if TranslationServer.translate(element.display_name).to_lower().contains(wanted):
			result.append(element)
	return result


func _show_element(element: HomeElementData) -> void:
	_preview.show_element(element)
	_preview_text.text = "%s\n%s\n%s" % [tr(element.display_name), tr(element.description), _cost_text(element.costs)]


func _scroll(parent: Control, width: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(width, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if width <= 0.0:
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


# --------------------------------------------------------------------------------------------
# Räume, Ausbau, Baupläne, Material
# --------------------------------------------------------------------------------------------

func _add_rooms() -> void:
	var rooms: Array[HomeRooms.Room] = HomeRooms.find(plot)
	var box := HBoxContainer.new()
	add_content(box)
	var list: VBoxContainer = _scroll(box, 0.0)
	for kind: Dictionary in GameData.homes.rooms:
		var is_there: bool = rooms.any(func(room: HomeRooms.Room) -> bool: return kind.id in room.kinds)
		var title: Label = make_label("%s  %s" % ["✔" if is_there else "○", tr(kind.name)], 18)
		list.add_child(title)
		list.add_child(make_label(tr(kind.text) if is_there else "%s %s" % [tr(kind.text), _missing_text(rooms, kind)], 14))


# Was im Raum fehlt, der dieser Raumart am nächsten kommt.
func _missing_text(rooms: Array[HomeRooms.Room], kind: Dictionary) -> String:
	var best: Dictionary = kind.needs
	var best_count: int = 1000
	for room: HomeRooms.Room in rooms:
		var missing: Dictionary = HomeRooms.missing(room, kind)
		if missing.has("level"):
			continue
		var count: int = missing.values().reduce(func(sum: int, value: int) -> int: return sum + value, 0)
		if count < best_count:
			best_count = count
			best = missing
	var parts: PackedStringArray = []
	for tag: String in best:
		parts.append("%d × %s" % [int(best[tag]), tr(GameData.homes.tag_names[tag])])
	if kind.has("level"):
		parts.append(tr("im Geschoss: %s") % tr(HomeGrid.LEVEL_NAMES[int(kind.level)]))
	return tr("Es fehlt: %s.") % ", ".join(parts)


func _add_stages() -> void:
	var config: HomeConfig = GameData.home_config
	for index: int in config.max_stage():
		var stage: int = index + 1
		if stage <= plot.stage():
			add_content(make_label("✔  %s" % tr(config.stage_names[index]), 18))
			continue
		var costs: Array[ItemAmount] = HomeService.amounts(config.stage_costs[index - 1])
		_add_offer(tr(config.stage_names[index]), _cost_text(costs), "Ausbauen", stage == plot.stage() + 1 and _has_all(costs),
			Client.home.bind("stage", plot))
	add_content(make_label(tr("%d von %d Bauteilen") % [plot.pieces.size(), config.max_pieces(plot.data().kind)], 14))
	_add_offer("Umziehen", "Irgendwohin im Land – alles kommt mit. Geh zuerst zum neuen Platz und öffne dort das Baumenü.",
		"Platz suchen", true, func() -> void: move_chosen.emit(plot.data()))
	if plot.data().kind == HomePlotData.Kind.HOME:
		_add_offer("Grundstück aufgeben", "Geht nur, wenn nichts mehr darauf steht.", "Aufgeben", plot.pieces.is_empty(), func() -> void:
			Client.home("leave", plot)
			close_requested.emit())


func _add_plans() -> void:
	add_content(make_label("Ein fertiges Haus auf einen Schlag – danach kannst du alles umbauen. Das Grundstück muss dafür leer sein.", 14))
	var box := HBoxContainer.new()
	add_content(box)
	var list: VBoxContainer = _scroll(box, 0.0)
	for id: String in GameData.homes.blueprints:
		var blueprint: Dictionary = GameData.homes.blueprints[id]
		if int(blueprint.cells) > plot.cells():
			continue
		var costs: Array[ItemAmount] = HomeService.amounts(GameData.homes.blueprint_costs(id, plot.stage(), GameData.home_config))
		_add_offer(tr(blueprint.name), "%s\n%s" % [tr(blueprint.text), _cost_text(costs)], "Bauen", plot.pieces.is_empty() and _has_all(costs),
			Client.home.bind("blueprint", plot, id), list)


func _add_store() -> void:
	add_content(make_label("Gebaut wird mit dem Rucksack und mit diesem Vorrat. Abgebautes landet hier." if plot.data().kind == HomePlotData.Kind.HOME
		else "Gebaut wird mit dem Rucksack und mit dem Materiallager der Abteilung. Abgebautes landet dort.", 14))
	var ids: Dictionary = {}
	for element: HomeElementData in GameData.homes.all_elements():
		for cost: ItemAmount in element.costs:
			ids[cost.item.id] = true
	for item_id: String in _store():
		ids[item_id] = true
	for item_id: String in ids:
		var carried: int = Client.get_state().inventory.count(item_id)
		_add_offer(GameData.get_item(item_id).display_name, tr("%d im Lager, %d im Rucksack") % [int(_store().get(item_id, 0)), carried],
			"Einlagern", carried > 0, Client.home.bind("deposit", plot, item_id))


func _add_offer(title: String, text: String, action: String, enabled: bool, on_pressed: Callable, parent: Control = null) -> void:
	var row := HBoxContainer.new()
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(make_label(title, 18))
	texts.add_child(make_label(text, 14))
	row.add_child(texts)
	var button := Button.new()
	button.text = action
	button.disabled = not enabled
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(on_pressed)
	row.add_child(button)
	if parent != null:
		parent.add_child(row)
	else:
		add_content(row)
