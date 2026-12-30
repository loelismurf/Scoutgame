# Das aufgeklappte Menü der Touch-Steuerung: grosse Knöpfe für alles, was am PC eine eigene Taste hat (Rucksack, Karte …).
#
# Jeder Knopf schickt die passende Aktion ins Spiel; geöffnet werden die Fenster wie immer vom HUD. Ein Tipp daneben oder die
# Zurück-Taste klappt das Menü wieder zu. Neuer Eintrag: eine Zeile in ENTRIES.
class_name TouchMenu
extends Control

const ENTRIES: Dictionary[StringName, String] = {
	&"toggle_inventory": "Rucksack", &"toggle_journal": "Tagebuch", &"toggle_map": "Karte", &"toggle_build_menu": "Bauen",
	&"toggle_guild": "Abteilung", &"toggle_group": "Spielgruppe", &"chat_open": "Chat", &"toggle_photo": "Fotografieren",
	&"next_village": "Nächstes Dorf", &"toggle_profile": "Pfadi-Pass", &"release_mouse": "Pause",
}
const COLUMNS: int = 4

var config: TouchConfig


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # ein Tipp daneben kommt hier an
	hide()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var frame := PanelContainer.new()
	frame.theme_type_variation = &"MenuPanelFrame"
	center.add_child(frame)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", roundi(config.menu_gap))
	grid.add_theme_constant_override("v_separation", roundi(config.menu_gap))
	frame.add_child(grid)
	for action: StringName in ENTRIES:
		var button := Button.new()
		button.name = String(action).to_pascal_case()
		button.text = ENTRIES[action]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = config.menu_entry_size
		button.pressed.connect(_choose.bind(action))
		grid.add_child(button)


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventScreenTouch and event.is_pressed():
		hide()


# Vor dem HUD: Dort würde «Zurück» sonst das Pausenmenü öffnen.
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"release_mouse"):
		hide()
		get_viewport().set_input_as_handled()


func _choose(action: StringName) -> void:
	hide()
	TouchButton.tap(action)
