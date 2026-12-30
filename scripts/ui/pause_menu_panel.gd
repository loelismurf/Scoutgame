# Pausenmenü (Esc): Weiterspielen, Pfadi-Pass, Aussehen und Bücher, Einstellungen, Steuerung, Spiel verlassen (zurück ins
# Startmenü) oder ganz beenden. Grafik, Ton und Bedienungshilfen liegen im Fenster «Einstellungen» (settings_panel.gd),
# alle Tasten im Fenster «Steuerung» (controls_panel.gd).
# Die Welt läuft im Hintergrund weiter – wie später im Mehrspieler-Modus, wo man nicht anhalten kann.
class_name PauseMenuPanel
extends MenuPanel

## «Einstellungen» wurde gedrückt – das HUD öffnet das Fenster dazu.
signal settings_requested
## «Steuerung» wurde gedrückt.
signal controls_requested
## «Pfadi-Pass» wurde gedrückt (auch für Gamepad-Spieler, die keine Taste P haben).
signal profile_requested
## «Aussehen» wurde gedrückt.
signal look_requested
## «Anleitung» wurde gedrückt.
signal guide_requested
## «Fotoalbum» wurde gedrückt.
signal album_requested
## «Rückmeldung» wurde gedrückt.
signal feedback_requested
## «Testfenster» wurde gedrückt (nur in der Testwelt).
signal tests_requested


func _ready() -> void:
	super()
	set_title("Pause")


func refresh() -> void:
	clear_content()
	var resume := Button.new()
	resume.text = "Weiterspielen"
	resume.pressed.connect(close_requested.emit)
	add_content(resume)
	if TestWorld.is_active:
		var tests := Button.new()
		tests.name = "TestsButton"
		tests.text = "Testfenster (F10)"
		tests.pressed.connect(tests_requested.emit)
		add_content(tests)
	var profile := Button.new()
	profile.text = "Pfadi-Pass (Rang, Fähigkeiten, Abzeichen)"
	profile.pressed.connect(profile_requested.emit)
	add_content(profile)
	var look := Button.new()
	look.text = "Aussehen (Figur und Kleider)"
	look.pressed.connect(look_requested.emit)
	add_content(look)
	var album := Button.new()
	album.text = "Fotoalbum"
	album.pressed.connect(album_requested.emit)
	add_content(album)
	var handbook := Button.new()
	handbook.text = "Pfadibüchlein (Theorie)"
	handbook.pressed.connect(Events.handbook_requested.emit.bind(""))
	add_content(handbook)
	var guide := Button.new()
	guide.text = "Anleitung (Wie geht das Spiel?)"
	guide.pressed.connect(guide_requested.emit)
	add_content(guide)
	add_content(HSeparator.new())
	var settings := Button.new()
	settings.name = "SettingsButton"
	settings.text = "Einstellungen (Grafik, Ton, Bedienungshilfen)"
	settings.pressed.connect(settings_requested.emit)
	add_content(settings)
	var controls := Button.new()
	controls.name = "ControlsButton"
	controls.text = tr("Steuerung (Knöpfe und Tempo)") if InputMode.is_touch else tr("Steuerung (Tasten und Maus)")
	controls.pressed.connect(controls_requested.emit)
	add_content(controls)
	var feedback := Button.new()
	feedback.text = "Rückmeldung geben"
	feedback.pressed.connect(feedback_requested.emit)
	add_content(feedback)

	_add_invite()
	add_content(HSeparator.new())
	var leave := Button.new()
	leave.name = "LeaveButton"
	leave.text = "Spiel verlassen (zurück ins Startmenü)"
	leave.pressed.connect(_leave_game)
	add_content(leave)
	var quit := Button.new()
	quit.text = "Spiel beenden"
	quit.pressed.connect(get_tree().quit)
	add_content(quit)
	add_content(make_label("Das Spiel läuft im Hintergrund weiter.", 14))


# Mit der Hauptszene verschwindet auch SaveSession und speichert dabei. Aufgeräumt wird danach im Startmenü.
func _leave_game() -> void:
	get_tree().change_scene_to_file.call_deferred(PlayerSync.START_MENU_SCENE)


# Nur für den Host: Einladungscode zeigen, kopieren, erneuern oder ausschalten.
func _add_invite() -> void:
	var sync := get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	var session: SaveSession = sync.save_session if sync != null else null
	var access: ServerAccess = session.get_access() if session != null else null
	if access == null:
		return
	add_content(make_label("Freunde einladen", 18))
	var required := CheckBox.new()
	required.text = "Neue Leute brauchen einen Einladungscode"
	required.button_pressed = access.invite_required
	required.toggled.connect(func(is_on: bool) -> void:
		access.invite_required = is_on
		session.save_access()
		refresh.call_deferred())
	add_content(required)
	if not access.invite_required:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var code := Label.new()
	code.name = "InviteCode"
	code.text = access.shown_code()
	code.add_theme_font_size_override("font_size", 24)
	row.add_child(code)
	var copy := Button.new()
	copy.text = "Kopieren"
	copy.pressed.connect(func() -> void: DisplayServer.clipboard_set(access.shown_code()))
	row.add_child(copy)
	var renew := Button.new()
	renew.text = "Neuer Code"
	renew.pressed.connect(func() -> void:
		access.renew()
		session.save_access()
		refresh.call_deferred())
	row.add_child(renew)
	add_content(row)
	add_content(make_label("Wer schon einmal hier war, braucht keinen Code mehr.", 14))
