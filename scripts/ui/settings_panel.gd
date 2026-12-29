# Fenster «Einstellungen» im Pausenmenü: führt zu Grafik, Ton und Bedienungshilfen.
# Neue Einstellungsfenster kommen hier dazu, nicht ins Pausenmenü. Die Tasten haben dort einen eigenen Punkt «Steuerung».
class_name SettingsPanel
extends MenuPanel

## «Grafik» wurde gedrückt – das HUD öffnet das Grafik-Fenster.
signal graphics_requested
## «Ton» wurde gedrückt.
signal sound_requested
## «Bedienungshilfen» wurde gedrückt.
signal accessibility_requested


func _ready() -> void:
	super()
	set_title("Einstellungen")


func refresh() -> void:
	clear_content()
	var graphics := Button.new()
	graphics.name = "GraphicsButton"
	graphics.text = "Grafik"
	graphics.pressed.connect(graphics_requested.emit)
	add_content(graphics)
	var sound := Button.new()
	sound.name = "SoundButton"
	sound.text = "Ton"
	sound.pressed.connect(sound_requested.emit)
	add_content(sound)
	var help := Button.new()
	help.name = "AccessibilityButton"
	help.text = "Bedienungshilfen (Schriftgrösse, entspannte Minispiele)"
	help.pressed.connect(accessibility_requested.emit)
	add_content(help)
