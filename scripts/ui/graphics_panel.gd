# Fenster «Grafik»: Profil (Sehr niedrig … Ultra), Render-Auflösung, Bildrate, V-Sync.
# Jede Änderung gilt sofort und wird gespeichert (Autoload Graphics, user://settings.cfg).
# Ein Profil mit anderem Renderer wirkt erst nach einem Neustart – das Fenster sagt das an.
class_name GraphicsPanel
extends MenuPanel

const RENDERER_NAMES: Dictionary[String, String] = {
	GraphicsProfile.FORWARD_PLUS: "Forward+ (volle Effekte)",
	GraphicsProfile.COMPATIBILITY: "Compatibility (für schwache PCs)",
}

var _profile_button: OptionButton
var _description: Label
var _restart_hint: Label
var _scale_slider: HSlider
var _scale_label: Label
var _fps_button: OptionButton
var _vsync_box: CheckBox
var _show_fps_box: CheckBox
var _show_minimap_box: CheckBox
var _upscaling_box: CheckBox


func _ready() -> void:
	super()
	set_title("Grafik")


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
	_restart_hint = make_label("", 15)
	_restart_hint.add_theme_color_override("font_color", Color(0.6, 0.25, 0.1))
	add_content(_restart_hint)

	add_content(HSeparator.new())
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
	_fps_button.item_selected.connect(func(index: int) -> void: Graphics.set_max_fps(int(_fps_button.get_item_metadata(index))))
	fps_row.add_child(_fps_button)
	add_content(fps_row)

	_vsync_box = CheckBox.new()
	_vsync_box.text = "V-Sync (kein Bildreissen, an den Bildschirm gekoppelt)"
	_vsync_box.toggled.connect(Graphics.set_vsync)
	add_content(_vsync_box)
	_show_fps_box = CheckBox.new()
	_show_fps_box.text = "Bildrate oben rechts anzeigen"
	_show_fps_box.toggled.connect(Graphics.set_show_fps)
	add_content(_show_fps_box)
	_show_minimap_box = CheckBox.new()
	_show_minimap_box.text = "Minikarte unten rechts anzeigen"
	_show_minimap_box.toggled.connect(Graphics.set_show_minimap)
	add_content(_show_minimap_box)
	_show_values()


## Wählt ein Profil wie ein Klick in der Liste (auch für Tests).
func choose_profile(profile_id: String) -> void:
	Graphics.set_profile(profile_id)
	_show_values()


func _on_profile_selected(index: int) -> void:
	choose_profile(String(_profile_button.get_item_metadata(index)))


func _show_values() -> void:
	var profile: GraphicsProfile = Graphics.current_profile()
	for index: int in _profile_button.item_count:
		if _profile_button.get_item_metadata(index) == profile.id:
			_profile_button.select(index)
	_description.text = tr("%s\nRenderer: %s") % [profile.description, RENDERER_NAMES.get(profile.renderer, profile.renderer)]
	_restart_hint.text = "Dieses Profil braucht einen anderen Renderer – er wird nach einem Neustart des Spiels aktiv." \
		if Graphics.needs_restart() else ""
	_restart_hint.visible = Graphics.needs_restart()
	_scale_slider.set_value_no_signal(Graphics.resolution_scale)
	_scale_label.text = tr("%d %%") % roundi(Graphics.resolution_scale * 100.0)
	for index: int in _fps_button.item_count:
		if int(_fps_button.get_item_metadata(index)) == Graphics.max_fps:
			_fps_button.select(index)
	_vsync_box.set_pressed_no_signal(Graphics.vsync)
	_upscaling_box.set_pressed_no_signal(Graphics.use_upscaling)
	_upscaling_box.disabled = profile.sharp_lines <= 0
	_show_fps_box.set_pressed_no_signal(Graphics.show_fps)
	_show_minimap_box.set_pressed_no_signal(Graphics.show_minimap)


func _make_fixed_label(text: String) -> Label:
	var label: Label = make_label(text, 15)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2(150, 0) if not text.is_empty() else Vector2(56, 0)
	return label
