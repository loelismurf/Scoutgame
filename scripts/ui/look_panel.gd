# Fenster «Aussehen»: Statur, Gesicht, Haare, Uniform und Kleider wählen, links dreht sich die Figur als Vorschau.
#
# Erreichbar vom Pausenmenü und im Startmenü vom Profil eines Servers. Jede Wahl wirkt sofort auf die Vorschau. Beim Schliessen
# gilt sie: im Spiel für die eigene Figur (Client.choose_look), im Startmenü meldet sie das Signal look_chosen.
# Die Vorschau lässt sich drehen (ziehen) und zoomen (Mausrad oder zwei Finger).
# Auswahl: data/looks/options.tres, data/looks/uniforms/ und data/looks/garments/. Beim ersten Mal führt CharacterCreator (character_creator.gd) mit denselben Seiten Schritt für Schritt durch die Wahl.
class_name LookPanel
extends MenuPanel

## Das Fenster wurde geschlossen, und die Figur sieht anders aus als vorher.
signal look_chosen(look: CharacterLook)

const FIGURE: PackedScene = preload("res://scenes/player/player_visual.tscn")
const PICTURE_SIZE: float = 78.0
const SWATCH_SIZE := Vector2(46, 46)
## Drehung der Vorschau pro Bildpunkt Mausweg und pro Klick auf einen Pfeil.
const TURN_PER_PIXEL: float = 0.012
const TURN_PER_CLICK: float = PI / 4.0
## Kleider, die man noch nicht hat, sind blass.
const LOCKED_TINT: Color = Color(1, 1, 1, 0.38)
const START_TURN: float = PI - 0.35
## Kamera der Vorschau je Ausschnitt: Höhe und Abstand in Metern.
const VIEW_BODY := Vector2(0.92, 4.75)
const VIEW_CHEST := Vector2(1.24, 2.5)
const VIEW_HIPS := Vector2(0.92, 2.3)
const VIEW_HEAD := Vector2(1.51, 1.35)
const VIEW_SECONDS: float = 0.35
const CAMERA_FOV: float = 24.0
## Zoom: nächster und weitester Abstand der Kamera in Metern, und wie viel ein Schritt am Mausrad ausmacht.
const ZOOM_NEAR: float = 0.6
const ZOOM_FAR: float = 5.2
const ZOOM_STEP: float = 1.15
## In diesem Bereich (Höhe in Metern) bleibt das Bild, damit man die Figur nicht verliert.
const VIEW_RANGE := Vector2(-0.12, 1.96)
## Ausschnitt je Platz, sonst die ganze Figur.
const SLOT_VIEWS: Dictionary[StringName, Vector2] = {&"kopf": VIEW_HEAD, &"augen": VIEW_HEAD, &"hals": VIEW_CHEST, &"guertel": VIEW_HIPS}
const UNIFORM_SIZE := Vector2(205, 66)

## Auch Kleider zeigen, die man noch nicht hat (blass, mit Hinweis, woher man sie bekommt).
var shows_locked: bool = true
## Grösse der Vorschau.
var preview_size := Vector2i(250, 470)

## Die Krawatte lässt sich hier nicht ausziehen.
var always_wears_tie: bool = false
## Im Startmenü: der Stand der Person, deren Figur man gestaltet (Aussehen, Stufe, Kleider). null = der eigene im laufenden Spiel.
var person: PlayerState = null

var _look: CharacterLook
var _figure: PlayerVisual
var _choices: VBoxContainer
var _is_changed: bool = false
var _camera: Camera3D
var _camera_tween: Tween = null
var _fingers: Dictionary[int, Vector2] = {}


func _ready() -> void:
	panel_width = 820.0
	super()
	set_title("Aussehen")
	visibility_changed.connect(_on_visibility_changed)


func refresh() -> void:
	clear_content()
	_look = _find_look()
	_is_changed = false
	_fingers.clear()
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	add_content(columns)
	columns.add_child(_make_preview())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	columns.add_child(right)
	_build_side(right)


## Das Aussehen, das gerade gezeigt wird (für Tests).
func get_look() -> CharacterLook:
	return _look


# --------------------------------------------------------------------------------------------
# Auswahl
# --------------------------------------------------------------------------------------------

# Rechte Seite: oben die Reiter, darunter die Auswahl. CharacterCreator zeigt hier stattdessen Schritte.
func _build_side(right: VBoxContainer) -> void:
	var tabs := HFlowContainer.new()
	right.add_child(tabs)
	_add_choice_area(right)
	_add_tabs(tabs)


func _add_choice_area(right: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_choices = VBoxContainer.new()
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices.add_theme_constant_override("separation", 10)
	scroll.add_child(_choices)


func _add_tabs(tabs: HFlowContainer) -> void:
	var group := ButtonGroup.new()
	var options: LookOptions = GameData.look_options
	_add_tab(tabs, group, tr("Körper"), _show_body)
	_add_tab(tabs, group, tr("Gesicht"), _show_faces)
	_add_tab(tabs, group, tr("Haare"), _show_hair)
	_add_tab(tabs, group, tr("Uniform"), _show_uniforms)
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
	_focus(VIEW_BODY)
	var options: LookOptions = GameData.look_options
	var genders: HFlowContainer = _add_group("Geschlecht")
	var gender_group := ButtonGroup.new()
	for index: int in options.gender_names.size():
		var button := Button.new()
		button.text = options.gender_names[index]
		_add_choice(genders, gender_group, button, index == _look.gender, func() -> void: _look.gender = index)
	_choices.add_child(make_label("In der Wolfstufe sehen alle gleich aus. Ab der Pfadistufe wächst deine Figur ein wenig mit." if _growth() == 0.0 \
		else "Das ändert den Körperbau ein wenig.", 15))
	_choices.add_child(make_label("Kleider, Frisuren und Gesichter stehen allen offen.", 15))
	var shapes: HFlowContainer = _add_group("Statur")
	var group := ButtonGroup.new()
	for index: int in options.body_names.size():
		var button := Button.new()
		button.text = options.body_names[index]
		_add_choice(shapes, group, button, index == _look.body, func() -> void: _look.body = index)
	_add_swatches("Hautton", options.skin_colors, _look.skin, func(index: int) -> void: _look.skin = index)


func _show_faces() -> void:
	_focus(VIEW_HEAD)
	var options: LookOptions = GameData.look_options
	var faces: HFlowContainer = _add_group("Gesicht")
	var group := ButtonGroup.new()
	for index: int in options.face_icons.size():
		var button: Button = _make_picture(options.face_icons[index], tr("Gesicht %d") % (index + 1))
		_add_choice(faces, group, button, index == _look.face, func() -> void: _look.face = index)
	_add_swatches("Augenfarbe", options.eye_colors, _look.eyes, func(index: int) -> void: _look.eyes = index)
	_choices.add_child(make_label("Hautton und Haare wählst du bei «Körper» und «Haare».", 15))


func _show_hair() -> void:
	_focus(VIEW_HEAD)
	var options: LookOptions = GameData.look_options
	_add_swatches("Haarfarbe", options.hair_colors, _look.hair_color, func(index: int) -> void: _look.hair_color = index)
	var styles: HFlowContainer = _add_group("Frisur")
	var group := ButtonGroup.new()
	for index: int in options.hair_ids.size():
		var hair_id: String = options.hair_ids[index]
		var button: Button = _make_picture(options.hair_icons[index], options.hair_names[index])
		_add_choice(styles, group, button, hair_id == _look.hair, func() -> void: _look.hair = hair_id)


# Die Uniform gehört zur Stufe. Zu wählen gibt es nur etwas, wenn die Stufe mehrere hat (Pios).
func _show_uniforms() -> void:
	_focus(VIEW_CHEST)
	var own: Array[UniformData] = _person().own_uniforms()
	var uniforms: HFlowContainer = _add_group("Uniform deiner Stufe")
	var group := ButtonGroup.new()
	for uniform: UniformData in own:
		if own.size() == 1:
			var sign_box := PanelContainer.new()
			sign_box.name = "Uniform_" + uniform.id
			sign_box.custom_minimum_size = UNIFORM_SIZE
			sign_box.add_child(_make_uniform_sign(uniform))
			uniforms.add_child(sign_box)
			break
		var button := Button.new()
		button.name = "Uniform_" + uniform.id
		button.custom_minimum_size = UNIFORM_SIZE
		button.theme_type_variation = &"PictureButton"
		button.tooltip_text = uniform.description
		button.add_child(_make_uniform_sign(uniform))
		_add_choice(uniforms, group, button, uniform.id == _look.uniform, _choose_uniform.bind(uniform.id))
	_choices.add_child(make_label("Alle beginnen in der Wolfstufe. Steigst du in die nächste Stufe auf, trägst du von selbst ihre Uniform.", 15))
	_choices.add_child(make_label("Das Abzeichen am Ärmel kommt im Spiel von selbst dazu, sobald du alle Aufgaben einer Etappe erledigt hast.", 15))


# Wer gerade kein Pfadihemd trägt, bekommt eines, sonst sähe man die Wahl nicht.
func _choose_uniform(uniform_id: String) -> void:
	_look.uniform = uniform_id
	_look.step_badge = _person().get_step_badge(uniform_id)
	var worn: GarmentData = GameData.get_garment(_look.garments.get(&"oberteil", ""))
	if worn == null or not worn.is_uniform:
		_look.wear(&"oberteil", GameData.default_look.garments[&"oberteil"])


# Inhalt eines Knopfs: Name und die Farben des Hemds.
func _make_uniform_sign(uniform: UniformData) -> Control:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(make_label(uniform.display_name, 17))
	var colors := HBoxContainer.new()
	colors.add_theme_constant_override("separation", 0)
	colors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(colors)
	var shown: Array[Color] = [uniform.shirt_color, uniform.trim_color]
	if uniform.has_pattern:
		shown.append(uniform.pattern_color)
	for index: int in shown.size():
		var field := ColorRect.new()
		field.color = shown[index]
		field.custom_minimum_size = Vector2(70 if index == 0 else 30, 16)
		field.mouse_filter = Control.MOUSE_FILTER_IGNORE
		colors.add_child(field)
	return column


func _show_garments(slot: StringName) -> void:
	_focus(SLOT_VIEWS.get(slot, VIEW_BODY))
	if slot == &"hals":
		_add_tie_words()
	var options: LookOptions = GameData.look_options
	var garments: HFlowContainer = _add_group(options.slot_names[options.slots.find(slot)])
	var group := ButtonGroup.new()
	var worn: String = _look.garments.get(slot, "")
	var uniform: UniformData = GameData.get_uniform(_look.uniform)
	var dyes := VBoxContainer.new()  # Farben des gewählten Stücks, darunter
	if not slot in options.required_slots and not (always_wears_tie and slot == &"hals"):
		var nothing := Button.new()
		nothing.text = "Nichts"
		nothing.custom_minimum_size = Vector2(PICTURE_SIZE, PICTURE_SIZE)
		_add_choice(garments, group, nothing, worn.is_empty(), _wear.bind(slot, "", dyes))
	var has_locked: bool = false
	for garment: GarmentData in GameData.get_garments_for(slot):
		if not shows_locked and not _person().wardrobe.has(garment.id):
			continue
		var button: Button = _make_picture(uniform.icon_of(garment) if uniform != null else garment.icon, garment.display_name)
		_add_choice(garments, group, button, worn == garment.id, _wear.bind(slot, garment.id, dyes))
		if not _person().wardrobe.has(garment.id):
			has_locked = true
			button.disabled = true
			button.modulate = LOCKED_TINT
			button.tooltip_text = "%s\n%s" % [tr(garment.display_name), _how_to_get(garment)]
	_choices.add_child(dyes)
	_show_dyes(slot, dyes)
	if has_locked:
		_choices.add_child(make_label(tr("Blasse Stücke hast du noch nicht. Tippe darauf, um zu sehen, woher du sie bekommst.") if InputMode.is_touch \
			else tr("Blasse Stücke hast du noch nicht. Fahr darüber, um zu sehen, woher du sie bekommst."), 15))


func _wear(slot: StringName, garment_id: String, dyes: VBoxContainer) -> void:
	_look.wear(slot, garment_id)
	_show_dyes(slot, dyes)


# Farben für Hosen, Röcke und Brillengläser. Die Wahl bleibt, wenn man auf demselben Platz etwas anderes anzieht.
func _show_dyes(slot: StringName, dyes: VBoxContainer) -> void:
	for child: Node in dyes.get_children():
		dyes.remove_child(child)
		child.queue_free()
	var garment: GarmentData = GameData.get_garment(_look.garments.get(slot, ""))
	if garment == null:
		return
	if slot == PlayerVisual.BELT_SLOT and _look.hides_belt():
		dyes.add_child(make_label("Zu dem, was du gerade trägst, sieht man den Gürtel nicht. Er braucht eine Hose oder einen Rock mit Ösen, und nichts darf darüberfallen.", 15))
	var choose := func(index: int) -> void: _look.colors[slot] = index
	match garment.dye:
		"cloth": _add_swatches("Stofffarbe", GameData.look_options.cloth_colors, _look.colors.get(slot, 0), choose, dyes, "So wie genäht")
		"lens": _add_swatches("Glasfarbe", GameData.look_options.lens_colors, _look.colors.get(slot, 0), choose, dyes, "Passend zur Brille")


# «Team Foulard, Krawatte oder Schleifchen»: So heisst die Pfadikrawatte danach im ganzen Spiel (TieWords).
func _add_tie_words() -> void:
	var words: HFlowContainer = _add_group("Wie sagst du dazu?")
	var group := ButtonGroup.new()
	for word: String in TieWords.WORDS:
		var button := Button.new()
		button.name = "TieWord_" + word
		button.text = TieWords.team_name(word)
		_add_choice(words, group, button, word == TieWords.get_word(), TieWords.choose.bind(word))
	_choices.add_child(make_label("So heisst sie danach im ganzen Spiel. Du kannst das jederzeit ändern.", 15))


# Wessen Figur ist das? Kleiderschrank, Stufe und Abzeichen stehen im Stand dieser Person.
func _person() -> PlayerState:
	return person if person != null else Client.get_state()


func _find_look() -> CharacterLook:
	return person.worn_look() if person != null else Client.wearable_look()


func _growth() -> float:
	return GameData.look_options.stage_growth.get(_person().progression.stage, 0.0)


func _is_in_game() -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group(Player.LOCAL_GROUP) != null and Client.get_state() != null


func _how_to_get(garment: GarmentData) -> String:
	if not garment.unlock_hint.is_empty():
		return tr(garment.unlock_hint)
	var shops: PackedStringArray = []
	for shop: ShopData in GameData.get_all_shops():
		if garment in shop.garments_for_sale:
			shops.append(tr(shop.display_name))
	return tr("%d Batzen – %s") % [garment.price, ", ".join(shops)]


func _add_group(title: String, parent: Control = _choices) -> HFlowContainer:
	parent.add_child(make_label(title))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(flow)
	return flow


func _add_swatches(title: String, colors: Array[Color], chosen: int, choose: Callable,
		parent: Control = _choices, auto_hint: String = "Passend zum Gesicht") -> void:
	var flow: HFlowContainer = _add_group(title, parent)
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
		if colors[index].a == 0.0:  # durchsichtig = keine eigene Farbe
			button.theme_type_variation = &""
			button.text = "Auto"
			button.tooltip_text = auto_hint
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
	container.name = "Preview"
	container.custom_minimum_size = preview_size
	container.tooltip_text = tr("Ziehen: drehen und verschieben · zwei Finger: zoomen") if InputMode.is_touch else tr("Ziehen: drehen und verschieben · Mausrad: zoomen")
	container.gui_input.connect(_on_preview_input)
	box.add_child(container)
	var viewport := SubViewport.new()
	viewport.size = preview_size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.mesh_lod_threshold = 0.0  # volles Modell, sonst schaut die Haut durch Haare und Kragen
	container.add_child(viewport)
	add_light(viewport)
	_figure = FIGURE.instantiate() as PlayerVisual
	_figure.look = _look
	if _is_in_game():
		_figure.tie_pattern = NeckerchiefPainter.own_pattern()
	_figure.rotation.y = START_TURN
	viewport.add_child(_figure)
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.position = Vector3(0, VIEW_BODY.x, VIEW_BODY.y)
	viewport.add_child(_camera)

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


# Bewegt die Kamera der Vorschau weich zu einem Ausschnitt (VIEW_…).
func _focus(view: Vector2) -> void:
	var target := Vector3(0, view.x, view.y)
	_stop_camera()
	if not _camera.is_inside_tree() or _camera.position.is_equal_approx(target):
		_camera.position = target
		return
	_camera_tween = _camera.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_camera_tween.tween_property(_camera, ^"position", target, VIEW_SECONDS)


func _stop_camera() -> void:
	if _camera_tween != null:
		_camera_tween.kill()
		_camera_tween = null


## Vergrössert die Figur (factor > 1) oder verkleinert sie. Die Stelle «at» der Vorschau (Bildpunkte) bleibt dabei am selben Ort.
func zoom_by(factor: float, at: Vector2) -> void:
	_stop_camera()
	var above: float = (0.5 - at.y / preview_size.y) * _visible_height()
	var before: float = _camera.position.z
	_camera.position.z = clampf(before / factor, ZOOM_NEAR, ZOOM_FAR)
	_move_camera(above * (1.0 - _camera.position.z / before))


# Verschiebt die Kamera nach oben oder unten, aber nie über die Figur hinaus.
func _move_camera(up: float) -> void:
	_stop_camera()
	var half: float = _visible_height() / 2.0
	var lowest: float = VIEW_RANGE.x + half
	var highest: float = VIEW_RANGE.y - half
	_camera.position.y = clampf(_camera.position.y + up, lowest, highest) if lowest < highest else (lowest + highest) / 2.0


# So viele Meter zeigt die Vorschau von oben bis unten.
func _visible_height() -> float:
	return 2.0 * _camera.position.z * tan(deg_to_rad(CAMERA_FOV) / 2.0)


## Licht für eine Vorschau (auch TieEditor).
static func add_light(viewport: SubViewport) -> void:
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
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if _pinch(event):
		pass  # aus dem Zoomen wird kein Drehen
	elif button != null and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_by(ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP, button.position)
	elif event is InputEventMagnifyGesture:  # Touchpad
		zoom_by((event as InputEventMagnifyGesture).factor, (event as InputEventMagnifyGesture).position)
	elif motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_figure.rotation.y += motion.relative.x * TURN_PER_PIXEL
		_move_camera(motion.relative.y / preview_size.y * _visible_height())
	else:
		return
	(_camera.get_viewport().get_parent() as Control).accept_event()  # sonst rollt mit dem Mausrad auch das Fenster


# Zwei Finger: Die Figur wird grösser oder kleiner und wandert mit ihnen mit. Meldet, ob gerade zwei Finger darauf sind.
func _pinch(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if touch != null and touch.pressed:
		_fingers[touch.index] = touch.position
	elif touch != null:
		_fingers.erase(touch.index)
	elif drag != null and _fingers.size() == 2 and _fingers.has(drag.index):
		var before: Array[Vector2] = _fingers.values()
		_fingers[drag.index] = drag.position
		var after: Array[Vector2] = _fingers.values()
		zoom_by(after[0].distance_to(after[1]) / maxf(before[0].distance_to(before[1]), 1.0), (before[0] + before[1]) / 2.0)
		_move_camera((after[0].y + after[1].y - before[0].y - before[1].y) / 2.0 / preview_size.y * _visible_height())
	return _fingers.size() > 1


# Erst beim Schliessen melden: So gehen nicht bei jedem Klick Nachrichten an die Mitspieler.
func _on_visibility_changed() -> void:
	if visible or not _is_changed:
		return
	_is_changed = false
	if person == null:
		Client.choose_look(_look)
	look_chosen.emit(_look)
