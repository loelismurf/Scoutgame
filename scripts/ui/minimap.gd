# Minikarte unten rechts, mit Touch oben rechts (Hud): rund, Norden ist immer oben, der Pfeil in der Mitte zeigt die Blickrichtung.
# Zoomen mit Bild hoch / Bild runter oder den Knöpfen + und −. Taste N oder der Dorf-Knopf zeigt das nächste Dorf
# (VillageGuide). Taste H blendet sie aus und ein. Ist der Mauszeiger frei (Umsehen mit V), öffnet ein Klick die grosse
# Karte, und das Mausrad zoomt. Aufgabenziele und das nächste Dorf stehen als Pfeil am Rand, solange sie ausserhalb liegen.
#
# Das Kartenbild zeichnet MapImage im Hintergrund aus dem Gelände, immer nur für die Umgebung der Figur.
# Neu gezeichnet wird nur, wenn sich die Figur auf der Karte sichtbar bewegt hat, sonst fünfmal pro Sekunde. Der Pfeil dreht sich als
# eigener Knoten in jedem Bild mit (E-123).
# Einstellungen: data/map/minimap.tres. Wird vom HUD im Code erzeugt. Liest nur – ändert nichts.
class_name Minimap
extends Control

## Klick auf die Karte: Das HUD öffnet die grosse Karte.
signal map_requested

const CONFIG: MinimapConfig = preload("res://data/map/minimap.tres")
const TARGET_ICON: Texture2D = preload("res://assets/icons/map/ziel.svg")
const FRAME_COLOR: Color = Color(0.93, 0.88, 0.76)
const FRAME_EDGE: Color = Color(0.3, 0.2, 0.12)
const INK: Color = Color(0.15, 0.12, 0.1)
const TARGET_COLOR: Color = Color(0.16, 0.45, 0.75)
const PLAYER_COLOR: Color = Color(0.9, 0.2, 0.15)
const NPC_COLOR: Color = Color(0.15, 0.35, 0.6)
const FRIEND_COLOR: Color = Color(0.2, 0.6, 0.25)
const EDGE_POINTS: int = 64
const RIM: float = 9.0
const TEXT_HEIGHT: float = 22.0
## Erst nach so vielen Bildern werden Dörfer in der Nähe neu geholt.
const VILLAGE_SECONDS: float = 1.0
## So oft werden Leute, Ziele und Text neu gezeichnet, auch wenn die Figur steht (Sekunden).
const REDRAW_SECONDS: float = 0.2
## Hat sich die Figur auf der Karte so weit bewegt (Pixel), wird sofort neu gezeichnet.
const REDRAW_PIXELS: float = 0.25

## Zoomstufe (Nummer in MinimapConfig.radii).
var zoom: int = CONFIG.start_zoom

var _picture: ImageTexture
var _picture_area: Rect2
var _task_id: int = -1
var _task_area: Rect2
var _task_radius: float = 0.0
var _picture_radius: float = 0.0
var _image: Image
var _menu_open: bool = false
var _is_building: bool = false
var _villages: Array[VillageGuide.Village] = []
var _village_timer: float = 0.0
var _village_button: Button
var _arrow: Node2D
var _redraw_timer: float = 0.0
var _drawn_at: Vector2 = Vector2.INF
# Nebel über dem Unentdeckten: Bild, sein Ausschnitt in der Welt und der Stand von ExploredMap, aus dem es entstand.
var _fog: ImageTexture
var _fog_area: Rect2
var _fog_state: Array = []


func _ready() -> void:
	var total := Vector2(CONFIG.size, CONFIG.size + TEXT_HEIGHT)
	custom_minimum_size = total
	size = total
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Karte öffnen"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_arrow = Node2D.new()
	_arrow.position = Vector2.ONE * CONFIG.size * 0.5
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)
	_add_button("+", Vector2(-20, CONFIG.size - 62), "Näher", change_zoom.bind(-1))
	_add_button("−", Vector2(-20, CONFIG.size - 32), "Weiter", change_zoom.bind(1))
	_village_button = _add_button("⌂", Vector2(-20, 6), "Nächstes Dorf zeigen", func() -> void: VillageGuide.of(self).toggle())
	_village_button.toggle_mode = true
	_add_button("×", Vector2(CONFIG.size - 24, 0), "Minikarte ausblenden", Graphics.set_show_minimap.bind(false))
	WorldPosition.follow(self)
	Events.menu_toggled.connect(func(is_open: bool) -> void: _menu_open = is_open)
	Events.map_toggled.connect(func(is_open: bool) -> void: _menu_open = is_open)
	Events.build_mode_changed.connect(func(is_active: bool) -> void: _is_building = is_active)


## Verkleinert die Karte von der rechten oberen Ecke aus (Touch). Die kleinen Knöpfe am Rand trifft ein Finger dann nicht mehr,
## darum fehlen sie; Antippen öffnet die grosse Karte. 1 = normale Grösse mit Knöpfen.
func set_compact(factor: float) -> void:
	pivot_offset = Vector2(size.x, 0.0)
	scale = Vector2.ONE * factor
	for button: Button in find_children("*", "Button", false, false):
		button.visible = is_equal_approx(factor, 1.0)


# Die Szene rückt nach (WorldPosition.follow): Das Bild bleibt, nur seine Lage ändert sich.
func shift_by(by: Vector3) -> void:
	var way := Vector2(by.x, by.z)
	_picture_area.position += way
	_task_area.position += way
	_drawn_at = WorldPosition.flat_shifted(_drawn_at, by)
	for village: VillageGuide.Village in _villages:
		village.center += way
	queue_redraw()


func _add_button(text: String, place: Vector2, hint: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = hint
	button.position = place
	button.custom_minimum_size = Vector2(28, 28)
	button.size = Vector2(28, 28)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = VillageGuide.COLOR if state.ends_with("pressed") else (Color.WHITE if state == "hover" else FRAME_COLOR)
		style.set_corner_radius_all(14)
		style.set_border_width_all(2)
		style.border_color = FRAME_EDGE
		button.add_theme_stylebox_override(state, style)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color, INK)
	button.pressed.connect(action)
	add_child(button)
	return button


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	match click.button_index:
		MOUSE_BUTTON_LEFT:
			map_requested.emit()
		MOUSE_BUTTON_WHEEL_UP:
			change_zoom(-1)
		MOUSE_BUTTON_WHEEL_DOWN:
			change_zoom(1)
		_:
			return
	accept_event()


# Nur der runde Teil reagiert auf die Maus.
func _has_point(point: Vector2) -> bool:
	return point.distance_to(Vector2.ONE * CONFIG.size * 0.5) <= CONFIG.size * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Beim Bauen wechseln Bild hoch / Bild runter das Geschoss (HomePlacer). Num + / − zoomen weiterhin.
	if _is_building and (event.is_action("build_level_up") or event.is_action("build_level_down")):
		return
	if event.is_action_pressed("minimap_zoom_in"):
		change_zoom(-1)
	elif event.is_action_pressed("minimap_zoom_out"):
		change_zoom(1)
	else:
		return
	get_viewport().set_input_as_handled()


## Näher (−1) oder weiter (+1).
func change_zoom(step: int) -> void:
	zoom = clampi(zoom + step, 0, CONFIG.radii.size() - 1)
	queue_redraw()


## Meter von der Mitte bis zum Rand.
func radius_m() -> float:
	return CONFIG.radii[zoom]


## Ist ein Kartenbild da? (für Tests)
func is_ready() -> bool:
	return _picture != null


func _process(delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	visible = player != null and Graphics.show_minimap and not _menu_open and not StoryInstances.is_instance_position(player.global_position)
	_take_picture()
	if not visible:
		return
	_village_timer -= delta
	var guide: VillageGuide = VillageGuide.of(self)
	if _village_timer <= 0.0 and guide != null:
		_village_timer = VILLAGE_SECONDS
		_villages = guide.villages_near(_flat(player.global_position))
	if guide != null:
		_village_button.set_pressed_no_signal(guide.is_active)
	var here: Vector2 = _flat(player.global_position)
	_order_picture(here)
	var camera: Camera3D = get_viewport().get_camera_3d()
	_arrow.rotation = deg_to_rad(MapImage.heading_of(-camera.global_basis.z)) if camera != null else 0.0
	_redraw_timer -= delta
	if _redraw_timer <= 0.0 or here.distance_to(_drawn_at) * _pixels_per_meter() > REDRAW_PIXELS:
		queue_redraw()


func _exit_tree() -> void:
	if _task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1


# Holt das fertige Bild aus dem Hintergrund.
func _take_picture() -> void:
	if _task_id < 0 or not WorkerThreadPool.is_task_completed(_task_id):
		return
	WorkerThreadPool.wait_for_task_completion(_task_id)
	_task_id = -1
	_picture = ImageTexture.create_from_image(_image)
	_picture_area = _task_area
	_picture_radius = _task_radius
	queue_redraw()


# Bestellt ein neues Bild, wenn die Zoomstufe wechselt oder die Figur sich dem Bildrand nähert.
func _order_picture(here: Vector2) -> void:
	if _task_id >= 0:
		return
	var radius: float = radius_m()
	var slack: float = radius * (CONFIG.margin - 1.0) * 0.7
	if _picture != null and is_equal_approx(_picture_radius, radius) and here.distance_to(_picture_area.get_center()) < slack:
		return
	var world: GameWorld = GameWorld.of(self)
	if world == null or world.streamer.sampler == null:
		return
	var map := MapData.new()
	var half := Vector2.ONE * radius * CONFIG.margin
	map.area_min = here - half
	map.area_max = here + half
	map.resolution = CONFIG.resolution
	map.contour_interval = CONFIG.contour_interval * (2.5 if radius > 300.0 else 1.0)
	_task_area = Rect2(map.area_min, half * 2.0)
	_task_radius = radius
	var sampler: TerrainSampler = world.streamer.sampler.for_thread()
	_task_id = WorkerThreadPool.add_task(func() -> void: _image = MapImage.build(sampler, map), false, "Minikarte")


func _draw() -> void:
	var player: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if player == null:
		return
	var here: Vector2 = _flat(player.global_position)
	_drawn_at = here
	_redraw_timer = REDRAW_SECONDS
	var middle := Vector2.ONE * CONFIG.size * 0.5
	draw_circle(middle + Vector2(0, 2), CONFIG.size * 0.5, Color(0, 0, 0, 0.35))
	draw_circle(middle, CONFIG.size * 0.5, FRAME_EDGE)
	draw_circle(middle, CONFIG.size * 0.5 - 2.0, FRAME_COLOR)
	_draw_picture(middle, here)
	draw_arc(middle, CONFIG.size * 0.5 - RIM, 0.0, TAU, EDGE_POINTS, FRAME_EDGE, 1.5, true)
	for village: VillageGuide.Village in _villages:
		_draw_village(middle, here, village)
	_draw_people(middle, here)
	_draw_targets(middle, here)
	_draw_guide(middle, here)
	_draw_text(middle)


func _draw_picture(middle: Vector2, here: Vector2) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var inner: float = CONFIG.size * 0.5 - RIM
	for i: int in EDGE_POINTS:
		var out: Vector2 = Vector2.from_angle(TAU * i / EDGE_POINTS)
		points.append(middle + out * inner)
		if _picture != null:
			uvs.append(((here + out * radius_m() - _picture_area.position) / _picture_area.size).clamp(Vector2.ZERO, Vector2.ONE))
	if _picture == null:
		draw_colored_polygon(points, MapImage.MEADOW)
		return
	draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, _picture)
	_update_fog()
	for i: int in EDGE_POINTS:
		uvs[i] = (here + Vector2.from_angle(TAU * i / EDGE_POINTS) * radius_m() - _fog_area.position) / _fog_area.size
	draw_polygon(points, PackedColorArray([ExplorationService.CONFIG.fog_color]), uvs, _fog)


# Ein Bildpunkt pro Feld, nur neu, wenn etwas entdeckt wurde oder das Kartenbild gewechselt hat.
func _update_fog() -> void:
	var explored: ExploredMap = Client.get_explored()
	var state: Array = [explored, explored.version, _picture_area]
	if state == _fog_state:
		return
	_fog_state = state
	var from: Vector2i = ExploredMap.cell_of(_picture_area.position) - Vector2i.ONE
	var size_in_cells: Vector2i = ExploredMap.cell_of(_picture_area.end) + Vector2i.ONE * 2 - from
	_fog_area = ExploredMap.rect_of(from, size_in_cells)
	_fog = ImageTexture.create_from_image(explored.fog_image(from, size_in_cells))


## Punkt auf der Minikarte für einen Ort in der Welt, und ob er im Kreis liegt.
func to_minimap(place: Vector2, here: Vector2) -> Vector2:
	return Vector2.ONE * CONFIG.size * 0.5 + (place - here) * _pixels_per_meter()


func _pixels_per_meter() -> float:
	return (CONFIG.size * 0.5 - RIM) / radius_m()


func _is_inside(place: Vector2, here: Vector2) -> bool:
	return place.distance_to(here) < radius_m() * 0.96


func _draw_village(middle: Vector2, here: Vector2, village: VillageGuide.Village) -> void:
	if not _is_inside(village.center, here) or not (village.is_known or Client.get_explored().knows(village.center)):
		return
	var point: Vector2 = to_minimap(village.center, here)
	draw_rect(Rect2(point - Vector2(4, 3), Vector2(8, 6)), Color(0.75, 0.2, 0.12) if village.is_known else Color(0.4, 0.33, 0.27))
	draw_colored_polygon(PackedVector2Array([point + Vector2(-6, -3), point + Vector2(0, -8), point + Vector2(6, -3)]), INK)
	if village.is_known:
		var font: Font = get_theme_default_font()
		var width: float = font.get_string_size(village.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var place := Vector2(clampf(point.x - width * 0.5, middle.x - 80.0, middle.x + 80.0 - width), point.y + 15.0)
		draw_string_outline(font, place, village.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(1, 1, 1, 0.85))
		draw_string(font, place, village.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)


func _draw_people(_middle: Vector2, here: Vector2) -> void:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		_draw_dot(npc, here, NPC_COLOR, 3.0)
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	if sync != null:
		for peer_id: int in sync.get_avatar_ids():
			_draw_dot(sync.get_avatar(peer_id), here, FRIEND_COLOR, 4.5, true)


func _draw_dot(figure: Node3D, here: Vector2, color: Color, dot_size: float, is_friend: bool = false) -> void:
	if figure == null or not figure.is_visible_in_tree():
		return
	var place: Vector2 = _flat(figure.global_position)
	if not is_friend and not Client.get_explored().knows(place):
		return
	if _is_inside(place, here) and is_friend:  # Mitspieler sind Rauten, Leute aus dem Tal Punkte
		var spot: Vector2 = to_minimap(place, here)
		for rim: float in [2.8, 1.0]:
			var reach: float = dot_size + rim
			draw_colored_polygon(PackedVector2Array([spot + Vector2(0, -reach), spot + Vector2(reach, 0), spot + Vector2(0, reach), spot + Vector2(-reach, 0)]),
				Color.WHITE if rim > 2.0 else color)
	elif _is_inside(place, here):
		draw_circle(to_minimap(place, here), dot_size + 1.0, Color.WHITE)
		draw_circle(to_minimap(place, here), dot_size, color)


func _draw_targets(middle: Vector2, here: Vector2) -> void:
	var markers: QuestMarkers = get_tree().get_first_node_in_group(QuestMarkers.GROUP) as QuestMarkers
	if markers == null:
		return
	for target: Node3D in markers.pointer_targets():
		var place: Vector2 = _flat(target.global_position)
		if _is_inside(place, here):
			draw_texture_rect(TARGET_ICON, Rect2(to_minimap(place, here) - Vector2(11, 21), Vector2(22, 22)), false)
		else:
			_draw_rim_arrow(middle, place - here, TARGET_COLOR)
	for npc: Npc in markers.offers():
		var place: Vector2 = _flat(npc.global_position)
		if _is_inside(place, here) and place.distance_to(here) < CONFIG.offer_map_distance:
			var point: Vector2 = to_minimap(place, here) + Vector2(-3, -6)
			draw_string_outline(get_theme_default_font(), point, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, INK)
			draw_string(get_theme_default_font(), point, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, QuestMarkers.OFFER_COLOR)


func _draw_guide(middle: Vector2, here: Vector2) -> void:
	var guide: VillageGuide = VillageGuide.of(self)
	if guide == null or guide.village == null:
		return
	if _is_inside(guide.village.center, here):
		draw_arc(to_minimap(guide.village.center, here) - Vector2(0, 2), 12.0, 0.0, TAU, 24, VillageGuide.COLOR, 3.0, true)
	else:
		_draw_rim_arrow(middle, guide.village.center - here, VillageGuide.COLOR)


func _draw_rim_arrow(middle: Vector2, direction: Vector2, color: Color) -> void:
	var out: Vector2 = direction.normalized()
	var side: Vector2 = out.orthogonal()
	var tip: Vector2 = middle + out * (CONFIG.size * 0.5 + 1.0)
	var points := PackedVector2Array([tip, tip - out * 17.0 + side * 9.0, tip - out * 17.0 - side * 9.0])
	draw_colored_polygon(points, color)
	points.append(tip)
	draw_polyline(points, INK, 1.5, true)


# Zeichnet den Pfeil in seinen eigenen Knoten, einmal, nach Norden. Gedreht wird danach nur der Knoten.
func _draw_arrow() -> void:
	var points := PackedVector2Array([Vector2(0, -10), Vector2(7, 8), Vector2(0, 4), Vector2(-7, 8)])
	_arrow.draw_colored_polygon(points, PLAYER_COLOR)
	points.append(points[0])
	_arrow.draw_polyline(points, Color.WHITE, 1.5, true)


func _draw_text(middle: Vector2) -> void:
	var font: Font = get_theme_default_font()
	draw_circle(Vector2(middle.x, 8), 9.0, FRAME_EDGE)
	draw_string(font, Vector2(middle.x - 5, 13), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	var guide: VillageGuide = VillageGuide.of(self)
	var text: String = guide.describe() if guide != null else ""
	var color: Color = VillageGuide.COLOR
	if text.is_empty():
		text = tr("Umkreis %d m") % roundi(radius_m())
		color = Color(1, 1, 1, 0.85)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var place := Vector2(minf(middle.x - width * 0.5, CONFIG.size - width), CONFIG.size + 17.0)
	draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.7))
	draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)


static func _flat(position: Vector3) -> Vector2:
	return Vector2(position.x, position.z)
