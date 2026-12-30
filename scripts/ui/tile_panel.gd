# Grundform der Bau- und Herstellungsmenüs (Baumenü, Werkbank, Nähtisch, Feuerstelle, Backofen): alles als kleine Bilder.
# Mit der Maus darüber (oder mit den Pfeiltasten darauf) zeigt das Feld darunter, was es braucht. Für Touch hat jedes Bild
# ein kleines «i»: Antippen hält die Angaben fest. Ein Klick auf das Bild legt los, wenn alles da ist; sonst zeigt er, was fehlt.
#
# Mit Touch gibt es kein Darüberfahren: Dort wählt der erste Tipp aus, und ein Knopf im Feld («Herstellen», «Bauen») legt los.
#
# Eine Unterklasse ruft in refresh() add_tiles() auf und sagt mit den überschreibbaren Funktionen, was auf den Bildern ist,
# was im Feld steht und was ein Klick macht. Ein Eintrag ist eine Resource mit id und display_name (BuildingData, RecipeData).
class_name TilePanel
extends MenuPanel

const COLUMNS: int = 6
const TILE_SIZE := Vector2(98, 104)
const ICON_SIZE: float = 68.0
const INFO_BUTTON_SIZE: float = 30.0
const MATERIAL_ICON_SIZE: float = 30.0
const INFO_HEIGHT: float = 210.0
const LOCKED_TINT := Color(1, 1, 1, 0.62)
const MISSING_COLOR := Color(0.75, 0.15, 0.1)

# Feld unter den Bildern und was es gerade zeigt.
var _info: VBoxContainer
var _shown: Resource = null
# Mit «i» (oder Klick auf etwas, das noch nicht geht) festgehalten: bleibt stehen, wenn die Maus weggeht.
var _pinned: Resource = null
# Eintrag → Inhalt seiner Kachel (blass, solange etwas fehlt).
var _tiles: Dictionary[Resource, Control] = {}


func _ready() -> void:
	panel_width = COLUMNS * (TILE_SIZE.x + 8.0) + 24.0
	super()


## Geht es sofort, oder fehlt noch etwas? (überschreiben)
func can_start(_entry: Resource) -> bool:
	return true


# Bild auf der Kachel (überschreiben).
func _picture_of(_entry: Resource) -> Control:
	return Control.new()


# Name unter dem Bild, möglichst kurz (überschreiben, wenn display_name zu lang ist).
func _title_of(entry: Resource) -> String:
	return entry.get("display_name")


# Was im Feld unter den Bildern steht: Zeilen mit _info.add_child() anhängen (überschreiben).
func _fill_info(_entry: Resource) -> void:
	pass


# Der Klick auf ein Bild, bei dem nichts fehlt (überschreiben).
func _start(_entry: Resource) -> void:
	pass


# Mit Touch: was auf dem Knopf im Feld steht (überschreiben).
func _start_text() -> String:
	return "Los"


# So bedient man das Fenster. Steht im Feld, solange nichts gewählt ist (überschreiben).
func _hint() -> String:
	return ""


## Bilder und Feld in den Inhalt einfügen. Aufrufen, nachdem clear_content() das Fenster geleert hat.
func add_tiles(entries: Array) -> void:
	_shown = null
	_pinned = null
	_tiles.clear()
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_content(grid)
	for entry: Resource in entries:
		grid.add_child(_make_tile(entry))
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, INFO_HEIGHT)
	add_content(frame)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 5)
	frame.add_child(_info)
	show_info(null)


## Material oder Können hat sich geändert: Bilder und Feld nachführen. Auswahl und Rollstand bleiben.
func update_tiles() -> void:
	for entry: Resource in _tiles:
		_tiles[entry].modulate = Color.WHITE if can_start(entry) else LOCKED_TINT
	show_info(_shown)


## Zeigt im Feld unter den Bildern, was das braucht (null = Hinweis zur Bedienung).
func show_info(entry: Resource) -> void:
	_shown = entry
	for child: Node in _info.get_children():
		_info.remove_child(child)
		child.queue_free()
	if entry == null:
		_info.add_child(make_label(_hint(), 15))
	else:
		_fill_info(entry)
		if InputMode.is_touch and can_start(entry):
			_add_start_button(entry)


## Hält die Angaben fest, bis etwas anderes gezeigt wird («i» auf dem Bild).
func pin_info(entry: Resource) -> void:
	_pinned = entry
	show_info(entry)


# Gleich unter dem Namen, damit er ohne Rollen zu sehen ist.
func _add_start_button(entry: Resource) -> void:
	var button := Button.new()
	button.name = "StartButton"
	button.text = _start_text()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.custom_minimum_size.x = InputMode.TOUCH_CONFIG.menu_entry_size.x
	button.pressed.connect(_start.bind(entry), CONNECT_DEFERRED)  # danach baut sich das Feld neu auf und der Knopf ist weg
	_info.add_child(button)
	_info.move_child(button, mini(1, _info.get_child_count() - 1))


## Der Eintrag, dessen Angaben gerade zu sehen sind (null = keiner).
func shown_entry() -> Resource:
	return _shown


func _make_tile(entry: Resource) -> Control:
	var tile := Button.new()
	tile.name = entry.get("id")
	tile.theme_type_variation = &"PictureButton"
	tile.custom_minimum_size = TILE_SIZE
	tile.pressed.connect(_choose.bind(entry))
	tile.mouse_entered.connect(_hover.bind(entry))
	tile.focus_entered.connect(show_info.bind(entry))
	tile.mouse_exited.connect(func() -> void: _hover(_pinned))

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.modulate = Color.WHITE if can_start(entry) else LOCKED_TINT
	_tiles[entry] = column
	var picture: Control = _picture_of(entry)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)
	var label: Label = make_label(_title_of(entry), 13)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
	info_button.pressed.connect(pin_info.bind(entry))
	info_button.mouse_entered.connect(_hover.bind(entry))
	info_button.visible = not InputMode.is_touch  # dort zeigt schon der erste Tipp aufs Bild alles
	tile.add_child(info_button)
	return tile


# Nur für die Maus. Ein Finger «fährt» beim Antippen auch über die Bilder und würde den Knopf im Feld unter sich austauschen.
func _hover(entry: Resource) -> void:
	if not InputMode.is_touch:
		show_info(entry)


# Geht es noch nicht, zeigt der Klick, was fehlt. Mit Touch wählt er immer zuerst nur aus.
func _choose(entry: Resource) -> void:
	if can_start(entry) and not InputMode.is_touch:
		_start(entry)
		return
	pin_info(entry)
	if InputMode.is_touch:
		await get_tree().process_frame  # erst dann hat das Feld seine Grösse
		if is_visible_in_tree():
			_frame_scroll.ensure_control_visible(_info.get_parent() as Control)


# --------------------------------------------------------------------------------------------
# Bausteine für das Feld
# --------------------------------------------------------------------------------------------

func _add_missing(text: String) -> void:
	var label: Label = make_label(text, 14)
	label.add_theme_color_override("font_color", MISSING_COLOR)
	_info.add_child(label)


# «Braucht Kochen Stufe 2 (du: 1)», rot, solange es nicht reicht. Ohne verlangtes Können keine Zeile.
func _add_skill(skill_id: String, level: int) -> void:
	if skill_id.is_empty():
		return
	var progression: Progression = Client.get_state().progression
	var text: String = tr("Braucht %s (du: %d)") % [GameData.skill_text(skill_id, level), progression.skill_level(skill_id)]
	if progression.has_skill(skill_id, level):
		_info.add_child(make_label(text, 14))
	else:
		_add_missing(text)


## Bild, Name und «hast/braucht» nebeneinander. needed und owned: Gegenstand-Id → Menge. Fehlendes ist rot, ausser
## marks_missing ist aus (Baustellen: dort bringt man es später).
static func make_materials(needed: Dictionary, owned: Dictionary, marks_missing: bool = true) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 18)
	for item_id: String in needed:
		var item: ItemData = GameData.get_item(item_id)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 16)
		label.text = "%s %d/%d" % [TranslationServer.translate(item.display_name), owned.get(item_id, 0), needed[item_id]]
		if marks_missing and int(owned.get(item_id, 0)) < int(needed[item_id]):
			label.add_theme_color_override("font_color", MISSING_COLOR)
		var part: HBoxContainer = ItemIcon.with_label(item, MATERIAL_ICON_SIZE, label)
		part.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_child(part)
	return row


## Gegenstand-Id → Menge, wie es make_materials braucht.
static func amounts_by_id(amounts: Array[ItemAmount]) -> Dictionary:
	var result: Dictionary = {}
	for entry: ItemAmount in amounts:
		result[entry.item.id] = int(result.get(entry.item.id, 0)) + entry.amount
	return result


func _round_box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = Color(0.95, 0.9, 0.78)
	box.set_border_width_all(2)
	box.set_corner_radius_all(roundi(INFO_BUTTON_SIZE / 2.0))
	return box
