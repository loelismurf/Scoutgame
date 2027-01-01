# «Gemeinsam spielen» im Startmenü: gemerkte Server, Anmeldung und Profil. Die Nachrichten dahinter stehen in LoginClient.
#
# Ablauf:   Deine Server → (verbinden) → Anmelden oder «Neues Konto» → Profil → Spielen
#   Ist dieses Gerät dort angemeldet geblieben, kommt nach dem Verbinden gleich das Profil.
#   Nach einem Einladungscode fragt das Menü erst, wenn der Server einen verlangt.
#   Aussehen, Stufe und Kleider gehören zum Konto auf dem Server. So spielt man am Handy mit derselben Figur weiter wie am PC.
# Jede Seite wird neu aufgebaut, wenn sie erscheint. Ist die Verbindung inzwischen abgerissen, stellt _do sie wieder her.
class_name ServerMenu
extends VBoxContainer

## Zurück auf die erste Seite des Startmenüs.
signal closed
## Der Server hat ja gesagt: jetzt die Welt laden.
signal entering

const ERROR_COLOR := Color(0.75, 0.15, 0.1)
const SMALL: int = 15

## Öffnet ein Fenster über dem Menü (StartMenu): func(panel: MenuPanel).
var add_window: Callable
## Fragt einmal nach dem gedruckten Liederbuch und macht dann weiter (StartMenu): func(action: Callable).
var ask_songbook: Callable

# Der Server, um den es gerade geht (Eintrag aus ClientProfile.get_servers).
var _server: Dictionary = {}
var _status: Label
var _look_panel: LookPanel = null
var _creator: CharacterCreator = null


func _ready() -> void:
	add_theme_constant_override("separation", 10)


# --------------------------------------------------------------------------------------------
# Deine Server
# --------------------------------------------------------------------------------------------

func show_servers(error_text: String = "") -> void:
	Network.login.close()
	var servers: Array[Dictionary] = ClientProfile.get_servers()
	if servers.is_empty():
		_show_edit({}, error_text)
		return
	_start_page("Deine Server")
	for server: Dictionary in servers:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		var join: Button = _make_button(_label_of(server), _connect_to.bind(server))
		join.name = "ServerButton"
		join.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		join.custom_minimum_size = Vector2(0, 48)
		join.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if not String(server["player"]).is_empty():
			join.text = tr("%s – als %s") % [_label_of(server), server["player"]]
		row.add_child(join)
		row.add_child(_make_button("Ändern", _show_edit.bind(server)))
	_add_button("Server hinzufügen", _show_edit.bind({}))
	_add_button("Zurück", closed.emit)
	_end_page(error_text)


## Gleich zu diesem Server, ohne ihn in der Liste zu suchen (Kommandozeile --join).
func open(address: String, port: int) -> void:
	for server: Dictionary in ClientProfile.get_servers():
		if server["address"] == address and server["port"] == port:
			_connect_to(server)
			return
	_connect_to({"label": "", "address": address, "port": port, "id": "", "player": ""})


# server leer = neuer Eintrag.
func _show_edit(server: Dictionary, error_text: String = "") -> void:
	_start_page("Server hinzufügen" if server.is_empty() else "Server ändern")
	var address: LineEdit = _add_field("Adresse", "z. B. 192.168.1.20", str(server.get("address", "")), 100)
	address.name = "AddressEdit"
	var label: LineEdit = _add_field("Name für deine Liste (wenn du magst)", "z. B. Unsere Abteilung", str(server.get("label", "")), 30)
	var port := SpinBox.new()
	port.name = "PortSpin"
	port.min_value = 1024
	port.max_value = 65535
	port.value = server.get("port", Network.config.default_port)
	var other_port := CheckBox.new()
	other_port.text = "Anderen Port verwenden"
	other_port.button_pressed = port.value != Network.config.default_port
	port.visible = other_port.button_pressed
	other_port.toggled.connect(func(is_on: bool) -> void:
		port.visible = is_on
		if not is_on:  # ausgeschaltet gilt wieder der übliche Port
			port.value = Network.config.default_port)
	add_child(other_port)
	add_child(port)
	var save := func() -> void:
		if address.text.strip_edges().is_empty():
			_say("Bitte die Adresse des Servers eingeben.", true)
			return
		var changed: Dictionary = {"label": label.text.strip_edges(), "address": address.text.strip_edges(), "port": int(port.value),
			"id": str(server.get("id", "")), "player": str(server.get("player", ""))}
		_save_server(server, changed)
		if server.is_empty():
			_connect_to(changed)
		else:
			show_servers()
	address.text_submitted.connect(func(_text: String) -> void: save.call())
	_add_button("Verbinden" if server.is_empty() else "Speichern", save, true).name = "SaveServerButton"
	if not server.is_empty():
		_add_button("Aus der Liste entfernen", func() -> void:
			_save_server(server, {})
			show_servers())
	_add_button("Zurück", func() -> void:
		if ClientProfile.get_servers().is_empty():
			closed.emit()
		else:
			show_servers())
	_end_page(error_text, address)


# Ersetzt einen Eintrag und stellt ihn an den Anfang. old leer = neu, new leer = entfernen.
func _save_server(old: Dictionary, new: Dictionary) -> void:
	var servers: Array[Dictionary] = ClientProfile.get_servers().filter(func(entry: Dictionary) -> bool:
		return not _is_same(entry, old) and not _is_same(entry, new))
	if not new.is_empty():
		servers.push_front(new)
	ClientProfile.set_servers(servers)


static func _is_same(a: Dictionary, b: Dictionary) -> bool:
	return not b.is_empty() and a["address"] == b["address"] and a["port"] == b["port"]


func _label_of(server: Dictionary) -> String:
	return server["label"] if not String(server["label"]).is_empty() else server["address"]


# --------------------------------------------------------------------------------------------
# Verbinden und anmelden
# --------------------------------------------------------------------------------------------

func _connect_to(server: Dictionary) -> void:
	_server = server
	_start_page(_label_of(server), true)
	_add_button("Abbrechen", show_servers)
	_end_page("")
	_say(tr("Verbinde mit %s …") % _label_of(server), false)
	var answer: Dictionary = await Network.login.open(server["address"], server["port"])
	if not answer["ok"]:
		if answer["reason"] != "cancelled":
			show_servers(answer["text"])
	elif Network.login.is_signed_in():
		_after_sign_in()
	elif not String(server["id"]).is_empty() and server["id"] != Network.login.server_id:
		_show_sign_in("Hinter dieser Adresse läuft jetzt ein anderer Server als beim letzten Mal. Dein Konto von dort gibt es hier nicht.")
	else:
		_show_sign_in()


func _show_sign_in(error_text: String = "") -> void:
	_start_page("Anmelden")
	_add_hint(tr("Server: %s") % _label_of(_server))
	var player_name: LineEdit = _add_field("Dein Name im Spiel", "z. B. Fuchs", _server["player"], NameFilter.MAX_LENGTH)
	player_name.name = "NameEdit"
	var password: LineEdit = _add_password("Passwort")
	password.name = "PasswordEdit"
	var stays: CheckBox = _add_stays()
	var send := func() -> void:
		var answer: Dictionary = await _do("Du wirst angemeldet …",
			func() -> Dictionary: return await Network.login.sign_in(player_name.text, password.text, stays.button_pressed))
		if answer["ok"]:
			_after_sign_in()
	password.text_submitted.connect(func(_text: String) -> void: send.call())
	_add_button("Anmelden", send, true).name = "SignInButton"
	_add_button("Neues Konto", _show_register).name = "RegisterButton"
	_add_button("Zurück", show_servers)
	_add_hint("Passwort vergessen? Wer den Server betreibt, kann dir ein neues geben.")
	_end_page(error_text, player_name if player_name.text.is_empty() else password)


# Auch für Konten von früher, die noch keinen Namen haben: Wer mit so einem Gerät kommt, ist schon angemeldet.
func _show_register(wanted_name: String = "", error_text: String = "") -> void:
	var has_account: bool = Network.login.is_signed_in()
	_start_page("Name und Passwort wählen" if has_account else "Neues Konto")
	if has_account:
		_add_hint("Dein Spielstand ist noch da. Wähle einen Namen und ein Passwort, dann kannst nur du damit spielen, auch auf einem anderen Gerät.")
		wanted_name = ClientProfile.get_player_name() if wanted_name.is_empty() else wanted_name
	var player_name: LineEdit = _add_field("Wie heisst du im Spiel? (kein echter Name)", "z. B. Fuchs", wanted_name, NameFilter.MAX_LENGTH)
	player_name.name = "NameEdit"
	var password: LineEdit = _add_password(tr("Passwort (mindestens %d Zeichen)") % Network.config.min_password_length)
	password.name = "PasswordEdit"
	var repeated: LineEdit = _add_password("Passwort noch einmal")
	repeated.name = "RepeatEdit"
	_add_hint("Nimm ein Passwort, das du sonst nirgends brauchst.")
	var stays: CheckBox = _add_stays()
	var send := func() -> void:
		var problem: String = NameFilter.problem(player_name.text)
		if problem.is_empty():
			problem = _password_problem(password.text, repeated.text)
		if not problem.is_empty():
			_say(problem, true)
			return
		_register(player_name.text, password.text, stays.button_pressed, "")
	repeated.text_submitted.connect(func(_text: String) -> void: send.call())
	_add_button("Weiter" if has_account else "Konto erstellen", send, true).name = "CreateButton"
	_add_button("Zurück", show_servers if has_account else _show_sign_in)
	_end_page(error_text, player_name)


func _register(player_name: String, password: String, stays: bool, invite_code: String) -> void:
	var has_account: bool = Network.login.is_signed_in()
	var answer: Dictionary = await _do("Dein Konto wird erstellt …",
		func() -> Dictionary: return await Network.login.register(player_name, password, stays, invite_code))
	if not answer["ok"]:
		if answer["reason"] == "invite":
			_show_invite(player_name, password, stays, "" if invite_code.is_empty() else str(answer["text"]))
		elif answer["reason"] == "name" and not invite_code.is_empty():  # inzwischen hat ihn jemand anderes genommen
			_show_register(player_name, answer["text"])
		return
	if has_account and Network.login.person.look == null and ClientProfile.has_look():
		await _do("", func() -> Dictionary: return await Network.login.send_look(ClientProfile.get_look()))
	_after_sign_in()


# Erscheint nur, wenn der Server einen Code verlangt.
func _show_invite(player_name: String, password: String, stays: bool, error_text: String) -> void:
	_start_page("Einladungscode")
	_add_hint("Für diesen Server brauchst du einen Einladungscode. Frag die Person, die ihn betreibt. Du brauchst ihn nur dieses eine Mal.")
	var code: LineEdit = _add_field("Code", "z. B. FUCH-S234", "", 20)
	code.name = "InviteEdit"
	var send := func() -> void:
		if not code.text.strip_edges().is_empty():
			_register(player_name, password, stays, code.text)
	code.text_submitted.connect(func(_text: String) -> void: send.call())
	_add_button("Weiter", send, true).name = "InviteButton"
	_add_button("Zurück", _show_register.bind(player_name))
	_end_page(error_text, code)


func _after_sign_in() -> void:
	if Network.login.player_name.is_empty():
		_show_register()
		return
	var changed: Dictionary = _server.duplicate()
	changed.merge({"id": Network.login.server_id, "player": Network.login.player_name}, true)
	_save_server(_server, changed)
	_server = changed
	show_profile()
	if Network.login.person.look == null:  # neues Konto: zuerst die Figur
		_open_creator(show_profile)


# --------------------------------------------------------------------------------------------
# Profil
# --------------------------------------------------------------------------------------------

func show_profile() -> void:
	_start_page(Network.login.player_name, true)
	_add_hint(tr("%s auf %s") % [tr(BadgeData.stage_name(Network.login.person.progression.stage)), _label_of(_server)])
	var play: Button = _add_button("Spielen", _play, true)
	play.name = "EnterButton"
	play.custom_minimum_size = Vector2(0, 56)
	_add_button("Aussehen", _open_look).name = "LookButton"
	_add_button("Passwort ändern", _show_password)
	_add_button("Abmelden", _sign_out).name = "SignOutButton"
	_add_button("Zurück", show_servers)
	_end_page("", play)


func _play() -> void:
	if Network.login.person.look == null:
		_open_creator(_play)
	else:
		ask_songbook.call(_enter)


func _enter() -> void:
	var answer: Dictionary = await _do("Einen Moment …", Network.login.enter)
	if answer["ok"]:
		entering.emit()


func _open_look() -> void:
	if Network.login.person.look == null:
		_open_creator(show_profile)
		return
	if _look_panel == null:
		_look_panel = LookPanel.new()
		_look_panel.name = "LookPanel"
		_look_panel.look_chosen.connect(func(look: CharacterLook) -> void:
			_do("Dein Aussehen wird gespeichert …", func() -> Dictionary: return await Network.login.send_look(look)))
		add_window.call(_look_panel)
	_look_panel.person = Network.login.person
	_look_panel.refresh()
	_look_panel.show()


# Figur gestalten und dem Server schicken, danach weiter mit «action». Abbrechen geht: Dann fragt «Spielen» noch einmal.
func _open_creator(action: Callable) -> void:
	if _creator != null:
		_creator.get_parent().queue_free()
	_creator = CharacterCreator.new()
	_creator.name = "CharacterCreator"
	_creator.asks_name = false
	_creator.person = Network.login.person
	_creator.finished.connect(func(_name: String, look: CharacterLook) -> void:
		var answer: Dictionary = await _do("Dein Aussehen wird gespeichert …",
			func() -> Dictionary: return await Network.login.send_look(look))
		if answer["ok"]:
			action.call())
	add_window.call(_creator)
	_creator.refresh()
	_creator.show()


func _show_password() -> void:
	_start_page("Passwort ändern")
	_add_hint("Danach musst du dich auf deinen anderen Geräten neu anmelden.")
	var old: LineEdit = _add_password("Bisheriges Passwort")
	old.name = "OldPasswordEdit"
	var password: LineEdit = _add_password(tr("Neues Passwort (mindestens %d Zeichen)") % Network.config.min_password_length)
	password.name = "PasswordEdit"
	var repeated: LineEdit = _add_password("Neues Passwort noch einmal")
	repeated.name = "RepeatEdit"
	var send := func() -> void:
		var problem: String = _password_problem(password.text, repeated.text)
		if not problem.is_empty():
			_say(problem, true)
			return
		var answer: Dictionary = await _do("Dein Passwort wird geändert …",
			func() -> Dictionary: return await Network.login.change_password(old.text, password.text))
		if answer["ok"]:
			show_profile()
			_say("Dein neues Passwort gilt ab jetzt.", false)
	_add_button("Ändern", send, true).name = "ChangeButton"
	_add_button("Zurück", show_profile)
	_end_page("", old)


func _sign_out() -> void:
	_set_busy("Einen Moment …")
	await Network.login.sign_out()
	_show_sign_in()


func _password_problem(password: String, repeated: String) -> String:
	if password.length() < Network.config.min_password_length:
		return tr("Das Passwort braucht mindestens %d Zeichen.") % Network.config.min_password_length
	return "" if password == repeated else "Die beiden Passwörter sind nicht gleich."


# --------------------------------------------------------------------------------------------
# Bausteine
# --------------------------------------------------------------------------------------------

# Erledigt etwas beim Server. So lange ist die Seite gesperrt. Bei einem Nein steht der Grund darunter.
func _do(text: String, action: Callable) -> Dictionary:
	_set_busy(text)
	var answer: Dictionary = await Network.login.reopen()
	if answer["ok"]:
		answer = await action.call()
	_set_busy("")
	if not answer["ok"]:
		if answer["reason"] == "signed_out":
			_show_sign_in(answer["text"])
		else:
			_say(answer["text"], true)
	return answer


func _set_busy(text: String) -> void:
	for control: Node in find_children("*", "Control", true, false):
		if control is BaseButton:
			(control as BaseButton).disabled = not text.is_empty()
		elif control is LineEdit:
			(control as LineEdit).editable = text.is_empty()
	_say(text, false)


func _say(text: String, is_error: bool) -> void:
	_status.text = text
	_status.visible = not text.is_empty()
	if is_error:
		_status.add_theme_color_override("font_color", ERROR_COLOR)
	else:
		_status.remove_theme_color_override("font_color")


# is_name: Der Titel ist ein Name und wird nicht übersetzt.
func _start_page(title: String, is_name: bool = false) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var label := Label.new()
	label.text = tr(title) if not is_name else title
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	_status = Label.new()
	_status.name = "StatusLabel"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _end_page(error_text: String, first: Control = null) -> void:
	add_child(_status)
	_say(error_text, true)
	if first != null and not InputMode.is_touch:  # mit Touch ginge sonst gleich die Tastatur auf
		_focus.call_deferred(first)


func _focus(control: Control) -> void:
	if is_instance_valid(control) and control.is_visible_in_tree():
		control.grab_focus()


func _add_hint(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", SMALL)
	add_child(label)


func _add_field(title: String, example: String, text: String, max_length: int) -> LineEdit:
	_add_hint(title)
	var field := LineEdit.new()
	field.placeholder_text = example
	field.max_length = max_length
	field.text = text
	add_child(field)
	return field


func _add_password(title: String) -> LineEdit:
	_add_hint(title)
	var row := HBoxContainer.new()
	var field := LineEdit.new()
	field.secret = true
	field.max_length = 100
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	var shows := CheckBox.new()
	shows.text = "Zeigen"
	shows.toggled.connect(func(is_on: bool) -> void: field.secret = not is_on)
	row.add_child(shows)
	add_child(row)
	return field


func _add_stays() -> CheckBox:
	var stays := CheckBox.new()
	stays.name = "StayBox"
	stays.text = "Auf diesem Gerät angemeldet bleiben"
	stays.button_pressed = true
	add_child(stays)
	return stays


func _add_button(text: String, action: Callable, is_main: bool = false) -> Button:
	var button: Button = _make_button(text, action)
	if is_main:
		button.add_theme_font_size_override("font_size", 22)
	add_child(button)
	return button


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button
