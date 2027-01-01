# Startmenü mit drei Seiten: Start, «Gemeinsam spielen» (Server, Anmeldung und Profil: ServerMenu) und Einstellungen.
# Hierher führt auch «Spiel verlassen» im Pausenmenü. Einen Server startet man nur über die Kommandozeile (E-111).
# In die Welt führt das Ladebild (scripts/ui/loading_screen.gd).
#
# Ohne Menü starten (praktisch zum Testen, Werte in data/balancing/network.tres):
#   -- --solo                     allein spielen
#   -- --spieltest                Spieltest-Modus (allein, frischer Spielstand, Protokoll)
#   -- --testwelt[=gitarre]       Testwelt: alles offen, nichts wird gespeichert (TestWorld)
#   -- --host[=Port]              Spiel öffnen und mitspielen
#   -- --server[=Port]            nur Server, ohne eigene Figur (geht auch mit --headless); die Server-exe macht das von selbst
#   -- --join=Adresse[:Port]      zu diesem Server, z. B. --join=192.168.1.20. Zum Testen mit --name=… --password=… (und
#                                 --invite=Code) gleich hinein; gibt es das Konto noch nicht, entsteht es
#   -- --name=Name                Spielername (sonst der zuletzt im Menü eingegebene)
#   -- --profile=Name             eigenes Profil (z. B. zwei Clients auf einem Rechner)
#   -- --list-backups, --restore=JJJJ-MM-TT, --list-accounts, --reset-password=Name   Wartung des Spielstands (SaveCommands)
#   -- --land-check               rechnet dieses System dieselbe Landschaft wie ein anderes? (LandCheck)
class_name StartMenu
extends Control

## Seiten des Menüs.
const PAGE_START: int = 0
const PAGE_TOGETHER: int = 1
const PAGE_SETTINGS: int = 2
const BACKGROUND: Texture2D = preload("res://assets/textures/ui/title.webp")
const GAME_THEME: String = "res://assets/ui/game_theme.tres"

# Die Kommandozeile gilt nur beim Programmstart. Sonst ginge es nach «Spiel verlassen» mit --solo oder --join gleich wieder los.
static var _is_first_start: bool = true

var _menu: PanelContainer
var _pages: Array[VBoxContainer] = []
var _server_menu: ServerMenu
var _graphics_panel: GraphicsPanel = null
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
	# Nur im echten Spiel, nicht wenn ein Test das Menü irgendwo einhängt.
	if PerformanceTest.is_needed() and get_tree().current_scene == self and not _has_flag(OS.get_cmdline_user_args(), "--join"):
		var test := PerformanceTest.new()
		add_child(test)
		await test.finished
	_open_menu(problem if problem != "-" else Network.last_error)


# Zurück aus einem Spiel: Die Welt ist schon weg, und SaveSession hat gespeichert. Jetzt die Verbindung trennen und den alten
# Stand vergessen, damit nichts davon ins nächste Spiel gerät.
func _forget_last_game() -> void:
	TestWorld.stop()
	Network.login.close()
	Server.reset()
	Client.reset()


func _open_menu(error_text: String) -> void:
	_build_ui()
	if not error_text.is_empty():
		show_page(PAGE_TOGETHER)
		_server_menu.show_servers(error_text)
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
		_join.call_deferred(arguments)
		return "-"  # das Menü erscheint und verbindet
	if error_text == "":
		_enter_game.call_deferred()
	elif Network.last_error == error_text and (_has_flag(arguments, "--server") or LaunchMode.is_server_exe()):
		printerr("FEHLER: %s" % error_text)  # ein Server ohne Fenster kann niemanden fragen
		get_tree().quit(1)
	return error_text


func _join(arguments: PackedStringArray) -> void:
	var target: PackedStringArray = _argument_value(arguments, "--join").split(":")
	var port: int = int(target[1]) if target.size() > 1 else Network.config.default_port
	var password: String = _argument_value(arguments, "--password")
	show_page(PAGE_TOGETHER)
	if password.is_empty():
		_server_menu.open(target[0], port)
		return
	var answer: Dictionary = await Network.login.open(target[0], port)
	if answer["ok"]:
		answer = await Network.login.sign_in_or_register(Network.player_name, password, _argument_value(arguments, "--invite"))
	if answer["ok"]:
		answer = await Network.login.enter()
	if answer["ok"]:
		_enter_game()
	else:
		_server_menu.show_servers(answer["text"])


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
	_menu = PanelContainer.new()
	_menu.theme = load(GAME_THEME) as Theme
	_menu.theme_type_variation = &"MenuPanelFrame"
	center.add_child(_menu)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_menu.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420, 0)
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Abenteuer im Tannental"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	for build_page: Callable in [_build_start_page, _build_together_page, _build_settings_page]:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 10)
		box.add_child(page)
		_pages.append(page)
		build_page.call(page)

	show_page(PAGE_START)


## Zeigt eine Seite des Menüs (PAGE_START, PAGE_TOGETHER, PAGE_SETTINGS).
func show_page(index: int) -> void:
	for i: int in _pages.size():
		_pages[i].visible = i == index


# Erste Seite: gemeinsam spielen zuerst. Das Sologame steht klein zuunterst, es braucht kein Login.
func _build_start_page(page: VBoxContainer) -> void:
	var together: Button = _make_button("Gemeinsam spielen", _on_together_pressed)
	together.name = "TogetherButton"
	together.custom_minimum_size = Vector2(0, 56)
	together.add_theme_font_size_override("font_size", 24)
	page.add_child(together)
	page.add_child(_make_button("Einstellungen", show_page.bind(PAGE_SETTINGS)))
	if TestWorld.is_available():
		var tests: Button = _make_button("Testwelt", _on_tests_pressed)
		tests.name = "TestWorldButton"
		tests.tooltip_text = "Alles offen zum Ausprobieren. Dein Spielstand bleibt, wie er ist."
		page.add_child(tests)
	page.add_child(_make_button("Beenden", get_tree().quit))
	page.add_child(HSeparator.new())
	var solo: Button = _make_button("Sologame (ohne Login)", _on_solo_pressed)
	solo.name = "SoloButton"
	solo.tooltip_text = "Allein spielen. Der Spielstand liegt nur auf diesem Gerät."
	solo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	solo.add_theme_font_size_override("font_size", 15)
	page.add_child(solo)


func _build_together_page(page: VBoxContainer) -> void:
	_server_menu = ServerMenu.new()
	_server_menu.name = "ServerMenu"
	_server_menu.add_window = _add_window
	_server_menu.ask_songbook = _with_songbook_answer
	_server_menu.closed.connect(show_page.bind(PAGE_START))
	_server_menu.entering.connect(_enter_game)
	page.add_child(_server_menu)


func _on_together_pressed() -> void:
	show_page(PAGE_TOGETHER)
	_server_menu.show_servers()


func _build_settings_page(page: VBoxContainer) -> void:
	page.add_child(_make_button("Grafik", _on_graphics_pressed))
	page.add_child(_make_button("Ton", _on_sound_pressed))
	page.add_child(_make_button("Steuerung", _on_controls_pressed))
	page.add_child(_make_button("Bedienungshilfen", _on_accessibility_pressed))
	page.add_child(_make_button("Liederbuch Rondo", _on_songbook_pressed))
	page.add_child(_make_button("Zurück", show_page.bind(PAGE_START)))


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


func _on_solo_pressed() -> void:
	_with_character(_start_solo)


# Ein neues Sologame beginnt mit Name und Figur: Sie stehen nur auf diesem Gerät und in keinem Profil. Danach geht es mit «action»
# weiter.
func _with_character(action: Callable) -> void:
	if SaveSession.has_saved_game() and ClientProfile.has_look():
		_with_songbook_answer(action)
		return
	if _creator != null:
		_creator.get_parent().queue_free()
	_creator = CharacterCreator.new()
	_creator.name = "CharacterCreator"
	_creator.start_name = ClientProfile.get_player_name()
	_creator.finished.connect(func(player_name: String, look: CharacterLook) -> void:
		ClientProfile.set_look(look)
		ClientProfile.set_player_name(player_name)
		action.call())
	_add_window(_creator)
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


func _start_solo() -> void:
	Network.player_name = ClientProfile.get_player_name()  # auf einem Server kann man anders heissen
	Network.start_solo()
	_enter_game()


# Nur zum Entwickeln: ohne Namen und ohne eigene Figur gleich hinein.
func _on_tests_pressed() -> void:
	TestWorld.start()
	_enter_game()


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


# Fenster über dem Menü, das sich mit «Schliessen» wieder versteckt. Solange es offen ist, verschwindet das Menü: Es schiene sonst durch.
func _add_window(panel: MenuPanel) -> void:
	var layer := CenterContainer.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.theme = load(GAME_THEME) as Theme
	add_child(layer)
	layer.add_child(panel)
	panel.close_requested.connect(panel.hide)
	panel.visibility_changed.connect(func() -> void: _menu.visible = not panel.visible)


func _enter_game() -> void:
	Network.last_error = ""
	LoadingScreen.enter_world(get_tree())
