# Fenster «Aussehen»: Statur, Gesicht, Haare und Kleider wählen, links dreht sich die Figur als Vorschau.
#
# Erreichbar vom Startmenü und vom Pausenmenü. Jede Wahl wirkt sofort auf die Vorschau. Beim Schliessen wird
# sie im Profil dieses Rechners gespeichert (ClientProfile), und die eigene Figur und die Mitspieler erfahren es
# (Events.look_changed). Auswahl: data/looks/options.tres und data/looks/garments/.
class_name LookPanel
extends MenuPanel

const FIGURE: PackedScene = preload("res://scenes/player/player_visual.tscn")
const PREVIEW_SIZE := Vector2i(250, 470)
const PICTURE_SIZE: float = 78.0
const SWATCH_SIZE := Vector2(46, 46)
## Drehung der Vorschau pro Bildpunkt Mausweg und pro Klick auf einen Pfeil.
const TURN_PER_PIXEL: float = 0.012
const TURN_PER_CLICK: float = PI / 4.0
## Kleider, die man noch nicht hat, sind blass.
const LOCKED_TINT: Color = Color(1, 1, 1, 0.38)
const START_TURN: float = PI - 0.35

var _look: CharacterLook
var _figure: PlayerVisual
var _wardrobe: Wardrobe
var _choices: VBoxContainer
var _is_changed: bool = false


func _ready() -> void:
	panel_width = 820.0
	super()
	set_title("Aussehen")
	visibility_changed.connect(_on_visibility_changed)


func refresh() -> void:
	clear_content()
	_wardrobe = _find_wardrobe()
	_look = _wardrobe.fit(ClientProfile.get_look())
	_is_changed = false
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	add_content(columns)
	columns.add_child(_make_preview())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	columns.add_child(right)
	var tabs := HFlowContainer.new()
	right.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_choices = VBoxContainer.new()
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices.add_theme_constant_override("separation", 10)
	scroll.add_child(_choices)
	_add_tabs(tabs)


## Das Aussehen, das gerade gezeigt wird (für Tests).
func get_look() -> CharacterLook:
	return _look


# --------------------------------------------------------------------------------------------
# Auswahl
# --------------------------------------------------------------------------------------------

func _add_tabs(tabs: HFlowContainer) -> void:
	var group := ButtonGroup.new()
	var options: LookOptions = GameData.look_options
	_add_tab(tabs, group, tr("Körper"), _show_body)
	_add_tab(tabs, group, tr("Gesicht"), _show_faces)
	_add_tab(tabs, group, tr("Haare"), _show_hair)
	for index: int in options.slots.size():
		_add_tab(tabs, group, options.slot_names[index], _show_garments.bind(options.slots[index]))
	(tabs.get_child(0) as Button).button_pressed = true


func _add_tab(tabs: HFlowContainer, group: ButtonGroup, text: String, show_page: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.toggled.connect(func(is_on: bool) -> void:
		if is_on:
			_clear_choices()
			show_page.call())
	tabs.add_child(button)


func _clear_choices() -> void:
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()


func _show_body() -> void:
	var options: LookOptions = GameData.look_options
	var shapes: HFlowContainer = _add_group("Statur")
	var group := ButtonGroup.new()
	for index: int in options.body_names.size():
		var button := Button.new()
		button.text = options.body_names[index]
		_add_choice(shapes, group, button, index == _look.body, func() -> void: _look.body = index)
	_add_swatches("Hautton", options.skin_colors, _look.skin, func(index: int) -> void: _look.skin = index)


func _show_faces() -> void:
	var options: LookOptions = GameData.look_options
	var faces: HFlowContainer = _add_group("Gesicht")
	var group := ButtonGroup.new()
	for index: int in options.face_icons.size():
		var button: Button = _make_picture(options.face_icons[index], tr("Gesicht %d") % (index + 1))
		_add_choice(faces, group, button, index == _look.face, func() -> void: _look.face = index)
	_choices.add_child(make_label("Hautton und Haare wählst du bei «Körper» und «Haare».", 15))


func _show_hair() -> void:
	var options: LookOptions = GameData.look_options
	_add_swatches("Haarfarbe", options.hair_colors, _look.hair_color, func(index: int) -> void: _look.hair_color = index)
	var styles: HFlowContainer = _add_group("Frisur")
	var group := ButtonGroup.new()
	for index: int in options.hair_ids.size():
		var hair_id: String = options.hair_ids[index]
		var button: Button = _make_picture(options.hair_icons[index], options.hair_names[index])
		_add_choice(styles, group, button, hair_id == _look.hair, func() -> void: _look.hair = hair_id)


func _show_garments(slot: StringName) -> void:
	var options: LookOptions = GameData.look_options
	var garments: HFlowContainer = _add_group(options.slot_names[options.slots.find(slot)])
	var group := ButtonGroup.new()
	var worn: String = _look.garments.get(slot, "")
	if not slot in options.required_slots:
		var nothing := Button.new()
		nothing.text = "Nichts"
		nothing.custom_minimum_size = Vector2(PICTURE_SIZE, PICTURE_SIZE)
		_add_choice(garments, group, nothing, worn.is_empty(), _look.wear.bind(slot, ""))
	var has_locked: bool = false
	for garment: GarmentData in GameData.get_garments_for(slot):
		var button: Button = _make_picture(garment.icon, garment.display_name)
		_add_choice(garments, group, button, worn == garment.id, _look.wear.bind(slot, garment.id))
		if not _wardrobe.has(garment.id):
			has_locked = true
			button.disabled = true
			button.modulate = LOCKED_TINT
			button.tooltip_text = "%s\n%s" % [tr(garment.display_name), _how_to_get(garment)]
	if has_locked:
		_choices.add_child(make_label("Blasse Stücke hast du noch nicht. Fahr darüber, um zu sehen, woher du sie bekommst.", 15))


# Im Spiel gilt der Kleiderschrank vom Server. Im Startmenü zeigt das Profil, was zuletzt darin war.
func _find_wardrobe() -> Wardrobe:
	if is_inside_tree() and get_tree().get_first_node_in_group(Player.LOCAL_GROUP) != null and Client.get_state() != null:
		return Client.get_state().wardrobe
	var known := Wardrobe.new()
	known.load_from_dict({"owned": ClientProfile.get_known_garments()})
	return known


func _how_to_get(garment: GarmentData) -> String:
	if not garment.unlock_hint.is_empty():
		return tr(garment.unlock_hint)
	var shops: PackedStringArray = []
	for shop: ShopData in GameData.get_all_shops():
		if garment in shop.garments_for_sale:
			shops.append(tr(shop.display_name))
	return tr("%d Batzen – %s") % [garment.price, ", ".join(shops)]


func _add_group(title: String) -> HFlowContainer:
	_choices.add_child(make_label(title))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_choices.add_child(flow)
	return flow


func _add_swatches(title: String, colors: Array[Color], chosen: int, choose: Callable) -> void:
	var flow: HFlowContainer = _add_group(title)
	var group := ButtonGroup.new()
	for index: int in colors.size():
		var button := Button.new()
		button.theme_type_variation = &"PictureButton"
		button.custom_minimum_size = SWATCH_SIZE
		var field := ColorRect.new()
		field.color = colors[index]
		field.mouse_filter = Control.MOUSE_FILTER_IGNORE
		field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		button.add_child(field)
		button.tooltip_text = "%s %d" % [tr(title), index + 1]
		_add_choice(flow, group, button, index == chosen, choose.bind(index))


func _make_picture(texture: Texture2D, text: String) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"PictureButton"
	button.icon = texture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(PICTURE_SIZE, PICTURE_SIZE)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.tooltip_text = text
	return button


func _add_choice(parent: Control, group: ButtonGroup, button: Button, is_chosen: bool, choose: Callable) -> void:
	button.toggle_mode = true
	button.button_group = group
	button.set_pressed_no_signal(is_chosen)
	button.pressed.connect(func() -> void:
		choose.call()
		_is_changed = true
		_figure.look = _look)
	parent.add_child(button)


# --------------------------------------------------------------------------------------------
# Vorschau
# --------------------------------------------------------------------------------------------

func _make_preview() -> Control:
	var box := VBoxContainer.new()
	var container := SubViewportContainer.new()
	container.custom_minimum_size = PREVIEW_SIZE
	container.gui_input.connect(_on_preview_input)
	box.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = PREVIEW_SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(viewport)
	_add_light(viewport)
	_figure = FIGURE.instantiate() as PlayerVisual
	_figure.look = _look
	_figure.rotation.y = START_TURN
	viewport.add_child(_figure)
	var camera := Camera3D.new()
	camera.fov = 24.0
	camera.position = Vector3(0, 0.92, 4.75)
	viewport.add_child(camera)

	var arrows := HBoxContainer.new()
	arrows.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(arrows)
	for turn: Array in [["◀", -TURN_PER_CLICK], ["▶", TURN_PER_CLICK]]:
		var button := Button.new()
		button.text = turn[0]
		button.tooltip_text = "Figur drehen"
		button.pressed.connect(func() -> void: _figure.rotation.y += turn[1])
		arrows.add_child(button)
	return box


func _add_light(viewport: SubViewport) -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	world.environment.ambient_light_energy = 0.75
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 28, 0)
	sun.light_energy = 1.1
	viewport.add_child(sun)


func _on_preview_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_figure.rotation.y += motion.relative.x * TURN_PER_PIXEL


# Beim Schliessen speichern und melden: So gehen nicht bei jedem Klick Nachrichten an die Mitspieler.
func _on_visibility_changed() -> void:
	if visible or not _is_changed:
		return
	_is_changed = false
	ClientProfile.set_look(_look)
	Events.look_changed.emit()
