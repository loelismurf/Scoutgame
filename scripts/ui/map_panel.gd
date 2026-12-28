# Karte (Taste M): Wanderkarte des Tannentals mit Raster (A1 …), Massstab, Nordpfeil, Höhenlinien,
# Ortsnamen, eigener Position, den Figuren (wo sie gerade sind), den Zielen laufender Aufgaben und den Orten
# der endlosen Geschichte. Die gemalten Markierungen liegen in assets/icons/map/. Einstellungen: data/map/tannental_map.tres.
# Oben wählt man zwischen dem Tannental und dem ganzen Land mit seinen Dörfern (data/map/world_map.tres).
# Jedes Bild wird beim ersten Öffnen im Hintergrund gezeichnet (MapImage.build).
class_name MapPanel
extends MenuPanel

## So gross ist die Karte höchstens und mindestens (Punkte); dazwischen richtet sie sich nach der Fensterhöhe.
const MAX_SIZE: float = 600.0
const MIN_SIZE: float = 300.0
const TARGET_ICON: Texture2D = preload("res://assets/icons/map/ziel.svg")
const SITE_ICON: Texture2D = preload("res://assets/icons/map/fundort.svg")
const PLACE_ICON_SIZE: float = 22.0
const MARK_SIZE: float = 30.0
const INK_COLOR: Color = Color(0.15, 0.12, 0.1)

var _map_size: float = MAX_SIZE
var _frame: Control
var _texture_rect: TextureRect
var _overlay: Control
var _status: Label
var _task_id: int = -1
var _drawing: MapData = null  # Karte, deren Bild gerade entsteht
var _image: Image
var _pictures: Dictionary[MapData, Texture2D] = {}
var _shows_all: bool = false
var _valley_button: Button
var _land_button: Button
var _guide_button: Button
# Zuletzt angeklickte Stelle in der Welt, solange eine Aufgabe eine Stelle auf der Karte sucht (MapObjective).
var _clicked: Vector2 = Vector2.INF
# Diese Aufgabe steht über der Karte, nach einem Fehlgriff mit einem Hinweis.
var _task_label: Label


func _ready() -> void:
	panel_width = MAX_SIZE + 48.0
	super._ready()
	set_title("Karte – Tannental")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_content(row)
	_valley_button = _view_button(row, "Tannental", false)
	_land_button = _view_button(row, "Ganzes Land", true)
	_guide_button = Button.new()
	_guide_button.text = "Nächstes Dorf zeigen"
	_guide_button.toggle_mode = true
	_guide_button.pressed.connect(func() -> void: VillageGuide.of(self).toggle())
	row.add_child(_guide_button)
	_task_label = make_label("", 16)
	add_content(_task_label)
	_frame = Control.new()
	_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_frame.custom_minimum_size = Vector2(MAX_SIZE, MAX_SIZE)
	add_content(_frame)
	_texture_rect = TextureRect.new()
	_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texture_rect.gui_input.connect(_on_map_input)
	_frame.add_child(_texture_rect)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_overlay.draw.connect(_draw_overlay)
	_frame.add_child(_overlay)
	_status = make_label("Die Karte wird gezeichnet …", 15)
	add_content(_status)
	_content.minimum_size_changed.connect(_fit_map)
	get_viewport().size_changed.connect(_fit_map)
	_fit_map()


# Macht die Karte so gross, dass sie samt Knöpfen und Texten ohne Rollen ins Fenster passt.
func _fit_map() -> void:
	var others: float = _content.get_combined_minimum_size().y - _frame.custom_minimum_size.y
	_map_size = clampf(floorf(get_viewport_rect().size.y - SCREEN_MARGIN - others), MIN_SIZE, MAX_SIZE)
	_frame.custom_minimum_size = Vector2(_map_size, _map_size)
	_overlay.queue_redraw()


func _view_button(row: Container, text: String, all: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_pressed = all == _shows_all
	button.pressed.connect(show_land.bind(all))
	row.add_child(button)
	return button


## Zeigt das ganze Land (true) oder das Tannental (false).
func show_land(all: bool) -> void:
	_shows_all = all
	_valley_button.set_pressed_no_signal(not all)
	_land_button.set_pressed_no_signal(all)
	set_title("Karte – Ganzes Land" if all else "Karte – Tannental")
	refresh()


# Die Karte, die gerade zu sehen ist.
func _map() -> MapData:
	return GameData.world_map if _shows_all else GameData.map


func refresh() -> void:
	var goal: MapObjective = find_map_objective()
	_task_label.visible = goal != null
	if goal == null:
		_clicked = Vector2.INF
	else:
		_task_label.text = tr(goal.description)
		if _clicked != Vector2.INF:
			_task_label.text = tr("Noch nicht ganz: Such weiter %s.") % goal.direction_from(_clicked) + "\n" + _task_label.text
	_texture_rect.texture = _pictures.get(_map())
	if _texture_rect.texture == null:
		_status.text = "Die Karte wird gezeichnet …"
		if _task_id < 0:
			_start_drawing()
	else:
		_status.text = tr("Raster %d m · Höhenlinien alle %d m · M schliesst die Karte") % [_map().grid_spacing, _map().contour_interval]
	var guide: VillageGuide = VillageGuide.of(self)
	_guide_button.set_pressed_no_signal(guide != null and guide.is_active)
	_overlay.queue_redraw()


## Die Aufgabe, die gerade eine Stelle auf der Karte sucht (null = keine).
func find_map_objective() -> MapObjective:
	var state: PlayerState = Client.get_state()
	if state != null:
		for quest_id: String in state.quest_log.get_active_ids():
			if state.quest_log.get_current_objective(quest_id) is MapObjective:
				return state.quest_log.get_current_objective(quest_id) as MapObjective
	return null


func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and is_ready():
		click(MapImage.from_map(_map(), event.position / _map_size))


## Auf eine Stelle der Karte klicken (Weltposition; auch für Tests). Ohne passende Aufgabe passiert nichts.
func click(place: Vector2) -> void:
	if find_map_objective() == null:
		return
	_clicked = place
	Client.mark_map(place)
	refresh()


## Ist das Kartenbild fertig? (für Tests)
func is_ready() -> bool:
	return _texture_rect.texture != null


func _process(_delta: float) -> void:
	if _task_id >= 0 and WorkerThreadPool.is_task_completed(_task_id):
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
		_pictures[_drawing] = ImageTexture.create_from_image(_image)
		refresh()  # zeigt das Bild – oder beginnt mit dem anderen, falls man inzwischen gewechselt hat
	if visible:
		_overlay.queue_redraw()


func _start_drawing() -> void:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var streamer: WorldStreamer = world.streamer if world != null else null
	if streamer == null or streamer.sampler == null:
		_status.text = "Hier gibt es keine Karte."
		return
	var sampler: TerrainSampler = streamer.sampler.for_thread()
	_drawing = _map()
	_task_id = WorkerThreadPool.add_task(func() -> void: _image = MapImage.build(sampler, _drawing))


func _draw_overlay() -> void:
	var map: MapData = _map()
	var font: Font = get_theme_default_font()
	var area: Vector2 = map.area_max - map.area_min
	var scale: float = _map_size / area.x
	# Raster mit Buchstaben (West → Ost) und Zahlen (Nord → Süd).
	var columns: int = ceili(area.x / map.grid_spacing)
	var rows: int = ceili(area.y / map.grid_spacing)
	for index: int in columns + 1:
		var x: float = index * map.grid_spacing * scale
		_overlay.draw_line(Vector2(x, 0), Vector2(x, _map_size), Color(0.2, 0.25, 0.45, 0.35), 1.0)
	for index: int in rows + 1:
		var y: float = index * map.grid_spacing * scale
		_overlay.draw_line(Vector2(0, y), Vector2(_map_size, y), Color(0.2, 0.25, 0.45, 0.35), 1.0)
	for index: int in columns:
		_overlay.draw_string(font, Vector2((index + 0.5) * map.grid_spacing * scale - 5, 16),
			char(65 + index), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.2, 0.25, 0.45))
	for index: int in rows:
		_overlay.draw_string(font, Vector2(4, (index + 0.5) * map.grid_spacing * scale + 5),
			str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.2, 0.25, 0.45))
	# Ortsnamen
	for place: String in map.labels:
		var point: Vector2 = MapImage.to_map(map, Vector3(map.labels[place].x, 0, map.labels[place].y)) * _map_size
		var width: float = font.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_overlay.draw_string_outline(font, point - Vector2(width * 0.5, 0), place, HORIZONTAL_ALIGNMENT_LEFT,
			-1, 15, 4, Color(1, 1, 1, 0.8))
		_overlay.draw_string(font, point - Vector2(width * 0.5, 0), place, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(0.15, 0.12, 0.1))
		if map.label_icons.has(place):
			_draw_mark(map.label_icons[place], point - Vector2(0, 14 + PLACE_ICON_SIZE * 0.5), PLACE_ICON_SIZE)
	if map.show_villages:
		_draw_villages(map, font)
	if map.show_npcs:
		_draw_npcs(map, font)
	if map.show_story_sites:
		_draw_story_sites(map, font)
	if map.show_quest_targets:
		_draw_quest_targets(map, font)
	_draw_clicked(map)
	_draw_guide(map)
	_draw_player(map)
	_draw_scale_and_north(map, scale, font)


# Kreuz an der zuletzt angeklickten Stelle.
func _draw_clicked(map: MapData) -> void:
	if _clicked == Vector2.INF or find_map_objective() == null:
		return
	var point: Vector2 = MapImage.to_map(map, Vector3(_clicked.x, 0, _clicked.y)) * _map_size
	for arm: Vector2 in [Vector2(7, 7), Vector2(7, -7)]:
		_overlay.draw_line(point - arm, point + arm, Color.WHITE, 6.0, true)
		_overlay.draw_line(point - arm, point + arm, Color(0.75, 0.15, 0.1), 3.0, true)


# Das nächste Dorf (Taste N oder Knopf): Ring darum und eine Linie dorthin.
func _draw_guide(map: MapData) -> void:
	var guide: VillageGuide = VillageGuide.of(self)
	var player: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if guide == null or guide.village == null or player == null:
		return
	var whole := Rect2(0, 0, _map_size, _map_size)
	var from: Vector2 = MapImage.to_map(map, player.global_position) * _map_size
	var to: Vector2 = MapImage.to_map(map, Vector3(guide.village.center.x, 0, guide.village.center.y)) * _map_size
	if not whole.has_point(from):
		return
	if whole.has_point(to):
		_overlay.draw_arc(to, 11.0, 0.0, TAU, 28, VillageGuide.COLOR, 3.0, true)
	else:  # ausserhalb dieser Karte: Linie bis an den Rand
		for step: int in range(100, 0, -1):
			if whole.has_point(from.lerp(to, step / 100.0)):
				to = from.lerp(to, step / 100.0)
				break
	_overlay.draw_dashed_line(from, to, VillageGuide.COLOR.darkened(0.25), 2.5, 9.0)


# Besuchte Dörfer mit Namen, die anderen als blasser Punkt.
func _draw_villages(map: MapData, font: Font) -> void:
	for mark: Dictionary in village_marks():
		var point: Vector2 = MapImage.to_map(map, mark["position"]) * _map_size
		var known: bool = mark["known"]
		_overlay.draw_circle(point, 4.5 if known else 3.0, Color(0.75, 0.2, 0.12) if known else Color(0.35, 0.28, 0.22, 0.8))
		_overlay.draw_circle(point, 4.5 if known else 3.0, Color.WHITE, false, 1.0)
		if known:
			var width: float = font.get_string_size(mark["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var place := Vector2(clampf(point.x - width * 0.5, 2.0, _map_size - width - 2.0), point.y - 7.0)
			_overlay.draw_string_outline(font, place, mark["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(1, 1, 1, 0.8))
			_overlay.draw_string(font, place, mark["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_COLOR)


## Dörfer auf der Karte des Landes: je {position (Vector3), label (Name), known (true = schon besucht)}.
func village_marks() -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var state: PlayerState = Client.get_state()
	if world == null or world.streamer.sampler == null or world.streamer.sampler.planner == null:
		return marks
	var area := Rect2(GameData.world_map.area_min, GameData.world_map.area_max - GameData.world_map.area_min)
	for plan: SettlementPlan in world.streamer.sampler.planner.settlements_in(area):
		marks.append({"position": Vector3(plan.center.x, 0, plan.center.y), "label": plan.name,
			"known": state != null and state.progression.get_stat("discovery:" + plan.id()) > 0})
	return marks


# Zeichnet eine Markierung mit der Mitte an diesem Punkt.
func _draw_mark(icon: Texture2D, middle: Vector2, size: float) -> void:
	_overlay.draw_texture_rect(icon, Rect2(middle - Vector2.ONE * size * 0.5, Vector2.ONE * size), false)


func _draw_npcs(map: MapData, font: Font) -> void:
	var color := Color(0.15, 0.35, 0.6)
	# Schon beschriftete Stellen (Ortsnamen, andere Figuren): Der Name kommt rechts, links, darüber oder
	# darunter hin – wo zuerst Platz ist. Ist nirgends Platz (viele Figuren auf einem Fleck), bleibt es beim Punkt.
	var used: Array[Rect2] = []
	for place: String in map.labels:
		var place_point: Vector2 = MapImage.to_map(map, Vector3(map.labels[place].x, 0, map.labels[place].y)) * _map_size
		var place_width: float = font.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		used.append(Rect2(place_point + Vector2(-place_width * 0.5, -13), Vector2(place_width, 16)))
	for npc: Npc in npc_positions():
		var point: Vector2 = MapImage.to_map(map, npc.global_position) * _map_size
		_overlay.draw_circle(point, 4.0, color)
		_overlay.draw_circle(point, 4.0, Color.WHITE, false, 1.5)
		var name_text: String = npc.data.display_name
		var size: Vector2 = Vector2(font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 13)
		var corner := Vector2.INF
		for offset: Vector2 in [Vector2(7, -7), Vector2(-7 - size.x, -7), Vector2(-size.x * 0.5, -20),
				Vector2(-size.x * 0.5, 6), Vector2(7, -20), Vector2(7, 6)]:
			var candidate := Rect2(point + offset, size)
			if not used.any(func(rect: Rect2) -> bool: return rect.intersects(candidate)):
				corner = candidate.position
				break
		if corner == Vector2.INF:
			continue
		used.append(Rect2(corner, size))
		var baseline: Vector2 = corner + Vector2(0, 11)
		_overlay.draw_string_outline(font, baseline, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3,
			Color(1, 1, 1, 0.8))
		_overlay.draw_string(font, baseline, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)


## Figuren, die auf der Karte erscheinen: sichtbar und innerhalb des Kartenausschnitts.
func npc_positions() -> Array[Npc]:
	var result: Array[Npc] = []
	var map: MapData = _map()
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		var position := Vector2(npc.global_position.x, npc.global_position.z)
		if npc.is_visible_in_tree() and position.x >= map.area_min.x and position.y >= map.area_min.y \
				and position.x <= map.area_max.x and position.y <= map.area_max.y:
			result.append(npc)
	return result


func _draw_quest_targets(map: MapData, font: Font) -> void:
	var number: int = 0
	for target: Vector3 in quest_targets():
		number += 1
		var point: Vector2 = MapImage.to_map(map, target) * _map_size
		_draw_mark(TARGET_ICON, point - Vector2(0, MARK_SIZE * 0.48), MARK_SIZE)  # die Spitze zeigt auf das Ziel
		_overlay.draw_string_outline(font, point + Vector2(12, -14), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(1, 1, 1, 0.8))
		_overlay.draw_string(font, point + Vector2(12, -14), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(0.75, 0.15, 0.1))


## Ziele laufender «Gehe zu»-Aufgaben als Weltpositionen (aus den Quest-Orten in der Welt).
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


# Jeder Ort mit der Markierung «Fundort» und seinem Namen (unentdeckt: «?»).
func _draw_story_sites(map: MapData, font: Font) -> void:
	for mark: Dictionary in story_site_marks():
		var map_point: Vector2 = MapImage.to_map(map, mark["position"]).clamp(Vector2.ZERO, Vector2.ONE)
		var foot: Vector2 = map_point * _map_size
		_draw_mark(SITE_ICON, foot, MARK_SIZE * 0.85)
		var text: String = mark["label"] if mark["known"] else "?"
		var size: int = 14 if mark["known"] else 17
		# Name rechts von der Markierung – oder links, wenn er sonst über den Kartenrand hinausragt.
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var place := foot + Vector2(14, 5)
		if place.x + width > _map_size:
			place.x = foot.x - 14 - width
		_overlay.draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4,
			Color(1, 1, 1, 0.8))
		_overlay.draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK_COLOR)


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
		var position: Vector2 = StorySites.place_of(get_tree(), plan["position"])
		marks.append({"id": quest_id, "position": Vector3(position.x, 0, position.y),
			"label": String(plan["values"]["Ort"]), "known": state.quest_log.is_active(quest_id)})
	return marks


func _draw_player(map: MapData) -> void:
	var player: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	var camera: Camera3D = get_viewport().get_camera_3d()
	if player == null:
		return
	var position: Vector3 = player.global_position
	if StoryInstances.is_instance_position(position):
		return
	var point: Vector2 = MapImage.to_map(map, position) * _map_size
	if not Rect2(0, 0, _map_size, _map_size).has_point(point):
		return  # ausserhalb dieser Karte, siehe «Ganzes Land»
	var heading: float = 0.0
	if camera != null:
		heading = deg_to_rad(MapImage.heading_of(-camera.global_basis.z))
	var tip := Vector2(0, -14).rotated(heading)
	var left := Vector2(-8, 9).rotated(heading)
	var right := Vector2(8, 9).rotated(heading)
	_overlay.draw_colored_polygon(PackedVector2Array([point + tip, point + left, point + right]),
		Color(0.9, 0.2, 0.15))
	_overlay.draw_polyline(PackedVector2Array([point + tip, point + left, point + right, point + tip]),
		Color.WHITE, 2.0, true)


func _draw_scale_and_north(map: MapData, scale: float, font: Font) -> void:
	var origin := Vector2(_map_size - 150, _map_size - 24)
	var length: float = map.scale_bar * scale
	_overlay.draw_rect(Rect2(origin, Vector2(length, 6)), Color(0.15, 0.12, 0.1))
	_overlay.draw_rect(Rect2(origin, Vector2(length * 0.5, 6)), Color.WHITE)
	_overlay.draw_string(font, origin + Vector2(0, -6), "0 – %d m" % map.scale_bar, HORIZONTAL_ALIGNMENT_LEFT, -1,
		13, Color(0.15, 0.12, 0.1))
	var north := Vector2(_map_size - 30, 44)
	_overlay.draw_colored_polygon(PackedVector2Array([north + Vector2(0, -22), north + Vector2(-9, 6),
		north + Vector2(9, 6)]), Color(0.15, 0.12, 0.1))
	_overlay.draw_string(font, north + Vector2(-6, 26), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
		Color(0.15, 0.12, 0.1))
