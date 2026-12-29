# Wegzeiger: «240 m ▼» über den Zielen laufender Aufgaben und über dem nächsten Dorf (Taste N).
#
# Sie werden als flache Schrift auf den Bildschirm gezeichnet statt als Schild in der Welt. So bleiben sie auch beim Rennen scharf:
# Schrift in der Welt verwischt, weil die Kantenglättung mehrere Bilder mischt. Darum steht der Zeiger auch auf ganzen Bildpunkten, und
# die Zahl springt in Schritten und nur alle paar Zehntelsekunden (data/map/minimap.tres, «Wegzeiger»).
#
# Was ein Ziel ist, entscheiden QuestMarkers und VillageGuide. Wird vom HUD im Code erzeugt.
class_name WaypointLayer
extends Control

const GROUP: StringName = &"waypoint_layer"
const CONFIG: MinimapConfig = preload("res://data/map/minimap.tres")
const EDGE: Color = Color(0.1, 0.07, 0.04)
const FONT_SIZE: float = 21.0
## Luft zwischen dem Pfeil und dem Namen einer Figur darunter.
const NAME_GAP: float = 4.0
const ARROW: Vector2 = Vector2(9, 12)  # halbe Breite und Höhe


## Ein Zeiger: ein Ort in der Welt mit Farbe und (wenn es etwas zu sagen gibt) einem Namen.
class Pointer:
	extends RefCounted
	var place: Vector3
	var color: Color
	var title: String = ""
	## Angezeigte Entfernung («» = man steht schon davor).
	var distance: String = ""
	## Steht über dem Ziel schon ein Text (Name einer Figur)? Dann zeigt der Pfeil von oben auf ihn.
	var above: FigureText = null


var _shown: Array[Pointer] = []
var _timer: float = 0.0
# Entfernung je Ziel, wie sie gerade dasteht. Sie wird seltener nachgeführt als der Ort.
var _distances: Dictionary[String, String] = {}


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Die Zeiger des letzten Bildes (für Tests).
func pointers() -> Array[Pointer]:
	return _shown


## Entfernung als Text: nah auf den Meter, weiter weg in groben Schritten. So flackert die Zahl beim Rennen nicht.
static func distance_text(meters: float) -> String:
	if meters < CONFIG.pointer_hide_distance:
		return ""
	if meters < 20.0:
		return TranslationServer.translate("%d m") % roundi(meters)
	if meters < 1000.0:
		var step: int = 5 if meters < 200.0 else 10
		return TranslationServer.translate("%d m") % (roundi(meters / step) * step)
	return TranslationServer.translate("%.1f km") % (meters / 1000.0)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = CONFIG.pointer_seconds
		_distances.clear()
	_shown = _collect()
	queue_redraw()


func _collect() -> Array[Pointer]:
	var result: Array[Pointer] = []
	var player: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if player == null:
		return result
	var markers: QuestMarkers = get_tree().get_first_node_in_group(QuestMarkers.GROUP) as QuestMarkers
	if markers != null:
		for target: Node3D in markers.pointer_targets():
			var pointer: Pointer = _pointer(markers.place_above(target), QuestMarkers.TARGET_COLOR)
			pointer.distance = _distance_to(str(target.get_instance_id()), player.global_position.distance_to(target.global_position))
			pointer.above = FigureText.of(target)
			result.append(pointer)
	var guide: VillageGuide = VillageGuide.of(self)
	if guide != null and guide.village != null and guide.distance() >= 0.0:
		var pointer: Pointer = _pointer(guide.sign_place(), VillageGuide.COLOR)
		pointer.title = guide.village.label()
		pointer.distance = _distance_to(guide.village.id, guide.distance())
		result.append(pointer)
	return result


static func _pointer(place: Vector3, color: Color) -> Pointer:
	var pointer := Pointer.new()
	pointer.place = place
	pointer.color = color
	return pointer


func _distance_to(key: String, meters: float) -> String:
	if not _distances.has(key):
		_distances[key] = distance_text(meters)
	return _distances[key]


func _draw() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for pointer: Pointer in _shown:
		if camera.is_position_behind(pointer.place):
			continue
		var tip: Vector2 = camera.unproject_position(pointer.place).round()
		if is_instance_valid(pointer.above) and pointer.above.opacity > 0.0:
			tip.y = minf(tip.y, roundf(camera.unproject_position(pointer.above.place()).y - pointer.above.height - NAME_GAP))
		if get_rect().grow(40.0).has_point(tip):
			_draw_pointer(tip, pointer)


# Die Spitze zeigt auf das Ziel, darüber stehen von unten nach oben Entfernung und Name.
func _draw_pointer(tip: Vector2, pointer: Pointer) -> void:
	var scale_factor: float = Accessibility.text_size
	var size_now: int = roundi(FONT_SIZE * scale_factor)
	var arrow: Vector2 = (ARROW * scale_factor).round()
	draw_colored_polygon(_arrow(tip, arrow + Vector2(3, 3)), EDGE)
	draw_colored_polygon(_arrow(tip + Vector2(0, -1), arrow), pointer.color)
	var font: Font = get_theme_default_font()
	var line: float = tip.y - arrow.y - 7.0
	for text: String in [pointer.distance, pointer.title]:
		if text.is_empty():
			continue
		var place := Vector2(roundf(tip.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x * 0.5), line)
		draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now, 7, EDGE)
		draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now, pointer.color)
		line -= size_now + 2.0


static func _arrow(tip: Vector2, reach: Vector2) -> PackedVector2Array:
	return PackedVector2Array([tip, tip + Vector2(-reach.x, -reach.y), tip + Vector2(reach.x, -reach.y)])
