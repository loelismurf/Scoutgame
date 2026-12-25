# Pausenmenü (Esc): Weiterspielen, Pfadi-Pass, Aussehen, Grafik- und Ton-Einstellungen, Steuerungsübersicht, Spiel beenden.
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

## Zeilen der Steuerungsübersicht: Bezeichnung → Aktionen aus der Eingabebelegung.
const CONTROLS: Array[Array] = [
	["Gehen", [&"move_forward", &"move_left", &"move_back", &"move_right"]],
	["Rennen", [&"sprint"]],
	["Springen", [&"jump"]],
	["Auftauchen (im Wasser)", [&"jump"]],
	["Abtauchen (im Wasser)", [&"dive"]],
	["Benutzen / sprechen", [&"interact"]],
	["Rucksack", [&"toggle_inventory"]],
	["Tagebuch", [&"toggle_journal"]],
	["Pfadi-Pass", [&"toggle_profile"]],
	["Karte", [&"toggle_map"]],
	["Umsehen, ohne zu gehen", [&"toggle_free_look"]],
	["Minikarte ein- und ausblenden", [&"toggle_minimap"]],
	["Minikarte: näher / weiter", [&"minimap_zoom_in", &"minimap_zoom_out"]],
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

	add_content(make_label("Steuerung (Maus und Tastatur, Gamepad geht auch)", 18))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	for row: Array in CONTROLS:
		grid.add_child(_make_cell(row[0]))
		grid.add_child(_make_cell(_describe_actions(row[1])))
	add_content(grid)
	add_content(make_label("Mit der Maus schaust du dich um. Das Spiel läuft im Hintergrund weiter.", 14))

	var quit := Button.new()
	quit.text = "Spiel beenden"
	quit.pressed.connect(get_tree().quit)
	add_content(quit)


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
