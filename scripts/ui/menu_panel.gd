# Grundform aller Menüfenster (Rucksack, Dialog, Werkbank, Baumenü):
# Rahmen mit Titel, Schliessen-Knopf und einem Inhaltsbereich, der von der Unterklasse gefüllt wird.
#
# Geöffnet und geschlossen werden die Fenster vom HUD (scripts/ui/hud.gd), damit immer nur eines offen ist.
class_name MenuPanel
extends PanelContainer

## Der Schliessen-Knopf wurde gedrückt.
signal close_requested
## Der Knopf «Zurück» wurde gedrückt (nur Fenster, die zu einem anderen gehören, siehe show_back_button).
signal back_requested

## So viel Platz bleibt über und unter dem Inhalt für Titel und Rahmen. Ist der Inhalt höher, kann man rollen.
const SCREEN_MARGIN: float = 130.0
## Mit Touch zählt auf dem kleinen Bildschirm jeder Punkt.
const SCREEN_MARGIN_TOUCH: float = 106.0
## So viel Platz bleibt links und rechts zusammen.
const SIDE_MARGIN: float = 40.0

## Breite des Fensters.
@export var panel_width: float = 560.0
## So viel höher als sonst ist der Rahmen (z. B. die gemalte Seite des Tagebuchs). Um so viel wird der Inhalt niedriger.
var frame_extra: float = 0.0

## Kann man weitergehen, während dieses Fenster offen ist? (Karte)
var lets_walk: bool = false

var _title_label: Label
var _up_button: Button
var _content: VBoxContainer
var _frame_scroll: ScrollContainer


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


## Zeigt neben «Schliessen» den Knopf «Zurück», für Fenster, die man aus einem anderen heraus öffnet.
func show_back_button() -> void:
	_up_button.show()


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


## Wie make_label, aber mit Auszeichnung im Text: [b]fett[/b].
func make_rich_label(text: String, font_size: int = 18) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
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
	_up_button = Button.new()
	_up_button.name = "UpButton"
	_up_button.text = "Zurück"
	_up_button.pressed.connect(back_requested.emit)
	_up_button.hide()
	header.add_child(_up_button)
	var close_button := Button.new()
	close_button.text = "Schliessen"
	close_button.pressed.connect(close_requested.emit)
	header.add_child(close_button)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame_scroll = ScrollContainer.new()
	_frame_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_frame_scroll.follow_focus = true
	_frame_scroll.add_child(_content)
	layout.add_child(_frame_scroll)
	_content.minimum_size_changed.connect(_fit_height)
	get_viewport().size_changed.connect(_fit_height)
	InputMode.changed.connect(_fit_height)


## So viel Höhe brauchen Titel, Rahmen und Abstand zum Bildschirmrand.
static func screen_margin() -> float:
	return SCREEN_MARGIN_TOUCH if InputMode.is_touch else SCREEN_MARGIN


# Das Fenster ist so hoch wie sein Inhalt, aber nie höher als der Bildschirm.
func _fit_height() -> void:
	var screen: Vector2 = get_viewport_rect().size
	_frame_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, screen.y - screen_margin() - frame_extra)
	# Mit grosser Schrift kann ein Fenster breiter sein als der Bildschirm: Dann rollt man auch seitwärts.
	var wide: float = minf(panel_width, screen.x - SIDE_MARGIN)
	custom_minimum_size.x = wide
	var is_too_wide: bool = _content.get_combined_minimum_size().x > screen.x - SIDE_MARGIN * 2.0
	_frame_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if is_too_wide else ScrollContainer.SCROLL_MODE_DISABLED
