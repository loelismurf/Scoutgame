# Grundform aller Menüfenster (Rucksack, Dialog, Werkbank, Baumenü):
# Rahmen mit Titel, Schliessen-Knopf und einem Inhaltsbereich, der von der Unterklasse gefüllt wird.
#
# Geöffnet und geschlossen werden die Fenster vom HUD (scripts/ui/hud.gd), damit immer nur eines offen ist.
class_name MenuPanel
extends PanelContainer

## Der Schliessen-Knopf wurde gedrückt.
signal close_requested

## Breite des Fensters.
@export var panel_width: float = 560.0

var _title_label: Label
var _content: VBoxContainer


func _ready() -> void:
	hide()
	theme_type_variation = &"MenuPanelFrame"  # Pergament-Rahmen aus assets/ui/game_theme.tres
	# Zentriert wird das Fenster vom CenterContainer «Menus» im HUD.
	custom_minimum_size = Vector2(panel_width, 0)
	_build_frame()


## Füllt den Inhalt neu (von Unterklassen überschrieben). Wird beim Öffnen aufgerufen.
func refresh() -> void:
	pass


func set_title(text: String) -> void:
	_title_label.text = text


## Entfernt den bisherigen Inhalt.
func clear_content() -> void:
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()


## Fügt ein Element in den Inhaltsbereich ein.
func add_content(control: Control) -> void:
	_content.add_child(control)


## Hilfsfunktion: einfacher Text mit Zeilenumbruch.
func make_label(text: String, font_size: int = 18) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _build_frame() -> void:
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)
	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)
	var close_button := Button.new()
	close_button.text = "Schliessen"
	close_button.pressed.connect(close_requested.emit)
	header.add_child(close_button)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	layout.add_child(_content)
