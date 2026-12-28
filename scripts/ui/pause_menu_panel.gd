# Pausenmenü (Esc): Weiterspielen, Pfadi-Pass, Aussehen, Grafik- und Ton-Einstellungen, Steuerungsübersicht, Spiel verlassen
# (zurück ins Startmenü) oder ganz beenden.
# Die Welt läuft im Hintergrund weiter – wie später im Mehrspieler-Modus, wo man nicht anhalten kann.
class_name PauseMenuPanel
extends MenuPanel

## «Grafik» wurde gedrückt – das HUD öffnet das Grafik-Fenster.
signal graphics_requested
## «Ton» wurde gedrückt.
signal sound_requested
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
## «Bedienungshilfen» wurde gedrückt.
signal accessibility_requested
## «Rückmeldung» wurde gedrückt.
signal feedback_requested

## Zeilen der Steuerungsübersicht: Bezeichnung → Aktionen aus der Eingabebelegung.
const CONTROLS: Array[Array] = [
	["Gehen", [&"move_forward", &"move_left", &"move_back", &"move_right"]],
	["Rennen", [&"sprint"]],
	["Springen", [&"jump"]],
	["Auftauchen (im Wasser)", [&"jump"]],
	["Abtauchen (im Wasser)", [&"dive"]],
	["Benutzen / sprechen", [&"interact"]],
	["Beil oder Säge wechseln (beim Fällen)", [&"switch_tool"]],
	["Taschenlampe ein- und ausschalten", [&"toggle_flashlight"]],
	["Anfrage annehmen / ablehnen", [&"answer_yes", &"answer_no"]],
	["Rucksack", [&"toggle_inventory"]],
	["Tagebuch", [&"toggle_journal"]],
	["Pfadi-Pass", [&"toggle_profile"]],
	["Karte", [&"toggle_map"]],
	["Umsehen, ohne zu gehen", [&"toggle_free_look"]],
	["Minikarte ein- und ausblenden", [&"toggle_minimap"]],
	["Minikarte: näher / weiter", [&"minimap_zoom_in", &"minimap_zoom_out"]],
	["Fotografieren", [&"toggle_photo"]],
	["Nächstes Dorf zeigen", [&"next_village"]],
	["Abteilung", [&"toggle_guild"]],
	["Spielgruppe", [&"toggle_group"]],
	["Baumenü", [&"toggle_build_menu"]],
	["Gebäude drehen", [&"build_rotate"]],
	["Gebäude platzieren", [&"build_confirm"]],
	["Bauen abbrechen", [&"build_cancel"]],
	["Eigenes Gebäude abbauen", [&"dismantle"]],
	["Kamera zoomen", [&"camera_zoom_in", &"camera_zoom_out"]],
	["Alle Tasten ein- und ausblenden", [&"toggle_key_help"]],
	["Vollbild ein- und ausschalten", [&"toggle_fullscreen"]],
	["Menü / Fenster schliessen", [&"release_mouse"]],
]


func _ready() -> void:
	super()
	set_title("Pause")


func refresh() -> void:
	clear_content()
	var resume := Button.new()
	resume.text = "Weiterspielen"
	resume.pressed.connect(close_requested.emit)
	add_content(resume)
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
	var graphics := Button.new()
	graphics.text = "Grafik-Einstellungen"
	graphics.pressed.connect(graphics_requested.emit)
	add_content(graphics)
	var sound := Button.new()
	sound.text = "Ton-Einstellungen"
	sound.pressed.connect(sound_requested.emit)
	add_content(sound)

	var controls := Button.new()
	controls.text = "Steuerung einstellen (Maus und Tasten)"
	controls.pressed.connect(controls_requested.emit)
	add_content(controls)
	var help := Button.new()
	help.text = "Bedienungshilfen (Schriftgrösse, entspannte Minispiele)"
	help.pressed.connect(accessibility_requested.emit)
	add_content(help)
	var feedback := Button.new()
	feedback.text = "Rückmeldung geben"
	feedback.pressed.connect(feedback_requested.emit)
	add_content(feedback)

	_add_invite()
	add_content(make_label("Steuerung (Maus und Tastatur, Gamepad geht auch)", 18))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	for row: Array in CONTROLS:
		grid.add_child(_make_cell(row[0]))
		grid.add_child(_make_cell(_describe_actions(row[1])))
	add_content(grid)
	add_content(make_label("Mit der Maus schaust du dich um. Das Spiel läuft im Hintergrund weiter.", 14))

	var leave := Button.new()
	leave.name = "LeaveButton"
	leave.text = "Spiel verlassen (zurück ins Startmenü)"
	leave.pressed.connect(_leave_game)
	add_content(leave)
	var quit := Button.new()
	quit.text = "Spiel beenden"
	quit.pressed.connect(get_tree().quit)
	add_content(quit)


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


# Tabellenzelle ohne Zeilenumbruch (in einem Raster hätte ein Umbruch keine Breite zum Messen).
func _make_cell(text: String) -> Label:
	var label: Label = make_label(text, 15)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label


func _describe_actions(actions: Array) -> String:
	if actions.size() == 4:
		return InputNames.walk_keys()
	var parts: PackedStringArray = []
	for action: StringName in actions:
		parts.append(InputNames.describe(action))
	return " / ".join(parts)
