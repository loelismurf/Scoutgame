# Kompass oben in der Mitte: ein Band mit Himmelsrichtungen und Gradzahl, wie beim Peilen.
# Sichtbar, sobald man einen Kompass im Rucksack hat (Gegenstand «kompass»). 0° = Norden, 90° = Osten.
class_name CompassStrip
extends Control

## Gegenstand, der den Kompass sichtbar macht.
const ITEM_ID: String = "kompass"
## Wie viele Grad das Band zeigt.
const VISIBLE_DEGREES: float = 120.0
const LETTERS: Dictionary = {0: "N", 45: "NO", 90: "O", 135: "SO", 180: "S", 225: "SW", 270: "W", 315: "NW"}

var heading: float = 0.0
var _menu_open: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(420, 54)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Client.inventory_changed.connect(_update_visibility)
	Events.menu_toggled.connect(func(is_open: bool) -> void:
		_menu_open = is_open
		_update_visibility())
	_update_visibility()


## Ohne Kompass oder bei offenem Fenster ausgeblendet.
func _update_visibility() -> void:
	visible = not _menu_open and Client.get_state() != null and Client.get_state().inventory.has(ITEM_ID, 1)


func _process(_delta: float) -> void:
	if not visible:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		heading = MapImage.heading_of(-camera.global_basis.z)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	draw_rect(Rect2(Vector2(0, 0), Vector2(size.x, 34)), Color(0.12, 0.1, 0.08, 0.55))
	var pixels_per_degree: float = size.x / VISIBLE_DEGREES
	var first: int = floori((heading - VISIBLE_DEGREES * 0.5) / 15.0) * 15
	var degree: int = first
	while degree <= heading + VISIBLE_DEGREES * 0.5:
		var x: float = size.x * 0.5 + (degree - heading) * pixels_per_degree
		var wrapped: int = posmod(degree, 360)
		if LETTERS.has(wrapped):
			var text: String = LETTERS[wrapped]
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var color := Color(1, 0.45, 0.35) if wrapped == 0 else Color.WHITE
			draw_string(font, Vector2(x - width * 0.5, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
		else:
			draw_line(Vector2(x, 8), Vector2(x, 22), Color(1, 1, 1, 0.7), 2.0)
		degree += 15
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5 - 7, 34), Vector2(size.x * 0.5 + 7, 34),
		Vector2(size.x * 0.5, 26)]), Color(1, 0.85, 0.3))
	var label: String = "%03d°" % (roundi(heading) % 360)
	var label_width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string_outline(font, Vector2(size.x * 0.5 - label_width * 0.5, 52), label, HORIZONTAL_ALIGNMENT_LEFT,
		-1, 16, 4, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(size.x * 0.5 - label_width * 0.5, 52), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		Color.WHITE)
