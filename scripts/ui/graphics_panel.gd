# Fenster «Grafik»: Profil (Sehr niedrig … Max), Render-Auflösung, Bildrate, V-Sync und darunter jede Einstellung einzeln.
# Die einzelnen Einstellungen kommen aus data/balancing/graphics_options.tres, nach Gruppen zum Aufklappen.
# Jede Änderung gilt sofort und wird gespeichert (Autoload Graphics, user://settings.cfg).
# Ein Profil mit anderem Renderer wirkt erst nach einem Neustart – das Fenster sagt das an.
class_name GraphicsPanel
extends MenuPanel

const RENDERER_NAMES: Dictionary[String, String] = {
	GraphicsProfile.FORWARD_PLUS: "Forward+ (volle Effekte)",
	GraphicsProfile.COMPATIBILITY: "Compatibility (für schwache PCs)",
}

const DRIVER_NAMES: Dictionary[String, String] = {
	Graphics.VULKAN: "Vulkan",
	Graphics.DIRECT3D_12: "Direct3D 12 (oft schneller)",
}

const CHANGED_COLOR: Color = Color(0.6, 0.25, 0.1)

var _open_groups: Dictionary[String, bool] = {}
var _reset_button: Button
var _option_box: VBoxContainer
var _profile_button: OptionButton
var _description: Label
var _restart_hint: Label
var _scale_slider: HSlider
var _scale_label: Label
var _fps_button: OptionButton
var _fps_hint: Label
var _vsync_box: CheckBox
var _show_fps_box: CheckBox
var _show_minimap_box: CheckBox
var _upscaling_box: CheckBox
var _fullscreen_box: CheckBox
var _driver_row: HBoxContainer
var _driver_button: OptionButton
var _driver_hint: Label


func _ready() -> void:
	super()
	set_title("Grafik")
	Graphics.fullscreen_toggled.connect(func() -> void:
		if visible:
			_fullscreen_box.set_pressed_no_signal(Graphics.fullscreen))


func refresh() -> void:
	clear_content()
	add_content(make_label("Grafikprofil", 18))
	_profile_button = OptionButton.new()
	for profile: GraphicsProfile in Graphics.profiles():
		_profile_button.add_item(profile.display_name)
		_profile_button.set_item_metadata(_profile_button.item_count - 1, profile.id)
	_profile_button.item_selected.connect(_on_profile_selected)
	add_content(_profile_button)
	_description = make_label("", 15)
	add_content(_description)
	if get_tree().get_first_node_in_group(GameWorld.GROUP) == null:  # neben der Welt würde der Test falsch messen
		var test_button := Button.new()
		test_button.name = "PerformanceTestButton"
		test_button.text = "Passendes Profil suchen (Leistungstest)"
		test_button.pressed.connect(_run_performance_test)
		add_content(test_button)
	_restart_hint = make_label("", 15)
	_restart_hint.add_theme_color_override("font_color", Color(0.6, 0.25, 0.1))
	add_content(_restart_hint)

	_driver_row = HBoxContainer.new()
	_driver_row.add_child(_make_fixed_label("Grafiktreiber"))
	_driver_button = OptionButton.new()
	for driver: String in Graphics.DRIVERS:
		_driver_button.add_item(DRIVER_NAMES[driver])
		_driver_button.set_item_metadata(_driver_button.item_count - 1, driver)
	_driver_button.item_selected.connect(func(index: int) -> void:
		Graphics.set_driver(String(_driver_button.get_item_metadata(index)))
		_show_driver())
	_driver_row.add_child(_driver_button)
	add_content(_driver_row)
	_driver_hint = make_label("", 15)
	_driver_hint.add_theme_color_override("font_color", CHANGED_COLOR)
	add_content(_driver_hint)

	add_content(HSeparator.new())
	_fullscreen_box = CheckBox.new()
	_fullscreen_box.text = tr("Vollbild") if InputMode.is_touch else tr("Vollbild (Taste %s)") % InputNames.first_key(&"toggle_fullscreen")
	_fullscreen_box.toggled.connect(Graphics.set_fullscreen)
	_fullscreen_box.visible = Graphics.can_choose_fullscreen()
	add_content(_fullscreen_box)
	var scale_row := HBoxContainer.new()
	scale_row.add_child(_make_fixed_label("Render-Auflösung"))
	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.5
	_scale_slider.max_value = 1.0
	_scale_slider.step = 0.05
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.drag_ended.connect(func(_changed: bool) -> void: Graphics.set_resolution_scale(_scale_slider.value))
	_scale_slider.value_changed.connect(func(value: float) -> void: _scale_label.text = tr("%d %%") % roundi(value * 100.0))
	scale_row.add_child(_scale_slider)
	_scale_label = _make_fixed_label("")
	scale_row.add_child(_scale_label)
	add_content(scale_row)

	_upscaling_box = CheckBox.new()
	_upscaling_box.text = "2K und 4K mit FSR auffüllen (viel schneller, fast gleich scharf)"
	_upscaling_box.toggled.connect(Graphics.set_use_upscaling)
	add_content(_upscaling_box)

	var fps_row := HBoxContainer.new()
	fps_row.add_child(_make_fixed_label("Bildrate höchstens"))
	_fps_button = OptionButton.new()
	for fps: int in Graphics.FPS_CHOICES:
		_fps_button.add_item("unbegrenzt" if fps == 0 else tr("%d Bilder/s") % fps)
		_fps_button.set_item_metadata(_fps_button.item_count - 1, fps)
	_fps_button.item_selected.connect(func(index: int) -> void:
		Graphics.set_max_fps(int(_fps_button.get_item_metadata(index)))
		_show_fps_hint())
	fps_row.add_child(_fps_button)
	add_content(fps_row)
	_fps_hint = make_label("", 15)
	add_content(_fps_hint)

	_vsync_box = CheckBox.new()
	_vsync_box.text = "V-Sync (kein Bildreissen, an den Bildschirm gekoppelt)"
	_vsync_box.toggled.connect(func(is_on: bool) -> void:
		Graphics.set_vsync(is_on)
		_show_fps_hint())
	add_content(_vsync_box)
	_show_fps_box = CheckBox.new()
	_show_fps_box.text = "Bildrate oben rechts anzeigen"
	_show_fps_box.toggled.connect(Graphics.set_show_fps)
	add_content(_show_fps_box)
	_show_minimap_box = CheckBox.new()
	_show_minimap_box.text = "Minikarte anzeigen"
	_show_minimap_box.toggled.connect(Graphics.set_show_minimap)
	add_content(_show_minimap_box)
	add_content(HSeparator.new())
	add_content(make_label("Einzelne Einstellungen", 18))
	add_content(make_label("Das Profil ist nur der Ausgangspunkt. Geändertes ist farbig.", 15))
	_reset_button = Button.new()
	_reset_button.text = "Auf Werte des Profils zurücksetzen"
	_reset_button.pressed.connect(func() -> void:
		Graphics.reset_values()
		_show_values())
	add_content(_reset_button)
	_option_box = VBoxContainer.new()
	add_content(_option_box)
	_show_values()


## Wählt ein Profil wie ein Klick in der Liste (auch für Tests).
func choose_profile(profile_id: String) -> void:
	Graphics.set_profile(profile_id)
	_show_values()


# Derselbe Test wie beim ersten Programmstart.
func _run_performance_test() -> void:
	var test := PerformanceTest.new()
	test.finished.connect(_show_values)
	get_tree().root.add_child(test)


func _on_profile_selected(index: int) -> void:
	choose_profile(String(_profile_button.get_item_metadata(index)))


func _show_values() -> void:
	var profile: GraphicsProfile = Graphics.current_profile()
	for index: int in _profile_button.item_count:
		if _profile_button.get_item_metadata(index) == profile.id:
			_profile_button.select(index)
	# Handys haben ihren eigenen Renderer, egal was im Profil steht.
	var renderer: String = tr("Mobile (für Handy und Tablet)") if OS.has_feature("mobile") else tr(RENDERER_NAMES[profile.renderer])
	_description.text = tr("%s\nRenderer: %s") % [tr(profile.description) + ("\n" + tr("Mit eigenen Änderungen.") if Graphics.is_customized() else ""), renderer]
	_restart_hint.text = ""
	if Graphics.needs_restart():
		_restart_hint.text = "Dieses Profil braucht einen anderen Renderer – er wird nach einem Neustart des Spiels aktiv."
	elif Graphics.textures_need_restart():
		_restart_hint.text = "Die neue Grösse der Bilder gilt nach einem Neustart des Spiels."
	_restart_hint.visible = not _restart_hint.text.is_empty()
	_show_driver()
	_scale_slider.set_value_no_signal(Graphics.resolution_scale)
	_scale_label.text = tr("%d %%") % roundi(Graphics.resolution_scale * 100.0)
	for index: int in _fps_button.item_count:
		if int(_fps_button.get_item_metadata(index)) == Graphics.max_fps:
			_fps_button.select(index)
	_vsync_box.set_pressed_no_signal(Graphics.vsync)
	_show_fps_hint()
	_fullscreen_box.set_pressed_no_signal(Graphics.fullscreen)
	_upscaling_box.set_pressed_no_signal(Graphics.use_upscaling)
	_upscaling_box.disabled = profile.sharp_lines <= 0
	_show_fps_box.set_pressed_no_signal(Graphics.show_fps)
	_show_minimap_box.set_pressed_no_signal(Graphics.show_minimap)
	_reset_button.disabled = not Graphics.is_customized()
	_show_options()


# Gewählter Grafiktreiber, und ob er schon läuft.
func _show_driver() -> void:
	_driver_row.visible = Graphics.can_choose_driver()
	_driver_button.select(Graphics.DRIVERS.find(Graphics.driver))
	_driver_hint.text = ""
	if Graphics.driver_was_refused():
		_driver_hint.text = "Dieser Grafiktreiber geht auf deinem Computer nicht. Das Spiel läuft mit dem anderen."
	elif Graphics.driver_needs_restart():
		_driver_hint.text = "Der Grafiktreiber gilt nach einem Neustart des Spiels. Der erste Start damit dauert einmal länger."
	_driver_hint.visible = not _driver_hint.text.is_empty()


# Mit V-Sync passt sich die Bildrate dem Bildschirm an; dann steht hier, was wirklich gilt.
func _show_fps_hint() -> void:
	var limit: int = Graphics.shown_limit()
	_fps_hint.visible = Graphics.max_fps > 0 and limit > 0 and limit != Graphics.max_fps
	_fps_hint.text = tr("Passend zu deinem Bildschirm sind es %d Bilder pro Sekunde, damit es gleichmässig läuft.") % limit


# Alle Einstellungen neu aufbauen: pro Gruppe ein Knopf zum Aufklappen, darunter ihre Zeilen.
func _show_options() -> void:
	for child: Node in _option_box.get_children():
		_option_box.remove_child(child)
		child.queue_free()
	var rows: Dictionary[String, VBoxContainer] = {}
	for option: GraphicsOption in GraphicsOptionList.main().options:
		if not rows.has(option.group):
			rows[option.group] = _add_group(option.group)
		rows[option.group].add_child(_make_option_row(option))


func _add_group(group: String) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.visible = _open_groups.get(group, false)
	var button := Button.new()
	button.toggle_mode = true
	button.button_pressed = rows.visible
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = group
	button.toggled.connect(func(is_open: bool) -> void:
		_open_groups[group] = is_open
		rows.visible = is_open)
	_option_box.add_child(button)
	_option_box.add_child(rows)
	return rows


func _make_option_row(option: GraphicsOption) -> Control:
	var value: Variant = Graphics.current_profile().get(option.property)
	var is_usable: bool = Graphics.can_change(option)
	var row := HBoxContainer.new()
	row.name = String(option.property)
	row.tooltip_text = "%s %s" % [tr(option.hint), _cost_text(option.cost)]
	row.modulate.a = 1.0 if is_usable else 0.5
	var label: Label = _make_fixed_label(option.label)
	label.custom_minimum_size.x = 260.0
	if Graphics.is_custom_value(option.property):
		label.add_theme_color_override("font_color", CHANGED_COLOR)
	row.add_child(label)
	if option.is_slider():
		_add_slider(row, option, value, is_usable)
	elif not option.choices.is_empty():
		_add_choice(row, option, value, is_usable)
	else:
		var box := CheckBox.new()
		box.button_pressed = value
		box.disabled = not is_usable
		box.toggled.connect(_set_option.bind(option.property))
		row.add_child(box)
	for child: Control in row.get_children():
		child.tooltip_text = row.tooltip_text
	return row


func _cost_text(cost: GraphicsOption.Cost) -> String:
	match cost:
		GraphicsOption.Cost.LITTLE:
			return tr("Kostet wenig Leistung.")
		GraphicsOption.Cost.SOME:
			return tr("Kostet Leistung.")
		GraphicsOption.Cost.MUCH:
			return tr("Kostet viel Leistung.")
	return ""


func _add_slider(row: HBoxContainer, option: GraphicsOption, value: float, is_usable: bool) -> void:
	var number: Label = _make_fixed_label("")
	number.custom_minimum_size.x = 72.0
	number.text = option.text_of(value)
	var slider := HSlider.new()
	slider.min_value = option.lowest
	slider.max_value = option.highest
	slider.step = option.step
	slider.value = value
	slider.editable = is_usable
	slider.scrollable = false  # sonst verstellt das Mausrad Werte beim Blättern
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(new_value: float) -> void: number.text = option.text_of(new_value))
	# Mit der Maus gilt der Wert beim Loslassen (manche Werte bauen die Landschaft neu), mit Tasten oder Gamepad beim Weitergehen.
	slider.drag_ended.connect(func(has_changed: bool) -> void:
		if has_changed:
			_set_option(slider.value, option.property))
	slider.focus_exited.connect(func() -> void:
		if is_inside_tree() and not is_equal_approx(slider.value, snappedf(value, option.step)):
			_set_option.call_deferred(slider.value, option.property))
	row.add_child(slider)
	row.add_child(number)


func _add_choice(row: HBoxContainer, option: GraphicsOption, value: Variant, is_usable: bool) -> void:
	var button := OptionButton.new()
	button.disabled = not is_usable
	for index: int in option.choices.size():
		button.add_item(option.choice_names[index])
		button.set_item_metadata(index, option.choices[index])
	var chosen: int = option.choices.find(value)
	if chosen < 0:  # Das Profil benutzt einen Wert zwischen den Angeboten.
		chosen = button.item_count
		button.add_item(option.text_of(value))
		button.set_item_metadata(chosen, value)
	button.select(chosen)
	button.item_selected.connect(func(index: int) -> void: _set_option(button.get_item_metadata(index), option.property))
	row.add_child(button)


func _set_option(value: Variant, property: StringName) -> void:
	if value == Graphics.current_profile().get(property):
		return
	Graphics.set_value(property, value)
	_show_values.call_deferred()


func _make_fixed_label(text: String) -> Label:
	var label: Label = make_label(text, 15)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2(150, 0) if not text.is_empty() else Vector2(56, 0)
	return label
