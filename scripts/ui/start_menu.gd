# Startmenü: allein spielen, ein Spiel für andere öffnen (Host) oder einem Spiel beitreten.
#
# Ohne Menü starten (praktisch zum Testen, Werte in data/balancing/network.tres):
#   -- --solo                     allein spielen
#   -- --spieltest                Spieltest-Modus (allein, frischer Spielstand, Protokoll)
#   -- --host[=Port]              Spiel öffnen und mitspielen
#   -- --server[=Port]            nur Server, ohne eigene Figur (geht auch mit --headless)
#   -- --join=Adresse[:Port]      beitreten, z. B. --join=192.168.1.20
#   -- --name=Name                Spielername (sonst der zuletzt im Menü eingegebene)
#   -- --profile=Name             eigenes Profil (z. B. zwei Clients auf einem Rechner)
class_name StartMenu
extends Control

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const ERROR_COLOR := Color(0.75, 0.15, 0.1)
const BACKGROUND: Texture2D = preload("res://assets/textures/ui/valley_map.png")
const GAME_THEME: String = "res://assets/ui/game_theme.tres"

var _name_edit: LineEdit
var _address_edit: LineEdit
var _port_spin: SpinBox
var _status_label: Label
var _graphics_panel: GraphicsPanel = null
var _look_panel: LookPanel = null
var _sound_panel: SoundPanel = null


func _ready() -> void:
	var profile: String = _argument_value(OS.get_cmdline_user_args(), "--profile")
	if profile.is_valid_identifier():
		ClientProfile.path_override = "user://profile_%s.json" % profile
	Network.player_name = ClientProfile.get_player_name()
	var problem: String = _start_from_command_line(OS.get_cmdline_user_args())
	if problem == "":
		return  # Szenenwechsel läuft
	_build_ui()
	var error_text: String = problem if problem != "-" else Network.last_error
	_show_status(error_text, not error_text.is_empty())
	Network.last_error = ""


# --------------------------------------------------------------------------------------------
# Start über die Kommandozeile
# --------------------------------------------------------------------------------------------

# Gibt "" zurück, wenn gestartet wurde; "-" wenn nichts gewünscht war; sonst einen Fehlertext.
func _start_from_command_line(arguments: PackedStringArray) -> String:
	var wanted_name: String = _argument_value(arguments, "--name")
	if not wanted_name.is_empty():
		Network.player_name = wanted_name
	var default_port: int = Network.config.default_port
	var error_text: String = "-"
	if "--solo" in arguments or PlaytestSession.COMMAND_LINE_FLAG in arguments:
		Network.start_solo()
		error_text = ""
	elif _has_flag(arguments, "--server"):
		error_text = Network.start_host(_port_value(arguments, "--server", default_port), true)
	elif _has_flag(arguments, "--host"):
		error_text = Network.start_host(_port_value(arguments, "--host", default_port))
	elif _has_flag(arguments, "--join"):
		var target: PackedStringArray = _argument_value(arguments, "--join").split(":")
		var port: int = int(target[1]) if target.size() > 1 else default_port
		error_text = Network.start_client(target[0], port)
	if error_text == "":
		_enter_game.call_deferred()
	return error_text


func _has_flag(arguments: PackedStringArray, flag: String) -> bool:
	for argument: String in arguments:
		if argument == flag or argument.begins_with(flag + "="):
			return true
	return false


func _argument_value(arguments: PackedStringArray, flag: String) -> String:
	for argument: String in arguments:
		if argument.begins_with(flag + "="):
			return argument.trim_prefix(flag + "=")
	return ""


func _port_value(arguments: PackedStringArray, flag: String, default_port: int) -> int:
	var value: String = _argument_value(arguments, flag)
	return int(value) if value.is_valid_int() else default_port


# --------------------------------------------------------------------------------------------
# Menü
# --------------------------------------------------------------------------------------------

func _build_ui() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var background := TextureRect.new()
	background.texture = BACKGROUND
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme = load(GAME_THEME) as Theme
	panel.theme_type_variation = &"MenuPanelFrame"
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420, 0)
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Abenteuer im Tannental"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	box.add_child(_make_hint("Dein Spielname (kein echter Name):"))
	_name_edit = LineEdit.new()
	_name_edit.max_length = NameFilter.MAX_LENGTH
	_name_edit.placeholder_text = "z. B. Fuchs"
	_name_edit.text = Network.player_name
	box.add_child(_name_edit)

	box.add_child(_make_button("Allein spielen", _on_solo_pressed))
	box.add_child(HSeparator.new())

	box.add_child(_make_hint("Gemeinsam spielen (Port für Host und Beitreten):"))
	_port_spin = SpinBox.new()
	_port_spin.min_value = 1024
	_port_spin.max_value = 65535
	_port_spin.value = Network.config.default_port
	box.add_child(_port_spin)
	box.add_child(_make_button("Spiel für andere öffnen", _on_host_pressed))

	_address_edit = LineEdit.new()
	_address_edit.placeholder_text = "Adresse des Hosts, z. B. 192.168.1.20"
	box.add_child(_address_edit)
	box.add_child(_make_button("Beitreten", _on_join_pressed))
	box.add_child(HSeparator.new())
	box.add_child(_make_button("Aussehen (Figur und Kleider)", _on_look_pressed))
	box.add_child(_make_button("Grafik-Einstellungen", _on_graphics_pressed))
	box.add_child(_make_button("Ton-Einstellungen", _on_sound_pressed))
	box.add_child(_make_button("Beenden", get_tree().quit))

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status_label)


func _make_hint(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


func _show_status(text: String, is_error: bool) -> void:
	_status_label.text = text
	if is_error:
		_status_label.add_theme_color_override("font_color", ERROR_COLOR)
	else:
		_status_label.remove_theme_color_override("font_color")


func _remember_name() -> void:
	Network.player_name = _name_edit.text.strip_edges()
	ClientProfile.set_player_name(Network.player_name)


func _on_solo_pressed() -> void:
	_remember_name()
	Network.start_solo()
	_enter_game()


func _on_host_pressed() -> void:
	_remember_name()
	var error_text: String = Network.start_host(int(_port_spin.value))
	if error_text.is_empty():
		_enter_game()
	else:
		_show_status(error_text, true)


func _on_join_pressed() -> void:
	_remember_name()
	var address: String = _address_edit.text.strip_edges()
	if address.is_empty():
		_show_status("Bitte die Adresse des Hosts eingeben.", true)
		return
	var error_text: String = Network.start_client(address, int(_port_spin.value))
	if error_text.is_empty():
		_enter_game()
	else:
		_show_status(error_text, true)


func _on_graphics_pressed() -> void:
	if _graphics_panel == null:
		_graphics_panel = GraphicsPanel.new()
		_add_window(_graphics_panel)
	_graphics_panel.refresh()
	_graphics_panel.show()


func _on_sound_pressed() -> void:
	if _sound_panel == null:
		_sound_panel = SoundPanel.new()
		_add_window(_sound_panel)
	_sound_panel.refresh()
	_sound_panel.show()


func _on_look_pressed() -> void:
	if _look_panel == null:
		_look_panel = LookPanel.new()
		_add_window(_look_panel)
	_look_panel.refresh()
	_look_panel.show()


# Fenster über dem Menü, das sich mit «Schliessen» wieder versteckt.
func _add_window(panel: MenuPanel) -> void:
	var layer := CenterContainer.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.theme = load(GAME_THEME) as Theme
	add_child(layer)
	layer.add_child(panel)
	panel.close_requested.connect(panel.hide)


func _enter_game() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)
