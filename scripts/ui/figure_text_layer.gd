# Zeichnet die Texte über den Figuren (FigureText): Name, Tätigkeit, «!» und Sprechblasen.
#
# Wie die Wegzeiger (WaypointLayer) stehen sie flach auf dem Bildschirm und nicht als Schild in der Welt. Schilder in der Welt flimmern
# und verwischen, weil die Kantenglättung mehrere Bilder mischt. Hier ist jeder Buchstabe scharf und liegt auf ganzen Bildpunkten.
#
# Zu sehen ist ein Text nur in der Nähe (figure_distance) und wenn nichts davor steht. Ob eine Wand im Weg ist, prüft ein Strahl von
# der Kamera zur Figur, reihum ein paar Figuren pro Physik-Schritt.
# Werte: data/balancing/world_text.tres. Wird vom HUD im Code erzeugt; in Filmszenen und auf Fotos ist es mit dem HUD ausgeblendet.
class_name FigureTextLayer
extends Control

const GROUP: StringName = &"figure_text_layer"
const CONFIG: WorldTextConfig = preload("res://data/balancing/world_text.tres")
const EDGE: Color = Color(0.1, 0.07, 0.04)
const NAME_COLOR: Color = Color(1.0, 0.97, 0.88)
const SPEECH_COLOR: Color = Color(1.0, 1.0, 0.95)
const EDGE_SIZE: int = 5
## Physik-Ebene «world»: Häuser, Boden, Bäume.
const WALLS: int = 1
## So viele Physik-Schritte dauert eine Runde, in der alle nahen Figuren einmal geprüft werden.
const ROUND_STEPS: int = 12
## Erst so oft hintereinander verdeckt verschwindet ein Text. Sonst blinkt er beim Vorbeigehen an jedem Pfosten.
const HIDDEN_AFTER: int = 3
## Wer schon zu sehen ist, bleibt es noch so viele Meter weiter. Sonst blinkt der Text, wenn jemand genau an der Grenze steht.
const EDGE_METERS: float = 1.5

# Figuren in Sichtweite, die fernste zuerst (so liegen nahe Texte über fernen).
var _near: Array[FigureText] = []
var _turn: int = 0


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Texte, die gerade zu sehen sind (für Tests).
func shown() -> Array[FigureText]:
	return _near.filter(func(text: Variant) -> bool: return is_instance_valid(text) and (text as FigureText).opacity > 0.0)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	_near.clear()
	if player != null and is_visible_in_tree():
		for text: FigureText in get_tree().get_nodes_in_group(FigureText.GROUP):
			_update(text, player.global_position, delta)
		_near.sort_custom(func(a: FigureText, b: FigureText) -> bool: return a.distance > b.distance)
	queue_redraw()


func _update(text: FigureText, from: Vector3, delta: float) -> void:
	text.distance = from.distance_to(text.global_position)
	if text.is_empty() or not text.is_visible_in_tree():
		text.opacity = 0.0
		text.times_hidden = HIDDEN_AFTER
		return
	var is_near: bool = _is_within(text, CONFIG.figure_distance, text.opacity)
	var shows_activity: bool = not text.activity.is_empty() and _is_within(text, CONFIG.activity_distance, text.activity_opacity)
	if not is_near:
		text.times_hidden = HIDDEN_AFTER  # kommt sie wieder näher, wird zuerst geprüft, ob man sie sieht
	var step: float = delta / CONFIG.fade_seconds
	text.opacity = move_toward(text.opacity, 1.0 if text.times_hidden < HIDDEN_AFTER else 0.0, step)
	text.activity_opacity = move_toward(text.activity_opacity, 1.0 if shows_activity else 0.0, step)
	if is_near or text.opacity > 0.0:
		_near.append(text)


# Was schon zu sehen ist, darf ein wenig weiter weg sein.
static func _is_within(text: FigureText, reach: float, seen: float) -> bool:
	return text.distance <= reach + (EDGE_METERS if seen > 0.0 else 0.0)


func _physics_process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for index: int in ceili(_near.size() / float(ROUND_STEPS)):
		_turn = (_turn + 1) % _near.size()
		var text: Variant = _near[_turn]
		if is_instance_valid(text) and (text as FigureText).is_inside_tree():
			_look_for(text, camera)


func _look_for(text: FigureText, camera: Camera3D) -> void:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, text.global_position, WALLS)
	var blocker: Object = camera.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")
	# Andere Figuren und das eigene Pferd verdecken nichts.
	var is_free: bool = blocker == null or blocker is Npc or text.get_parent().is_ancestor_of(blocker as Node)
	text.times_hidden = 0 if is_free else mini(text.times_hidden + 1, HIDDEN_AFTER)


func _draw() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for text: FigureText in shown():
		if camera.is_position_behind(text.place()):
			continue
		var foot: Vector2 = _on_pixel(camera.unproject_position(text.place()))
		if get_rect().grow(CONFIG.speech_width).has_point(foot):
			_draw_text(text, foot)


# Von unten nach oben: Tätigkeit, Name, dann das Gesagte oder das «!».
func _draw_text(text: FigureText, foot: Vector2) -> void:
	var top: Vector2 = foot
	if text.activity_opacity > 0.0:
		top = _draw_lines(text.activity, top, CONFIG.activity_size, NAME_COLOR, text.opacity * text.activity_opacity)
		top = foot.lerp(top, text.activity_opacity)  # der Name rückt beim Einblenden sanft nach oben
	top = _draw_lines(text.title, top, CONFIG.name_size, NAME_COLOR, text.opacity)
	if not text.speech.is_empty():
		top = _draw_lines(text.speech, top, CONFIG.speech_size, SPEECH_COLOR, text.opacity)
	elif text.has_offer:
		top = _draw_lines(QuestMarkers.OFFER_TEXT, top, CONFIG.offer_size, QuestMarkers.OFFER_COLOR, text.opacity)
	text.height = foot.y - top.y


# Schreibt Text mittig über einen Punkt und gibt den Punkt darüber zurück. Zu lange Zeilen werden umbrochen.
func _draw_lines(words: String, bottom: Vector2, font_size: int, color: Color, opacity: float) -> Vector2:
	if words.is_empty():
		return bottom
	var font: Font = get_theme_default_font()
	var width: float = CONFIG.speech_width
	var tall: float = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, width, font_size).y
	var start: Vector2 = _on_pixel(Vector2(bottom.x - width * 0.5, bottom.y - tall + font.get_ascent(font_size)))
	draw_multiline_string_outline(font, start, words, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, EDGE_SIZE, Color(EDGE, opacity))
	draw_multiline_string(font, start, words, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, Color(color, opacity))
	return bottom - Vector2(0.0, tall)


# Auf den nächsten echten Bildpunkt: Zwischen zwei Bildpunkten sähe die Schrift in jedem Bild etwas anders aus.
func _on_pixel(place: Vector2) -> Vector2:
	var pixels: Vector2 = get_viewport().get_final_transform().get_scale()
	return (place * pixels).round() / pixels
