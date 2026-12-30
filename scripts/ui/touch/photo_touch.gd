# Touch-Knöpfe des Fotomodus: Stick und Wischen wie beim Spielen, dazu Auslöser, höher, tiefer, Figur zeigen und Fertig.
# Der Fotomodus blendet die gewöhnliche Touch-Ebene aus; er zeigt stattdessen diese hier. Auch sie drückt nur Aktionen,
# was sie bewirken, steht in PhotoMode.
class_name PhotoTouch
extends Control

## Wischen: so viele Grad soll sich die Kamera drehen.
signal turned(degrees: Vector2)
## Zwei Finger: positiv = sie nähern sich, das Bild wird weiter.
signal pinched(pixels: float)

const CONFIG: TouchConfig = TouchControls.CONFIG

var _stick: TouchStick
var _buttons: Dictionary[StringName, TouchButton] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = TouchControls.THEME
	var look := LookArea.new()
	look.config = CONFIG
	look.turned.connect(turned.emit)
	look.pinched.connect(pinched.emit)
	add_child(look)
	_stick = TouchStick.new()
	_stick.config = CONFIG
	_stick.can_run = false
	add_child(_stick)
	var labels: Dictionary[StringName, String] = {&"build_confirm": tr("Foto"), &"interact": tr("Figur"), &"jump": tr("Höher"),
		&"dive": tr("Tiefer"), &"release_mouse": tr("Fertig")}
	for action: StringName in labels:
		var button: TouchButton = TouchButton.create(action, labels[action], CONFIG.extra_size, CONFIG)
		add_child(button)
		_buttons[action] = button
	resized.connect(_arrange)
	InputMode.settings.changed.connect(_arrange)
	_arrange()


func _arrange() -> void:
	var area: Rect2 = TouchControls.safe_area(self)
	_stick.arrange(area, size)
	modulate.a = InputMode.settings.opacity
	var places: Array[Rect2] = TouchControls.make_places(area)
	_buttons[&"build_confirm"].place(places[TouchControls.BIG_PLACE])
	_buttons[&"interact"].place(places[0])
	_buttons[&"dive"].place(places[1])
	_buttons[&"jump"].place(places[2])
	var corner: float = CONFIG.corner_margin
	var done: float = TouchControls.scaled(CONFIG.extra_size)
	_buttons[&"release_mouse"].place(Rect2(area.end.x - corner - done, area.position.y + corner, done, done))
