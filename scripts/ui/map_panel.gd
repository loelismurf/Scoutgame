# Karte (Taste M): Wanderkarte mit Raster, Massstab, Nordpfeil, Höhenlinien, Ortsnamen, eigener Position, den Figuren (wo sie gerade
# sind), den Zielen laufender Aufgaben und den Orten der endlosen Geschichte. Die gemalten Markierungen liegen in assets/icons/map/.
#
# Gezeigt wird nur, was man selbst oder der Verein entdeckt hat, der Rest liegt im Nebel (E-127). Ausnahme: Sucht eine Aufgabe eine Stelle
# auf der Karte (MapObjective), liegt das ganze Tannental offen da. Ziele von Aufgaben stehen auch über dem Nebel.
#
# Verschieben mit gedrückter linker Maustaste, zoomen mit dem Mausrad oder mit Bild hoch / Bild runter. Solange die Karte offen ist, kann
# man weitergehen, schwimmen, reiten und paddeln (lets_walk). Nahe Ansicht: data/map/tannental_map.tres, Übersicht: world_map.tres,
# Grössen und Nebel: map_view.tres. Das Bild zeichnen MapTiles und FogLayer.
class_name MapPanel
extends MenuPanel

enum View { VALLEY, NEAR, LAND }

const CONFIG: MapViewConfig = preload("res://data/map/map_view.tres")
## So gross ist die Karte höchstens und mindestens (Punkte); dazwischen richtet sie sich nach der Fensterhöhe.
const MAX_SIZE: float = 600.0
const MIN_SIZE: float = 300.0
const TARGET_ICON: Texture2D = preload("res://assets/icons/map/ziel.svg")
const SITE_ICON: Texture2D = preload("res://assets/icons/map/fundort.svg")
const REGION_FONT_SIZE: int = 24
const REGION_COLOR := Color(0.3, 0.24, 0.16, 0.75)
const PLACE_ICON_SIZE: float = 22.0
const MARK_SIZE: float = 30.0
const INK_COLOR: Color = Color(0.15, 0.12, 0.1)
const GRID_COLOR: Color = Color(0.2, 0.25, 0.45)
## Weiter bewegt = verschoben, sonst war es ein Klick (Bildpunkte).
const DRAG_START: float = 5.0
const ZOOM_BUTTON_WIDTH: float = 64.0
## Breite der Knöpfe links neben der Karte (nur mit Touch).
const BUTTONS_WIDTH: float = 150.0

var _map_size: float = MAX_SIZE
var _frame: Control
var _canvas: Control
var _status: Label
var _view_buttons: Dictionary[View, Button] = {}
var _guide_button: Button
# Zuletzt angeklickte Stelle (Szene, x und z), solange eine Aufgabe eine Stelle auf der Karte sucht (MapObjective).
var _clicked: Vector2 = Vector2.INF
# Diese Aufgabe steht über der Karte, nach einem Fehlgriff mit einem Hinweis.
var _task_label: Label
# Ausschnitt: Mitte (Szene, x und z) und Breite in Metern.
var _center: Vector2 = Vector2.ZERO
var _meters: float = 800.0
# Bleibt die Figur in der Mitte?
var _follows: bool = false
var _view: View = View.VALLEY
var _was_opened: bool = false
var _tiles: MapTiles = MapTiles.new()
var _fog: FogLayer = FogLayer.new()
var _missing: int = -1
# Wo die linke Maustaste gedrückt wurde (INF = nicht gedrückt), und ob daraus ein Verschieben wurde.
var _press: Vector2 = Vector2.INF
var _is_dragging: bool = false
# Finger auf der Karte: Nummer → Ort. Zwei Finger zoomen.
var _fingers: Dictionary[int, Vector2] = {}
var _zoom_buttons: Array[Button] = []
# Knöpfe der Ansichten und die Zeile mit der Karte. Mit Touch stehen die Knöpfe links neben der Karte, damit sie höher wird.
var _row: HFlowContainer
var _map_row: HBoxContainer


func _ready() -> void:
	lets_walk = true
	WorldPosition.follow(self)
	panel_width = 590.0
	super._ready()
	set_title("Karte")
	_row = HFlowContainer.new()
	var row: HFlowContainer = _row
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	add_content(row)
	_add_view_button(row, "Tannental", View.VALLEY)
	_add_view_button(row, "Umgebung", View.NEAR)
	_add_view_button(row, "Ganzes Land", View.LAND)
	_guide_button = _add_button(row, "Nächstes Dorf")
	_guide_button.tooltip_text = "Nächstes Dorf zeigen"
	_guide_button.pressed.connect(func() -> void: VillageGuide.of(self).toggle())
	for step: int in [-1, 1]:  # nur mit Touch zu sehen; mit der Maus zoomt das Mausrad
		var zoom_button: Button = _add_button(row, "+" if step < 0 else "−")
		zoom_button.name = "ZoomIn" if step < 0 else "ZoomOut"
		zoom_button.toggle_mode = false
		zoom_button.custom_minimum_size.x = ZOOM_BUTTON_WIDTH
		zoom_button.pressed.connect(change_zoom.bind(step))
		_zoom_buttons.append(zoom_button)
	_task_label = make_label("", 16)
	add_content(_task_label)
	_frame = Control.new()
	_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_frame.custom_minimum_size = Vector2(MAX_SIZE, MAX_SIZE)
	_map_row = HBoxContainer.new()
	_map_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_map_row.add_theme_constant_override("separation", 12)
	add_content(_map_row)
	_map_row.add_child(_frame)
	_canvas = Control.new()
	_canvas.name = "Kartenbild"
	_canvas.clip_contents = true
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_canvas.gui_input.connect(_on_map_input)
	_canvas.draw.connect(_draw_map)
	_frame.add_child(_canvas)
	_status = make_label("Die Karte wird gezeichnet …", 15)
	_status.mouse_filter = Control.MOUSE_FILTER_STOP
	add_content(_status)
	_content.minimum_size_changed.connect(_fit_map)
	get_viewport().size_changed.connect(_fit_map)
	_fit_map()


# Die Szene rückt nach (WorldPosition.follow): Auf der Karte bleibt alles am gleichen Ort.
func shift_by(by: Vector3) -> void:
	_center = WorldPosition.flat_shifted(_center, by)
	_clicked = WorldPosition.flat_shifted(_clicked, by)


# Macht die Karte so gross, dass sie samt Knöpfen und Texten ohne Rollen ins Fenster passt.
func _fit_map() -> void:
	var others: float = _content.get_combined_minimum_size().y - _frame.custom_minimum_size.y
	_map_size = clampf(floorf(get_viewport_rect().size.y - screen_margin() - others), MIN_SIZE, MAX_SIZE)
	_frame.custom_minimum_size = Vector2(_map_size, _map_size)
	_canvas.queue_redraw()


func _add_view_button(row: Container, text: String, view: View) -> void:
	_view_buttons[view] = _add_button(row, text)
	_view_buttons[view].pressed.connect(show_view.bind(view))


# Knöpfe nehmen keinen Fokus: Sonst drückte die Leertaste beim Gehen (springen) auch den Knopf.
func _add_button(row: Container, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	row.add_child(button)
	return button


# --------------------------------------------------------------------------------------------
# Ausschnitt
# --------------------------------------------------------------------------------------------

## Springt zu einer der festen Ansichten: das Tannental, die Umgebung der Figur oder das ganze Land rund um sie.
func show_view(view: View) -> void:
	_was_opened = true
	_view = view
	_follows = view != View.VALLEY
	match view:
		View.VALLEY:
			_center = _valley().get_center()
			_meters = _valley().size.x
		View.NEAR:
			_meters = CONFIG.near_meters
		View.LAND:
			_meters = CONFIG.land_meters
	if _follows and _player_place() != Vector2.INF:
		_center = _player_place()
	refresh()


## Näher (−1) oder weiter (+1); was unter «around» liegt (Punkt auf der Karte), bleibt dort.
func change_zoom(step: int, around: Vector2 = Vector2.INF) -> void:
	_zoom_by(pow(CONFIG.zoom_step, step), around)


func _zoom_by(factor: float, around: Vector2) -> void:
	var pivot: Vector2 = Vector2.ONE * _map_size * 0.5 if around == Vector2.INF or _follows else around
	var place: Vector2 = to_world(pivot)
	_meters = clampf(_meters * factor, CONFIG.closest_meters, CONFIG.widest_meters)
	_center += place - to_world(pivot)
	refresh()


## Punkt auf der Karte (Bildpunkte ab links oben) für eine Stelle in der Welt (x, z).
func to_panel(place: Vector2) -> Vector2:
	return (place - _center) * _scale() + Vector2.ONE * _map_size * 0.5


## Stelle in der Welt (x, z) unter einem Punkt der Karte.
func to_world(point: Vector2) -> Vector2:
	return (point - Vector2.ONE * _map_size * 0.5) / _scale() + _center


## Der sichtbare Teil der Welt (x, z in Metern).
func visible_area() -> Rect2:
	return Rect2(_center - Vector2.ONE * _meters * 0.5, Vector2.ONE * _meters)


# Bildpunkte pro Meter.
func _scale() -> float:
	return _map_size / _meters


# 0 = nahe Ansicht, 1 = Übersicht.
func _level() -> int:
	return 1 if _meters >= CONFIG.overview_from_meters else 0


# Namen und Raster der Ansicht, die gerade zu sehen ist.
func _map() -> MapData:
	return GameData.world_map if _level() == 1 else GameData.map


func _player_place() -> Vector2:
	var player: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if player == null or StoryInstances.is_instance_position(player.global_position):
		return Vector2.INF
	return Vector2(player.global_position.x, player.global_position.z)


# --------------------------------------------------------------------------------------------
# Anzeige
# --------------------------------------------------------------------------------------------

func refresh() -> void:
	if not _was_opened:  # zum ersten Mal: das Tal, wenn man darin steht, sonst die Umgebung
		var is_away: bool = _player_place() != Vector2.INF and not _valley().has_point(_player_place())
		show_view(View.NEAR if is_away else View.VALLEY)
		return
	_arrange_buttons()
	var goal: MapObjective = find_map_objective()
	_task_label.visible = goal != null
	if goal == null:
		_clicked = Vector2.INF
	else:
		_task_label.text = tr(goal.description)
		if _clicked != Vector2.INF:
			_task_label.text = tr("Noch nicht ganz: Such weiter %s.") % goal.direction_from(_clicked + WorldPosition.origin) + "\n" + _task_label.text
	for view: View in _view_buttons:
		_view_buttons[view].set_pressed_no_signal(view == _view and (_follows or view == View.VALLEY))
	var guide: VillageGuide = VillageGuide.of(self)
	_guide_button.set_pressed_no_signal(guide != null and guide.is_active)
	_missing = -1
	_canvas.queue_redraw()


func _arrange_buttons() -> void:
	for button: Button in _zoom_buttons:
		button.visible = InputMode.is_touch
	_status.tooltip_text = tr("Weitergehen geht auch mit offener Karte.") if InputMode.is_touch \
		else tr("Weitergehen geht auch mit offener Karte. Rechte Maustaste neben der Karte halten: umsehen.")
	var home: Control = _map_row if InputMode.is_touch else _content
	if _row.get_parent() != home:
		_row.reparent(home, false)
		home.move_child(_row, 0)
	_row.custom_minimum_size.x = BUTTONS_WIDTH if InputMode.is_touch else 0.0


func _show_status() -> void:
	if _world() == null:
		_status.text = "Hier gibt es keine Karte."
	elif _missing > 0:
		_status.text = "Die Karte wird gezeichnet …"
	else:
		var text: String = tr("Raster %d m · Höhenlinien %d m · ziehen: verschieben · zwei Finger: zoomen") if InputMode.is_touch \
			else tr("Raster %d m · Höhenlinien %d m · ziehen: verschieben · Mausrad: zoomen")
		_status.text = text % [_grid_spacing(), _map().contour_interval]


## Die Aufgabe, die gerade eine Stelle auf der Karte sucht (null = keine).
func find_map_objective() -> MapObjective:
	var state: PlayerState = Client.get_state()
	if state != null:
		for quest_id: String in state.quest_log.get_active_ids():
			if state.quest_log.get_current_objective(quest_id) is MapObjective:
				return state.quest_log.get_current_objective(quest_id) as MapObjective
	return null


# Zwei Finger: Die Karte bleibt unter ihnen liegen, sie wird grösser oder kleiner. Meldet, ob gerade zwei Finger darauf sind.
func _pinch(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_fingers[touch.index] = touch.position
		else:
			_fingers.erase(touch.index)
	elif event is InputEventScreenDrag and _fingers.size() == 2 and _fingers.has((event as InputEventScreenDrag).index):
		var before: Array[Vector2] = _fingers.values()
		_fingers[(event as InputEventScreenDrag).index] = (event as InputEventScreenDrag).position
		var after: Array[Vector2] = _fingers.values()
		var place: Vector2 = to_world((before[0] + before[1]) * 0.5)  # diese Stelle wandert mit den Fingern
		_follows = false
		_view = View.NEAR
		_zoom_by(before[0].distance_to(before[1]) / maxf(after[0].distance_to(after[1]), 1.0), Vector2.INF)
		_center += place - to_world((after[0] + after[1]) * 0.5)
	return _fingers.size() > 1


func _on_map_input(event: InputEvent) -> void:
	if _pinch(event):
		_press = Vector2.INF  # aus dem Zoomen wird danach weder ein Verschieben noch ein Tippen
		_canvas.accept_event()
		return
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_press = button.position
			_is_dragging = false
		elif _press != Vector2.INF:
			_press = Vector2.INF
			if not _is_dragging:
				click(to_world(button.position))
	elif button != null and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		change_zoom(-1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1, button.position)
	elif motion != null and _press != Vector2.INF:
		if not _is_dragging and motion.position.distance_to(_press) < DRAG_START:
			return
		if not _is_dragging:
			_is_dragging = true
			_follows = false
			_view = View.NEAR
			refresh()
		_center -= motion.relative / _scale()
		_canvas.queue_redraw()
	else:
		return
	_canvas.accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("minimap_zoom_in"):
		change_zoom(-1)
	elif event.is_action_pressed("minimap_zoom_out"):
		change_zoom(1)
	else:
		return
	get_viewport().set_input_as_handled()


## Auf eine Stelle der Karte klicken (x, z in der Szene; auch für Tests). Ohne passende Aufgabe passiert nichts.
func click(place: Vector2) -> void:
	if find_map_objective() == null:
		return
	_clicked = place
	Client.mark_map(place)
	refresh()


## Ist das Kartenbild im Ausschnitt fertig? (für Tests)
func is_ready() -> bool:
	return _missing == 0


func _process(_delta: float) -> void:
	if not visible:
		return
	if _follows and _player_place() != Vector2.INF:
		_center = _player_place()
	var world: GameWorld = _world()
	if world != null:
		_missing = _tiles.work(world.streamer, visible_area(), _level(), _is_shown)
	_show_status()
	_canvas.queue_redraw()


func _exit_tree() -> void:
	_tiles.finish()


func _world() -> GameWorld:
	var world: GameWorld = GameWorld.of(self)
	return world if world != null and world.streamer.sampler != null else null


# Liegt das Tannental offen da, weil eine Aufgabe eine Stelle darauf sucht?
func _shows_valley() -> bool:
	return find_map_objective() != null


func _valley() -> Rect2:
	return WorldPosition.rect_scene_of(GameData.map.area())


# Ist in diesem Teil der Welt etwas zu sehen?
func _is_shown(rect: Rect2) -> bool:
	return Client.get_explored().knows_any(rect) or (_shows_valley() and _valley().intersects(rect))


## Liegt diese Stelle nicht im Nebel?
func is_known(place: Vector2) -> bool:
	return Client.get_explored().knows(place) or (_shows_valley() and _valley().has_point(place))


# --------------------------------------------------------------------------------------------
# Zeichnen (alles auf _canvas, von unten nach oben)
# --------------------------------------------------------------------------------------------

func _draw_map() -> void:
	var map: MapData = _map()
	var font: Font = get_theme_default_font()
	_canvas.draw_rect(Rect2(Vector2.ZERO, Vector2.ONE * _map_size), MapImage.MEADOW.lerp(CONFIG.fog_color, 0.5))
	for level: int in [1, _level()] if _level() == 0 else [1]:  # solange die feinen Stücke fehlen, stehen die groben da
		_draw_tiles(level)
	_draw_fog()
	_draw_grid(font)
	_draw_labels(map, font)
	if _level() > 0:
		_draw_regions(font)
	if map.show_villages or _level() == 0:
		_draw_villages(font)
	if map.show_npcs:
		_draw_npcs(map, font)
	if map.show_story_sites:
		_draw_story_sites(font)
	if map.show_quest_targets:
		_draw_quest_targets(font)
	_draw_clicked()
	_draw_guide()
	_draw_player()
	_draw_scale_and_north(font)


func _draw_tiles(level: int) -> void:
	var pictures: Dictionary[Vector3i, ImageTexture] = _tiles.pictures_in(visible_area(), level)
	for key: Vector3i in pictures:
		var rect: Rect2 = MapTiles.rect_of(key)
		var from: Vector2 = to_panel(rect.position).round()
		_canvas.draw_texture_rect(pictures[key], Rect2(from, to_panel(rect.end).round() - from), false)


# Rund um das offene Tannental liegt der Nebel in vier Streifen, sonst überall.
func _draw_fog() -> void:
	var area: Rect2 = visible_area()
	var parts: Array[Rect2] = [area]
	if _shows_valley() and _valley().intersects(area):
		var hole: Rect2 = _valley().intersection(area)
		parts = [Rect2(area.position, Vector2(area.size.x, hole.position.y - area.position.y)),
			Rect2(Vector2(area.position.x, hole.end.y), Vector2(area.size.x, area.end.y - hole.end.y)),
			Rect2(Vector2(area.position.x, hole.position.y), Vector2(hole.position.x - area.position.x, hole.size.y)),
			Rect2(Vector2(hole.end.x, hole.position.y), Vector2(area.end.x - hole.end.x, hole.size.y))]
		for part: Rect2 in parts:
			if part.has_area():
				_canvas.draw_rect(Rect2(to_panel(part.position), part.size * _scale()), CONFIG.fog_color)
		return
	_fog.draw(_canvas, Client.get_explored(), area, _scale(), Vector2.ZERO, CONFIG.fog_color)


# Rasterweite: im Tal die Planquadrate, sonst so weit, dass die Linien nicht zu eng stehen.
func _grid_spacing() -> float:
	for spacing: float in [GameData.map.grid_spacing, 500.0, 1000.0]:
		if spacing * _scale() >= 45.0:
			return spacing
	return 2000.0


# Im Tannental heissen die Planquadrate A1 bis H8 (Buchstaben von West nach Ost, Zahlen von Nord nach Süd).
func _draw_grid(font: Font) -> void:
	var spacing: float = _grid_spacing()
	var area: Rect2 = visible_area()
	var origin: Vector2 = WorldPosition.origin  # die Linien zählen ab der Mitte des Tannentals
	for column: int in range(ceili((area.position.x + origin.x) / spacing), floori((area.end.x + origin.x) / spacing) + 1):
		var x: float = roundf(to_panel(Vector2(column * spacing - origin.x, 0)).x)
		_canvas.draw_line(Vector2(x, 0), Vector2(x, _map_size), Color(GRID_COLOR, 0.35), 1.0)
	for row: int in range(ceili((area.position.y + origin.y) / spacing), floori((area.end.y + origin.y) / spacing) + 1):
		var y: float = roundf(to_panel(Vector2(0, row * spacing - origin.y)).y)
		_canvas.draw_line(Vector2(0, y), Vector2(_map_size, y), Color(GRID_COLOR, 0.35), 1.0)
	var map: MapData = GameData.map
	if spacing != map.grid_spacing:
		return
	for index: int in roundi(_valley().size.x / spacing):
		var middle: Vector2 = to_panel(_valley().position + Vector2.ONE * (index + 0.5) * spacing)
		if middle.x > 0.0 and middle.x < _map_size:
			_draw_text(font, Vector2(middle.x - 5.0, 16.0), char(65 + index), 14, GRID_COLOR)
		if middle.y > 0.0 and middle.y < _map_size:
			_draw_text(font, Vector2(4.0, middle.y + 5.0), str(index + 1), 14, GRID_COLOR)


func _draw_text(font: Font, place: Vector2, text: String, font_size: int, color: Color, outline: int = 4) -> void:
	_canvas.draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color(1, 1, 1, 0.8))
	_canvas.draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw_labels(map: MapData, font: Font) -> void:
	for place: String in map.labels:
		if not is_known(map.label_place(place)):
			continue
		var point: Vector2 = to_panel(map.label_place(place))
		var width: float = font.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_draw_text(font, point - Vector2(width * 0.5, 0), place, 15, INK_COLOR)
		if map.label_icons.has(place):
			_draw_mark(map.label_icons[place], point - Vector2(0, 14 + PLACE_ICON_SIZE * 0.5), PLACE_ICON_SIZE)


# Namen der Gegenden, in denen man schon war, gross und blass über dem Land.
func _draw_regions(font: Font) -> void:
	for mark: Dictionary in region_marks():
		var point: Vector2 = to_panel(mark["place"])
		var width: float = font.get_string_size(mark["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, REGION_FONT_SIZE).x
		_draw_text(font, point - Vector2(width * 0.5, 0), mark["label"], REGION_FONT_SIZE, REGION_COLOR, 6)


## Entdeckte Gegenden, deren Mitte im Ausschnitt liegt: je {place (Vector2 in der Szene), label}.
func region_marks() -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var world: GameWorld = _world()
	var state: PlayerState = Client.get_state()
	if world == null or state == null or world.streamer.sampler.planner == null:
		return marks
	var regions: LandRegions = world.streamer.sampler.planner.regions
	for key: String in state.progression.stats:
		var cell: Vector2i = LandRegions.cell_of(key.trim_prefix("discovery:"))
		if cell != LandRegions.NO_CELL:
			var place: Vector2 = regions.middle_of(cell).flat_scene()
			if visible_area().has_point(place):
				marks.append({"place": place, "label": regions.name_of(cell)})
	return marks


# Kreuz an der zuletzt angeklickten Stelle.
func _draw_clicked() -> void:
	if _clicked == Vector2.INF or find_map_objective() == null:
		return
	var point: Vector2 = to_panel(_clicked)
	for arm: Vector2 in [Vector2(7, 7), Vector2(7, -7)]:
		_canvas.draw_line(point - arm, point + arm, Color.WHITE, 6.0, true)
		_canvas.draw_line(point - arm, point + arm, Color(0.75, 0.15, 0.1), 3.0, true)


# Das nächste Dorf (Taste N oder Knopf): Ring darum und eine Linie dorthin.
func _draw_guide() -> void:
	var guide: VillageGuide = VillageGuide.of(self)
	if guide == null or guide.village == null or _player_place() == Vector2.INF:
		return
	var to: Vector2 = to_panel(guide.village.center)
	_canvas.draw_arc(to, 11.0, 0.0, TAU, 28, VillageGuide.COLOR, 3.0, true)
	_canvas.draw_dashed_line(to_panel(_player_place()), to, VillageGuide.COLOR.darkened(0.25), 2.5, 9.0)


# Besuchte Dörfer mit Namen, die anderen als blasser Punkt.
func _draw_villages(font: Font) -> void:
	for mark: Dictionary in village_marks():
		var point: Vector2 = to_panel(Vector2(mark["position"].x, mark["position"].z))
		var known: bool = mark["known"]
		_canvas.draw_circle(point, 4.5 if known else 3.0, Color(0.75, 0.2, 0.12) if known else Color(0.35, 0.28, 0.22, 0.8))
		_canvas.draw_circle(point, 4.5 if known else 3.0, Color.WHITE, false, 1.0)
		if known:
			var width: float = font.get_string_size(mark["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			_draw_text(font, Vector2(clampf(point.x - width * 0.5, 2.0, _map_size - width - 2.0), point.y - 7.0), mark["label"], 12, INK_COLOR)


## Entdeckte Dörfer im Ausschnitt: je {position (Vector3), label (Name), known (true = schon besucht)}.
func village_marks() -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var world: GameWorld = _world()
	var state: PlayerState = Client.get_state()
	if world == null or world.streamer.sampler.planner == null:
		return marks
	for plan: SettlementPlan in world.streamer.sampler.settlements_in(visible_area()):
		var is_visited: bool = state != null and state.progression.get_stat("discovery:" + plan.id()) > 0
		if is_visited or is_known(plan.center):
			marks.append({"position": Vector3(plan.center.x, 0, plan.center.y), "label": plan.name, "known": is_visited})
	return marks


# Zeichnet eine Markierung mit der Mitte an diesem Punkt.
func _draw_mark(icon: Texture2D, middle: Vector2, side: float) -> void:
	_canvas.draw_texture_rect(icon, Rect2(middle - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


func _draw_npcs(map: MapData, font: Font) -> void:
	var color := Color(0.15, 0.35, 0.6)
	# Schon beschriftete Stellen (Ortsnamen, andere Figuren): Der Name kommt rechts, links, darüber oder
	# darunter hin – wo zuerst Platz ist. Ist nirgends Platz (viele Figuren auf einem Fleck), bleibt es beim Punkt.
	var used: Array[Rect2] = []
	for place: String in map.labels:
		var place_width: float = font.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		used.append(Rect2(to_panel(map.label_place(place)) + Vector2(-place_width * 0.5, -13), Vector2(place_width, 16)))
	for npc: Npc in npc_positions():
		var point: Vector2 = to_panel(Vector2(npc.global_position.x, npc.global_position.z))
		_canvas.draw_circle(point, 4.0, color)
		_canvas.draw_circle(point, 4.0, Color.WHITE, false, 1.5)
		var name_text: String = npc.data.display_name
		var text_size: Vector2 = Vector2(font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 13)
		for offset: Vector2 in [Vector2(7, -7), Vector2(-7 - text_size.x, -7), Vector2(-text_size.x * 0.5, -20),
				Vector2(-text_size.x * 0.5, 6), Vector2(7, -20), Vector2(7, 6)]:
			var candidate := Rect2(point + offset, text_size)
			if not used.any(func(rect: Rect2) -> bool: return rect.intersects(candidate)):
				used.append(candidate)
				_draw_text(font, candidate.position + Vector2(0, 11), name_text, 12, color, 3)
				break


## Figuren, die auf der Karte erscheinen: im Ausschnitt und nicht im Nebel.
func npc_positions() -> Array[Npc]:
	var result: Array[Npc] = []
	var area: Rect2 = visible_area()
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		var place := Vector2(npc.global_position.x, npc.global_position.z)
		if npc.is_visible_in_tree() and area.has_point(place) and is_known(place):
			result.append(npc)
	return result


# Ziele ausserhalb des Ausschnitts stehen am Rand.
func _draw_quest_targets(font: Font) -> void:
	var number: int = 0
	for target: Vector3 in quest_targets():
		number += 1
		var point: Vector2 = to_panel(Vector2(target.x, target.z))
		var edge: Vector2 = point.clamp(Vector2(14, 30), Vector2(_map_size - 26, _map_size - 4))
		_draw_mark(TARGET_ICON, edge - Vector2(0, MARK_SIZE * 0.48), MARK_SIZE)  # die Spitze zeigt auf das Ziel
		_draw_text(font, edge + Vector2(12, -14), str(number), 16, Color(0.75, 0.15, 0.1))


## Ziele laufender «Gehe zu»-Aufgaben (Lage der Quest-Orte in der Szene).
## Rätsel-Ziele erst, wenn die Quest-Markierungen sie freigeben (QuestObjective.marker_delay_seconds).
func quest_targets() -> Array[Vector3]:
	var targets: Array[Vector3] = []
	var state: PlayerState = Client.get_state()
	if state == null:
		return targets
	var markers: QuestMarkers = get_tree().get_first_node_in_group(QuestMarkers.GROUP) as QuestMarkers
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as GoToObjective
		if objective == null:
			continue
		if markers != null and not markers.is_revealed(quest_id, state.quest_log.get_step(quest_id), objective):
			continue
		for location: QuestLocation in get_tree().get_nodes_in_group(QuestLocation.GROUP):
			if location.location_id == objective.location_id:
				targets.append(location.global_position)
	return targets


# Jeder Ort mit der Markierung «Fundort» und seinem Namen (unentdeckt: «?», und nur, wo kein Nebel mehr liegt).
func _draw_story_sites(font: Font) -> void:
	for mark: Dictionary in story_site_marks():
		var place := Vector2(mark["position"].x, mark["position"].z)
		if not mark["known"] and not is_known(place):
			continue
		var foot: Vector2 = to_panel(place)
		_draw_mark(SITE_ICON, foot, MARK_SIZE * 0.85)
		var text: String = mark["label"] if mark["known"] else "?"
		var font_size: int = 14 if mark["known"] else 17
		# Name rechts von der Markierung – oder links, wenn er sonst über den Kartenrand hinausragt.
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var start := foot + Vector2(14, 5)
		if start.x + width > _map_size:
			start.x = foot.x - 14 - width
		_draw_text(font, start, text, font_size, INK_COLOR)


## Orte der endlosen Geschichte, die für den eigenen Spieler in der Welt stehen (für Karte und Tests):
## je {id, position (Vector3), label (Name des Ortes), known (true = schon entdeckt bzw. Teil einer
## laufenden Aufgabe; unentdeckte Orte zeigen nur «?», damit das Entdecken spannend bleibt)}.
func story_site_marks() -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var state: PlayerState = Client.get_state()
	var weaver: StoryWeaver = GameData.story_weaver
	if state == null or weaver == null:
		return marks
	for quest_id: String in EndlessStory.open_sites(state):
		var plan: Dictionary = weaver.describe(quest_id)
		if plan.is_empty():
			continue
		var place: Vector2 = StorySites.place_of(get_tree(), plan["position"])
		marks.append({"id": quest_id, "position": Vector3(place.x, 0, place.y),
			"label": String(plan["values"]["Ort"]), "known": state.quest_log.is_active(quest_id)})
	return marks


func _draw_player() -> void:
	if _player_place() == Vector2.INF:
		return
	var point: Vector2 = to_panel(_player_place())
	var camera: Camera3D = get_viewport().get_camera_3d()
	var heading: float = deg_to_rad(MapImage.heading_of(-camera.global_basis.z)) if camera != null else 0.0
	var tip := Vector2(0, -14).rotated(heading)
	var left := Vector2(-8, 9).rotated(heading)
	var right := Vector2(8, 9).rotated(heading)
	_canvas.draw_colored_polygon(PackedVector2Array([point + tip, point + left, point + right]), Color(0.9, 0.2, 0.15))
	_canvas.draw_polyline(PackedVector2Array([point + tip, point + left, point + right, point + tip]), Color.WHITE, 2.0, true)


func _draw_scale_and_north(font: Font) -> void:
	var meters: float = _grid_spacing()
	var length: float = meters * _scale()
	var origin := Vector2(_map_size - length - 16.0, _map_size - 18.0)
	_canvas.draw_rect(Rect2(origin, Vector2(length, 6)), INK_COLOR)
	_canvas.draw_rect(Rect2(origin, Vector2(length * 0.5, 6)), Color.WHITE)
	_draw_text(font, origin + Vector2(0, -6), "0 – %d m" % meters, 13, INK_COLOR)
	var north := Vector2(_map_size - 30, 44)
	_canvas.draw_colored_polygon(PackedVector2Array([north + Vector2(0, -22), north + Vector2(-9, 6), north + Vector2(9, 6)]), INK_COLOR)
	_draw_text(font, north + Vector2(-6, 26), "N", 18, INK_COLOR)
