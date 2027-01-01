# Startmenü mit drei Seiten: Start, «Gemeinsam spielen» (beitreten) und Einstellungen.
# Hierher führt auch «Spiel verlassen» im Pausenmenü. Einen Server startet man nur über die Kommandozeile (E-111).
# In die Welt führt das Ladebild (scripts/ui/loading_screen.gd).
#
# Ohne Menü starten (praktisch zum Testen, Werte in data/balancing/network.tres):
#   -- --solo                     allein spielen
#   -- --spieltest                Spieltest-Modus (allein, frischer Spielstand, Protokoll)
#   -- --testwelt[=gitarre]       Testwelt: alles offen, nichts wird gespeichert (TestWorld)
#   -- --host[=Port]              Spiel öffnen und mitspielen
#   -- --server[=Port]            nur Server, ohne eigene Figur (geht auch mit --headless); die Server-exe macht das von selbst
#   -- --join=Adresse[:Port]      beitreten, z. B. --join=192.168.1.20
#   -- --invite=Code              Einladungscode, nur beim ersten Beitreten nötig (Server: --open, --new-invite, siehe ServerAccess)
#   -- --name=Name                Spielername (sonst der zuletzt im Menü eingegebene)
#   -- --profile=Name             eigenes Profil (z. B. zwei Clients auf einem Rechner)
#   -- --list-backups, --restore=JJJJ-MM-TT   Sicherungen zeigen oder zurückspielen (SaveCommands)
#   -- --land-check               rechnet dieses System dieselbe Landschaft wie ein anderes? (LandCheck)
class_name StartMenu
extends Control

## Seiten des Menüs.
const PAGE_START: int = 0
const PAGE_TOGETHER: int = 1
const PAGE_SETTINGS: int = 2
const ERROR_COLOR := Color(0.75, 0.15, 0.1)
const BACKGROUND: Texture2D = preload("res://assets/textures/ui/title.webp")
const GAME_THEME: String = "res://assets/ui/game_theme.tres"

# Die Kommandozeile gilt nur beim Programmstart. Sonst ginge es nach «Spiel verlassen» mit --solo oder --join gleich wieder los.
static var _is_first_start: bool = true

var _pages: Array[VBoxContainer] = []
var _name_box: VBoxContainer
var _name_edit: LineEdit
var _address_edit: LineEdit
var _invite_edit: LineEdit
var _port_spin: SpinBox
var _status_label: Label
var _graphics_panel: GraphicsPanel = null
var _look_panel: LookPanel = null
var _creator: CharacterCreator = null
var _sound_panel: SoundPanel = null
var _controls_panel: ControlsPanel = null
var _accessibility_panel: AccessibilityPanel = null
var _songbook_panel: SongbookPanel = null


func _ready() -> void:
	if _is_first_start:
		_is_first_start = false
		_start_program()
	else:
		_forget_last_game()
		_open_menu(Network.last_error)


# Beim Programmstart: Kommandozeile auswerten, sonst das Menü zeigen.
func _start_program() -> void:
	var exit_code: int = SaveCommands.run(OS.get_cmdline_user_args())
	if exit_code == SaveCommands.NOTHING:
		exit_code = LandCheck.run(OS.get_cmdline_user_args())
	if exit_code != SaveCommands.NOTHING:
		get_tree().quit(exit_code)
		return
	var profile: String = _argument_value(OS.get_cmdline_user_args(), "--profile")
	if profile.is_valid_identifier():
		ClientProfile.path_override = "user://profile_%s.json" % profile
	Network.player_name = ClientProfile.get_player_name()
	TieWords.apply()
	var problem: String = _start_from_command_line(OS.get_cmdline_user_args())
	if problem == "":
		return  # Szenenwechsel läuft
	_open_menu(problem if problem != "-" else Network.last_error)


# Zurück aus einem Spiel: Die Welt ist schon weg, und SaveSession hat gespeichert. Jetzt die Verbindung trennen und den alten
# Stand vergessen, damit nichts davon ins nächste Spiel gerät.
func _forget_last_game() -> void:
	TestWorld.stop()
	Network.close()
	Server.reset()
	Client.reset()


func _open_menu(error_text: String) -> void:
	_build_ui()
	if not error_text.is_empty():
		show_page(PAGE_TOGETHER)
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
	# Die Testwelt zuerst: Mit «--testwelt=hase --spieltest» gibt es dort ein Protokoll.
	if _has_flag(arguments, TestWorld.COMMAND_LINE_FLAG) and TestWorld.is_available():
		TestWorld.start(_argument_value(arguments, TestWorld.COMMAND_LINE_FLAG))
		error_text = ""
	elif "--solo" in arguments or PlaytestSession.COMMAND_LINE_FLAG in arguments:
		Network.start_solo()
		error_text = ""
	elif _has_flag(arguments, "--server") or LaunchMode.is_server_exe():
		error_text = Network.start_host(_port_value(arguments, "--server", default_port), true)
	elif _has_flag(arguments, "--host"):
		error_text = Network.start_host(_port_value(arguments, "--host", default_port))
	elif _has_flag(arguments, "--join"):
		var target: PackedStringArray = _argument_value(arguments, "--join").split(":")
		var port: int = int(target[1]) if target.size() > 1 else default_port
		Network.invite_code = _argument_value(arguments, "--invite")
		error_text = Network.start_client(target[0], port)
	if error_text == "":
		_enter_game.call_deferred()
	elif Network.last_error == error_text and (_has_flag(arguments, "--server") or LaunchMode.is_server_exe()):
		printerr("FEHLER: %s" % error_text)  # ein Server ohne Fenster kann niemanden fragen
		get_tree().quit(1)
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
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Abenteuer im Tannental"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_name_edit = LineEdit.new()
	_name_edit.max_length = NameFilter.MAX_LENGTH
	_name_edit.placeholder_text = "z. B. Fuchs"
	_name_edit.text = Network.player_name
	for build_page: Callable in [_build_start_page, _build_together_page, _build_settings_page]:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 10)
		box.add_child(page)
		_pages.append(page)
		build_page.call(page)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.hide()
	box.add_child(_status_label)
	show_page(PAGE_START)


## Zeigt eine Seite des Menüs (PAGE_START, PAGE_TOGETHER, PAGE_SETTINGS).
func show_page(index: int) -> void:
	for i: int in _pages.size():
		_pages[i].visible = i == index
	# Beim ersten Mal fragt der CharacterCreator nach dem Namen. Später braucht man ihn beim gemeinsamen Spielen und
	# für ein neues Abenteuer; sonst steht er nicht im Weg.
	var asks_name: bool = ClientProfile.has_look() \
		and (index == PAGE_TOGETHER or (index == PAGE_START and not SaveSession.has_saved_game()))
	_name_box.visible = asks_name
	_name_box.reparent(_pages[index if asks_name else PAGE_START])
	_name_box.get_parent().move_child(_name_box, 0)
	_status_label.hide()


# Erste Seite: das Wichtigste zuerst.
func _build_start_page(page: VBoxContainer) -> void:
	_name_box = VBoxContainer.new()
	_name_box.add_child(_make_hint("Wie heisst du im Spiel? (kein echter Name)"))
	_name_box.add_child(_name_edit)
	page.add_child(_name_box)
	var play: Button = _make_button("Weiterspielen", _on_solo_pressed)
	if not SaveSession.has_saved_game():
		play.text = "Abenteuer beginnen"
	play.name = "PlayButton"
	play.custom_minimum_size = Vector2(0, 56)
	play.add_theme_font_size_override("font_size", 24)
	page.add_child(play)
	page.add_child(_make_button("Gemeinsam spielen", show_page.bind(PAGE_TOGETHER)))
	page.add_child(_make_button("Aussehen", _on_look_pressed))
	page.add_child(_make_button("Einstellungen", show_page.bind(PAGE_SETTINGS)))
	if TestWorld.is_available():
		var tests: Button = _make_button("Testwelt", _on_tests_pressed)
		tests.name = "TestWorldButton"
		tests.tooltip_text = "Alles offen zum Ausprobieren. Dein Spielstand bleibt, wie er ist."
		page.add_child(tests)
	page.add_child(_make_button("Beenden", get_tree().quit))


# Gemeinsam spielen: einem Server beitreten. Den Port braucht fast niemand, er ist eingeklappt.
func _build_together_page(page: VBoxContainer) -> void:
	page.add_child(HSeparator.new())
	page.add_child(_make_hint("Bei Freunden mitspielen:"))
	_address_edit = LineEdit.new()
	_address_edit.placeholder_text = "Adresse, z. B. 192.168.1.20"
	_address_edit.text = Network.server_address.get_slice(":", 0)  # nach einer Absage nicht alles neu tippen
	page.add_child(_address_edit)
	_invite_edit = LineEdit.new()
	_invite_edit.placeholder_text = "Einladungscode (nur beim ersten Mal)"
	_invite_edit.max_length = 20
	_invite_edit.text = Network.invite_code
	page.add_child(_invite_edit)
	page.add_child(_make_button("Beitreten", _on_join_pressed))
	page.add_child(HSeparator.new())
	_port_spin = SpinBox.new()
	_port_spin.min_value = 1024
	_port_spin.max_value = 65535
	_port_spin.value = Network.config.default_port
	_port_spin.hide()
	var advanced := CheckBox.new()
	advanced.text = "Anderen Port verwenden"
	advanced.toggled.connect(_on_port_toggled)
	page.add_child(advanced)
	page.add_child(_port_spin)
	page.add_child(_make_button("Zurück", show_page.bind(PAGE_START)))


func _build_settings_page(page: VBoxContainer) -> void:
	page.add_child(_make_button("Grafik", _on_graphics_pressed))
	page.add_child(_make_button("Ton", _on_sound_pressed))
	page.add_child(_make_button("Steuerung", _on_controls_pressed))
	page.add_child(_make_button("Bedienungshilfen", _on_accessibility_pressed))
	page.add_child(_make_button("Liederbuch Rondo", _on_songbook_pressed))
	page.add_child(_make_button("Zurück", show_page.bind(PAGE_START)))


# Ausgeschaltet gilt wieder der übliche Port.
func _on_port_toggled(is_on: bool) -> void:
	_port_spin.visible = is_on
	if not is_on:
		_port_spin.value = Network.config.default_port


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
	_status_label.visible = not text.is_empty()
	if is_error:
		_status_label.add_theme_color_override("font_color", ERROR_COLOR)
	else:
		_status_label.remove_theme_color_override("font_color")


func _remember_name() -> void:
	Network.player_name = _name_edit.text.strip_edges()
	ClientProfile.set_player_name(Network.player_name)


# Wer noch keine Figur hat, gestaltet zuerst eine. Danach geht es mit «action» weiter.
func _with_character(action: Callable) -> void:
	if ClientProfile.has_look():
		_with_songbook_answer(action)
		return
	if _creator == null:
		_creator = CharacterCreator.new()
		_creator.name = "CharacterCreator"
		_add_window(_creator)
	for connection: Dictionary in _creator.finished.get_connections():
		_creator.finished.disconnect(connection["callable"])
	_creator.finished.connect(func(player_name: String) -> void:
		_name_edit.text = player_name
		show_page(PAGE_START if _pages[PAGE_START].visible else PAGE_TOGETHER)
		action.call())
	_creator.start_name = _name_edit.text
	_creator.refresh()
	_creator.show()


# Wer seine Figur gestaltet hat, bevor es die Frage nach dem gedruckten Rondo gab, beantwortet sie hier einmal (E-161).
func _with_songbook_answer(action: Callable) -> void:
	if ClientProfile.has_rondo_answer():
		action.call()
		return
	_on_songbook_pressed()
	_songbook_panel.answered.connect(func() -> void:
		_songbook_panel.hide()
		action.call(), CONNECT_ONE_SHOT)


func _on_solo_pressed() -> void:
	_with_character(_start_solo)


func _start_solo() -> void:
	_remember_name()
	Network.start_solo()
	_enter_game()


# Nur zum Entwickeln: ohne Namen und ohne eigene Figur gleich hinein.
func _on_tests_pressed() -> void:
	TestWorld.start()
	_enter_game()


func _on_join_pressed() -> void:
	if _address_edit.text.strip_edges().is_empty():
		_show_status("Bitte die Adresse des Servers eingeben.", true)
		return
	_with_character(_start_joining)


func _start_joining() -> void:
	_remember_name()
	var address: String = _address_edit.text.strip_edges()
	Network.invite_code = _invite_edit.text.strip_edges()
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


func _on_controls_pressed() -> void:
	if _controls_panel == null:
		_controls_panel = ControlsPanel.new()
		_add_window(_controls_panel)
	_controls_panel.refresh()
	_controls_panel.show()


func _on_accessibility_pressed() -> void:
	if _accessibility_panel == null:
		_accessibility_panel = AccessibilityPanel.new()
		_add_window(_accessibility_panel)
	_accessibility_panel.refresh()
	_accessibility_panel.show()


func _on_songbook_pressed() -> void:
	if _songbook_panel == null:
		_songbook_panel = SongbookPanel.new()
		_songbook_panel.name = "SongbookPanel"
		_add_window(_songbook_panel)
	# Eine frühere Frage, die ohne Antwort geschlossen wurde, darf nicht nachträglich ein Spiel starten.
	for connection: Dictionary in _songbook_panel.answered.get_connections():
		_songbook_panel.answered.disconnect(connection["callable"])
	_songbook_panel.refresh()
	_songbook_panel.show()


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
	LoadingScreen.enter_world(get_tree())
