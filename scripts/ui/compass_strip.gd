# Kompass oben in der Mitte: ein Band mit Himmelsrichtungen und Gradzahl, wie beim Peilen.
# Sichtbar, sobald man einen Kompass im Rucksack hat (Gegenstand «kompass»). 0° = Norden, 90° = Osten.
# Hat das aktuelle Quest-Ziel eine Peilung (GoToObjective.compass_bearing), zeigt das Band dort eine Marke –
# wie ein eingestellter Kompass. Liegt die Peilung ausserhalb des Bandes, zeigt ein Pfeil am Rand die Drehrichtung.
class_name CompassStrip
extends Control

## Gegenstand, der den Kompass sichtbar macht.
const ITEM_ID: String = "kompass"
## Wie viele Grad das Band zeigt.
const VISIBLE_DEGREES: float = 120.0
const LETTERS: Dictionary = {0: "N", 45: "NO", 90: "O", 135: "SO", 180: "S", 225: "SW", 270: "W", 315: "NW"}
const BEARING_COLOR: Color = Color(1.0, 0.55, 0.15)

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


## Eingestellte Peilung des aktuellen Quest-Ziels in Grad, −1 wenn keine.
func target_bearing() -> int:
	var state: PlayerState = Client.get_state()
	if state == null:
		return -1
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as GoToObjective
		if objective != null and objective.compass_bearing >= 0:
			return objective.compass_bearing
	return -1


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
	_draw_bearing(target_bearing(), pixels_per_degree, BEARING_COLOR)
	var guide: VillageGuide = VillageGuide.of(self)  # nächstes Dorf (Taste N)
	if guide != null and guide.village != null:
		_draw_bearing(roundi(guide.bearing()), pixels_per_degree, VillageGuide.COLOR.lerp(Color.WHITE, 0.4))
	var label: String = "%03d°" % (roundi(heading) % 360)
	var label_width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string_outline(font, Vector2(size.x * 0.5 - label_width * 0.5, 52), label, HORIZONTAL_ALIGNMENT_LEFT,
		-1, 16, 4, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(size.x * 0.5 - label_width * 0.5, 52), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		Color.WHITE)


# Marke der eingestellten Peilung (Raute) oder ein Pfeil am Rand, in welche Richtung man sich drehen muss.
func _draw_bearing(bearing: int, pixels_per_degree: float, color: Color) -> void:
	if bearing < 0:
		return
	var difference: float = wrapf(bearing - heading, -180.0, 180.0)
	if absf(difference) <= VISIBLE_DEGREES * 0.5:
		var x: float = size.x * 0.5 + difference * pixels_per_degree
		draw_line(Vector2(x, 2), Vector2(x, 32), color, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 8, 10), Vector2(x, 20), Vector2(x - 8, 10)]),
			color)
	else:
		var x: float = size.x - 10.0 if difference > 0.0 else 10.0
		var tip: float = 8.0 if difference > 0.0 else -8.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - tip, 7), Vector2(x + tip, 17), Vector2(x - tip, 27)]),
			color)
