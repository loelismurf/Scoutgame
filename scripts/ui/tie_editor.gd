# Krawatteneditor der Abteilung: Aufteilung, Farben, Streifen, Symbol und frei gemalte Felder, dazu Vorlagen als Anfang.
#
# Bearbeitet das Dictionary «ties» direkt: {members: Muster für alle, leaders: Muster der Leitenden ({} = dasselbe)}. Mehr als
# diese zwei Muster hat keine Abteilung. Gespeichert wird im Abteilungsfenster (GuildPanel), geprüft auf dem Server
# (Department.checked_ties). Vorlagen: data/guilds/tie_templates.json. Muster und Zeichnen: scripts/guilds/tie_pattern.gd.
class_name TieEditor
extends VBoxContainer

## «Zurück» gedrückt.
signal closed

const FIGURE: PackedScene = preload("res://scenes/player/player_visual.tscn")
const FIGURE_SIZE := Vector2i(170, 250)
## So schnell dreht sich die Figur, damit man Knoten und Rücken sieht (Bogenmass pro Sekunde).
const TURN_SPEED: float = 0.7
const COLOR_SIZE := Vector2(40, 30)
const TEMPLATE_WIDTH: float = 92.0
const NEW_STRIPE: Dictionary = {"color": "ffffff", "width": 2}

var _ties: Dictionary
var _edits_leaders: bool = false
var _canvas: TieCanvas
var _figure: PlayerVisual
var _brush: Color = Color("f2c21a")
var _is_erasing: bool = false
var _is_mirrored: bool = true
var _group: String = ""


func _init(ties: Dictionary) -> void:
	_ties = ties
	add_theme_constant_override("separation", 10)


func _ready() -> void:
	_group = GameData.tie_templates[0]["group"]
	_rebuild()


func _process(delta: float) -> void:
	if _figure != null:
		_figure.rotation.y += delta * TURN_SPEED


## Das Muster, das gerade bearbeitet wird.
func get_pattern() -> Dictionary:
	return _ties["leaders"] if _edits_leaders else _ties["members"]


## Eigenes Muster für Leitende ein- oder ausschalten. Neu beginnt es als Kopie des Musters für alle.
func set_own_for_leaders(is_on: bool) -> void:
	_ties["leaders"] = (_ties["members"] as Dictionary).duplicate(true) if is_on else {}
	_edits_leaders = is_on
	_rebuild()


## Übernimmt eine Vorlage. Danach lässt sich alles daran ändern.
func use_template(template: Dictionary) -> void:
	_ties["leaders" if _edits_leaders else "members"] = TiePattern.checked(template)
	_rebuild()


func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	add_child(_make_head())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	add_child(columns)
	var left := VBoxContainer.new()
	columns.add_child(left)
	_canvas = TieCanvas.new(get_pattern())
	_canvas.brush = _brush
	_canvas.is_erasing = _is_erasing
	_canvas.is_mirrored = _is_mirrored
	_canvas.painted.connect(_show_on_figure)
	left.add_child(_canvas)
	left.add_child(_make_brushes())
	left.add_child(_make_figure())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)
	_add_shape_choice(right)
	_add_stripes(right)
	_add_templates(right)
	_show_on_figure()


func _make_head() -> Control:
	var row := HBoxContainer.new()
	var back := Button.new()
	back.name = "BackButton"
	back.text = "Zurück"
	back.pressed.connect(closed.emit)
	row.add_child(back)
	var has_two: bool = not (_ties["leaders"] as Dictionary).is_empty()
	var own := CheckBox.new()
	own.name = "OwnForLeaders"
	own.text = "Leitende tragen ein eigenes Muster"
	own.button_pressed = has_two
	own.toggled.connect(set_own_for_leaders)
	row.add_child(own)
	if has_two:
		for entry: Array in [["Für alle", false], ["Für Leitende", true]]:
			var tab := Button.new()
			tab.text = entry[0]
			tab.toggle_mode = true
			tab.button_pressed = entry[1] == _edits_leaders
			tab.pressed.connect(func() -> void:
				_edits_leaders = entry[1]
				_rebuild())
			row.add_child(tab)
	return row


# --- Malen ------------------------------------------------------------------------------------

func _make_brushes() -> Control:
	var row := HBoxContainer.new()
	row.add_child(_short_label("Pinsel:"))
	row.add_child(_color_button(_brush, func(color: Color) -> void:
		_brush = color
		_canvas.brush = color))
	for entry: Array in [[tr("Radieren"), _is_erasing, func(is_on: bool) -> void:
			_is_erasing = is_on
			_canvas.is_erasing = is_on], [tr("Gespiegelt"), _is_mirrored, func(is_on: bool) -> void:
			_is_mirrored = is_on
			_canvas.is_mirrored = is_on]]:
		var box := CheckBox.new()
		box.text = entry[0]
		box.button_pressed = entry[1]
		box.toggled.connect(entry[2])
		row.add_child(box)
	var clear := Button.new()
	clear.text = "Gemaltes löschen"
	clear.pressed.connect(func() -> void:
		(get_pattern()["cells"] as Dictionary).clear()
		_on_changed())
	row.add_child(clear)
	return row


# Kleine Figur, die das Muster trägt.
func _make_figure() -> Control:
	var row := HBoxContainer.new()
	var container := SubViewportContainer.new()
	container.custom_minimum_size = FIGURE_SIZE
	row.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = FIGURE_SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(viewport)
	LookPanel.add_light(viewport)
	var angle: float = _figure.rotation.y if is_instance_valid(_figure) else LookPanel.START_TURN
	_figure = FIGURE.instantiate() as PlayerVisual
	var look: CharacterLook = ClientProfile.get_look()
	look.wear(&"hals", GameData.default_look.garments[&"hals"])
	look.wear(&"ruecken", "")
	_figure.look = look
	_figure.rotation.y = angle
	viewport.add_child(_figure)
	var camera := Camera3D.new()
	camera.fov = 24.0
	camera.position = Vector3(0, 1.30, 1.95)
	viewport.add_child(camera)
	var hint: Label = _short_label(tr("Male mit dem Finger auf das Tuch. «Radieren» löscht Felder wieder. Die lange Kante liegt um den Hals, die Spitze auf dem Rücken.") if InputMode.is_touch \
		else tr("Male mit der linken Maustaste auf das Tuch, mit der rechten löschst du ein Feld. Die lange Kante liegt um den Hals, die Spitze auf dem Rücken."))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hint)
	return row


func _show_on_figure() -> void:
	_figure.tie_pattern = get_pattern().duplicate(true)


func _on_changed() -> void:
	_canvas.queue_redraw()
	_show_on_figure()


# --- Aufteilung, Streifen, Symbol -------------------------------------------------------------

func _add_shape_choice(parent: VBoxContainer) -> void:
	var pattern: Dictionary = get_pattern()
	var grid := GridContainer.new()
	grid.columns = 4
	parent.add_child(grid)
	grid.add_child(_options("Layout", TiePattern.LAYOUTS, "layout"))
	for slot: int in 2:
		var button: ColorPickerButton = _color_button(Color(pattern["colors"][slot]), func(color: Color) -> void:
			pattern["colors"][slot] = color.to_html(false)
			_on_changed())
		button.disabled = slot == 1 and pattern["layout"] == 0
		grid.add_child(button)
	grid.add_child(Control.new())
	grid.add_child(_options("Symbol", TiePattern.SYMBOLS, "symbol"))
	var symbol_color: ColorPickerButton = _color_button(Color(pattern["symbol_color"]), func(color: Color) -> void:
		pattern["symbol_color"] = color.to_html(false)
		_on_changed())
	symbol_color.disabled = pattern["symbol"] == 0
	grid.add_child(symbol_color)


func _options(node_name: String, names: Array[String], key: String) -> OptionButton:
	var options := OptionButton.new()
	options.name = node_name
	options.custom_minimum_size.x = 170
	for option: String in names:
		options.add_item(option)
	options.select(get_pattern()[key])
	options.item_selected.connect(func(index: int) -> void:
		get_pattern()[key] = index
		_rebuild())
	return options


func _add_stripes(parent: VBoxContainer) -> void:
	var stripes: Array = get_pattern()["stripes"]
	parent.add_child(_short_label("Streifen, von der Kante nach innen:"))
	for index: int in stripes.size():
		var stripe: Dictionary = stripes[index]
		var row := HBoxContainer.new()
		row.add_child(_color_button(Color(stripe["color"]), func(color: Color) -> void:
			stripe["color"] = color.to_html(false)
			_on_changed()))
		var width := HSlider.new()
		width.min_value = 1
		width.max_value = TiePattern.MAX_STRIPE_WIDTH
		width.value = stripe["width"]
		width.custom_minimum_size.x = 130
		width.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		width.tooltip_text = "Breite"
		width.value_changed.connect(func(value: float) -> void:
			stripe["width"] = int(value)
			_on_changed())
		row.add_child(width)
		var remove := Button.new()
		remove.text = "Entfernen"
		remove.pressed.connect(func() -> void:
			stripes.remove_at(index)
			_rebuild())
		row.add_child(remove)
		parent.add_child(row)
	if stripes.size() < TiePattern.MAX_STRIPES:
		var add := Button.new()
		add.name = "AddStripe"
		add.text = "Streifen dazu"
		add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add.pressed.connect(func() -> void:
			stripes.append(NEW_STRIPE.duplicate())
			_rebuild())
		parent.add_child(add)


# --- Vorlagen ---------------------------------------------------------------------------------

func _add_templates(parent: VBoxContainer) -> void:
	var groups: Array[String] = []
	for template: Dictionary in GameData.tie_templates:
		if not template["group"] in groups:
			groups.append(template["group"])
	var row := HBoxContainer.new()
	row.add_child(_short_label("Vorlagen:"))
	for group: String in groups:
		var tab := Button.new()
		tab.text = group
		tab.toggle_mode = true
		tab.button_pressed = group == _group
		tab.pressed.connect(func() -> void:
			_group = group
			_rebuild())
		row.add_child(tab)
	parent.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 190)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(flow)
	for template: Dictionary in GameData.tie_templates:
		if template["group"] != _group:
			continue
		var button := Button.new()
		button.custom_minimum_size = Vector2(TEMPLATE_WIDTH + 12, TEMPLATE_WIDTH * 0.5 + 12)
		button.theme_type_variation = &"PictureButton"
		button.tooltip_text = template["name"]
		var view := TieView.new(TiePattern.checked(template), TEMPLATE_WIDTH)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.position = Vector2(6, 6)
		button.add_child(view)
		button.pressed.connect(use_template.bind(template))
		flow.add_child(button)


# --- Hilfen -----------------------------------------------------------------------------------

func _short_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	return label


func _color_button(color: Color, choose: Callable) -> ColorPickerButton:
	var button := ColorPickerButton.new()
	button.color = color
	button.edit_alpha = false
	button.custom_minimum_size = COLOR_SIZE
	button.tooltip_text = "Farbe wählen"
	button.color_changed.connect(choose)
	return button
