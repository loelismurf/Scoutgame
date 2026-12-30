# Bauvorschau für Heime: Grundstück abstecken, Bauteile aufstellen, abbauen. Hängt wie BuildPlacer an der Spielerfigur.
#
# Gezielt wird mit der Bildmitte. Rohbau (Boden, Wand, Treppe, Dach) rastet im Raster des gewählten Geschosses ein, Möbel
# stehen dort, wo der Blick hinfällt, Bilder hängen an der Wand, Lampen an der Decke. Nach dem Aufstellen geht es gleich
# mit demselben Teil weiter. Was gilt, sagt HomeRules – dieselbe Prüfung macht der Server.
#
# Tasten: build_confirm aufstellen/abbauen · build_rotate drehen · build_level_up / build_level_down Geschoss ·
# build_cancel oder Esc fertig.
class_name HomePlacer
extends Node3D

enum Mode { OFF, STAKE, PIECE, DEMOLISH }

const RAY_LENGTH: float = 40.0
## Feinraster für die Höhe von Wandsachen.
const WALL_GRID: float = 0.125
## So oft pro Sekunde wird ein Platz für ein Grundstück geprüft (die Prüfung ist aufwendig).
const SITE_CHECKS_PER_SECOND: float = 6.0
const GOOD: Color = Color(0.3, 0.9, 0.4, 0.55)
const BAD: Color = Color(0.95, 0.25, 0.2, 0.55)

## Das Geschoss, in dem gerade gebaut wird (−1 Keller … 2 Estrich).
var level: int = 0

var _mode: Mode = Mode.OFF
var _element: HomeElementData = null
var _plot_data: HomePlotData = null
# Dieses Grundstück soll umziehen (null = plot_to_move entscheidet).
var _moving: HomePlot = null
var _turns: int = 0
## Hat die Person das Gartentor selbst gedreht? Dann bleibt es so, auch ohne Weg.
var _is_gate_chosen: bool = false
var _placement: Transform3D = Transform3D()
var _problem: String = ""
var _target: HomePiece = null
var _ghost: Node3D = null
var _path_ghost: MeshInstance3D = null
var _good: StandardMaterial3D = BuildPlacer._make_ghost_material(GOOD)
var _bad: StandardMaterial3D = BuildPlacer._make_ghost_material(BAD)
var _site_timer: float = 0.0


func _ready() -> void:
	Client.request_finished.connect(_on_request_finished)
	WorldPosition.follow(self)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_placement.origin += by


func is_active() -> bool:
	return _mode != Mode.OFF


func mode() -> Mode:
	return _mode


func placement() -> Transform3D:
	return _placement


## "" = hier geht es, sonst der Grund.
func problem() -> String:
	return _problem


## Ein Grundstück abstecken (oder umziehen). moving: Dieses soll umziehen (Heim-Fenster).
func start_stake(data: HomePlotData, moving: HomePlot = null) -> void:
	_start(Mode.STAKE)
	_plot_data = data
	_moving = moving
	_is_gate_chosen = false
	_problem = "…"
	_ghost = _make_site_ghost(data)
	add_child(_ghost)
	_path_ghost = MeshInstance3D.new()
	_path_ghost.top_level = true
	add_child(_path_ghost)


func start_piece(element: HomeElementData) -> void:
	_start(Mode.PIECE)
	_element = element
	_ghost = Node3D.new()
	_ghost.top_level = true
	_ghost.visible = false
	HomePiece.add_meshes(_ghost, element)
	add_child(_ghost)


func start_demolish() -> void:
	_start(Mode.DEMOLISH)


func stop() -> void:
	if not is_active():
		return
	_clear()
	_mode = Mode.OFF
	Events.build_mode_changed.emit(false)


func rotate_piece() -> void:
	_turns += 1
	_is_gate_chosen = true
	_site_timer = 0.0


func change_level(step: int) -> void:
	var plot: HomePlot = HomePlot.at(get_tree(), global_position, 6.0)
	var stage: int = plot.stage() if plot != null else 1
	var config: HomeConfig = GameData.home_config
	level = clampi(level + step, HomeGrid.CELLAR if config.has_cellar(stage) else 0, config.top_level(stage))


## Wird das Teil in einem bestimmten Geschoss gebaut (Boden, Wand, Treppe, Dach)?
func uses_levels() -> bool:
	return _mode == Mode.PIECE and _element.is_structure()


## Text für die Hinweiszeile unten im Bild.
func prompt() -> String:
	if InputMode.is_touch:
		return _touch_prompt()
	match _mode:
		Mode.STAKE:
			var text: String = tr("Klick: Grundstück abstecken  ·  %s: Gartentor drehen  ·  Rechtsklick/Esc: fertig") % InputNames.first_key("build_rotate")
			return text if _problem.is_empty() else "%s\n%s" % [tr(_problem), text]
		Mode.DEMOLISH:
			var name: String = tr(_target.element.display_name) if _target != null else tr("Schau auf ein Bauteil")
			return tr("Abbauen: %s  ·  Klick: abbauen  ·  Rechtsklick/Esc: fertig") % name
		Mode.PIECE:
			var text: String = tr("%s  ·  Klick: aufstellen  ·  %s: drehen") % [tr(_element.display_name), InputNames.first_key("build_rotate")]
			if _element.is_structure():
				text += tr("\n%s/%s: Geschoss (%s)") % [InputNames.first_key("build_level_up"), InputNames.first_key("build_level_down"),
					tr(HomeGrid.LEVEL_NAMES[level])]
			text += tr("  ·  Rechtsklick/Esc: fertig")
			return text if _problem.is_empty() else "%s\n%s" % [tr(_problem), text]
	return ""


# Ohne Tasten: Was zu tun ist, steht auf den Knöpfen (TouchControls).
func _touch_prompt() -> String:
	var text: String = ""
	match _mode:
		Mode.STAKE:
			text = tr("Schau dorthin, wo dein Grundstück stehen soll.")
		Mode.DEMOLISH:
			text = tr(_target.element.display_name) if _target != null else tr("Schau auf ein Bauteil")
		Mode.PIECE:
			text = tr(_element.display_name)
			if uses_levels():
				text += "\n" + tr(HomeGrid.LEVEL_NAMES[level])
	return text if _problem.is_empty() or _mode == Mode.DEMOLISH else "%s\n%s" % [text, tr(_problem)]


func _start(new_mode: Mode) -> void:
	var was_active: bool = is_active()
	_clear()
	_mode = new_mode
	if not was_active:
		Events.build_mode_changed.emit(true)


func _clear() -> void:
	for node: Node in [_ghost, _path_ghost]:
		if node != null:
			node.queue_free()
	_ghost = null
	_path_ghost = null
	_highlight(null)
	_problem = ""


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event.is_action_pressed("build_rotate"):
		rotate_piece()
	elif event.is_action_pressed("build_level_up"):
		change_level(1)
	elif event.is_action_pressed("build_level_down"):
		change_level(-1)
	elif event.is_action_pressed("build_confirm"):
		confirm()
	elif event.is_action_pressed("build_cancel") or event.is_action_pressed("release_mouse"):
		stop()
	else:
		return
	get_viewport().set_input_as_handled()


## Aufstellen, abstecken oder abbauen – je nachdem, was gerade läuft.
func confirm() -> void:
	match _mode:
		Mode.STAKE:
			if _problem.is_empty():
				Client.build(_plot_data.id, _placement, _moving.object_id() if is_instance_valid(_moving) else "")
		Mode.PIECE:
			if _problem.is_empty() and _ghost.visible:
				Client.build(_element.id, _placement)
		Mode.DEMOLISH:
			if _target != null:
				Client.dismantle(_target)


func _on_request_finished(action: StringName, ok: bool, _what: Variant) -> void:
	if action == &"build" and ok and _mode == Mode.STAKE:
		stop()


func _physics_process(delta: float) -> void:
	match _mode:
		Mode.STAKE:
			_site_timer -= delta
			if _site_timer <= 0.0:
				_site_timer = 1.0 / SITE_CHECKS_PER_SECOND
				_update_site()
		Mode.PIECE:
			_update_piece()
		Mode.DEMOLISH:
			var hit: Dictionary = _look(HomePiece.PICK_LAYER)
			var piece: HomePiece = hit.collider as HomePiece if not hit.is_empty() else null
			_highlight(piece if Client.may_modify(piece) else null)


# --------------------------------------------------------------------------------------------
# Grundstück
# --------------------------------------------------------------------------------------------

func _update_site() -> void:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var camera: Camera3D = get_viewport().get_camera_3d()
	if world == null or camera == null:
		return
	var ahead: Vector3 = (-camera.global_basis.z * Vector3(1, 0, 1)).normalized()
	var middle: Vector3 = global_position + ahead * (_plot_data.side() * 0.5 + 5.0)
	var best: HomeRules.Site = null
	for offset: int in 1 if _is_gate_chosen else 4:  # das Gartentor sucht sich selbst eine Seite mit Weg zur Strasse
		var turn: int = (_turns + offset) % 4
		var place: Transform3D = HomeRules.snap_site(_plot_data, middle, turn)
		var site: HomeRules.Site = HomeRules.check_site(get_tree(), _plot_data, place, _own_plot())
		if best == null or not site.path.is_empty():
			best = site
			_placement = place
		if not site.path.is_empty():
			_turns = turn
		if not site.path.is_empty() or not site.problem.is_empty():
			break  # gefunden, oder die Fläche selbst passt nicht – dann hilft auch Drehen nicht
	_placement.origin.y = best.height if best.problem.is_empty() else world.ground_position(_placement.origin).y
	_problem = best.problem
	_ghost.global_transform = _placement
	_paint(_ghost, _good if _problem.is_empty() else _bad)
	_path_ghost.visible = best.path.size() > 1
	if _path_ghost.visible:
		var from: Vector3 = world.ground_position(Vector3(best.path[0].x, 0, best.path[0].y), 0.3)
		var to: Vector3 = world.ground_position(Vector3(best.path[1].x, 0, best.path[1].y), 0.3)
		var strip := BoxMesh.new()
		strip.size = Vector3(GameData.home_config.path_width, 0.1, maxf(from.distance_to(to), 0.1))
		_path_ghost.mesh = strip
		_path_ghost.material_override = _good
		if from.distance_to(to) > 0.2:
			_path_ghost.look_at_from_position((from + to) * 0.5, to)


# Das Grundstück, das hier umziehen würde (null = es gibt noch keines).
func _own_plot() -> HomePlot:
	if is_instance_valid(_moving):
		return _moving
	var owner_text: String = Permissions.player_owner(Client.get_state().account_id)
	if _plot_data.kind == HomePlotData.Kind.CLUB:
		var department: Department = Client.get_department()
		owner_text = Permissions.department_owner(department.id) if department != null else "-"
	return HomeService.plot_to_move(get_tree(), _plot_data.kind, owner_text)


static func _make_site_ghost(data: HomePlotData) -> Node3D:
	var root := Node3D.new()
	root.top_level = true
	var half: float = data.side() * 0.5
	var parts: Array[Array] = [[Vector3(half * 2, 0.06, half * 2), Vector3(0, 0.1, 0)], [Vector3(2.4, 0.1, 1.2), Vector3(0, 0.2, -half)]]
	for x: float in [-half, half]:
		for z: float in [-half, half]:
			parts.append([Vector3(0.15, 2.2, 0.15), Vector3(x, 0.6, z)])
	for side: float in [-half, half]:
		parts.append([Vector3(half * 2, 0.06, 0.06), Vector3(0, 1.2, side)])
		parts.append([Vector3(0.06, 0.06, half * 2), Vector3(side, 1.2, 0)])
	for part: Array in parts:
		var box := BoxMesh.new()
		box.size = part[0]
		var node := MeshInstance3D.new()
		node.mesh = box
		node.position = part[1]
		root.add_child(node)
	return root


# --------------------------------------------------------------------------------------------
# Bauteile
# --------------------------------------------------------------------------------------------

func _update_piece() -> void:
	var plot: HomePlot = HomePlot.at(get_tree(), global_position, 8.0)
	if plot == null:
		_ghost.visible = false
		_problem = "Das geht nur auf deinem Grundstück."
		return
	var found: bool = _aim_structure(plot) if _element.is_structure() else _aim_furniture()
	_ghost.visible = found
	if not found:
		_problem = "Schau auf eine passende Stelle."
		return
	_ghost.global_transform = _placement
	_problem = ""
	if not HomeService.may_build(plot, Client.get_state().account_id):
		_problem = Permissions.explain_denial(plot.owner_text())
	elif global_position.distance_to(_placement.origin) > GameData.home_config.build_reach:
		_problem = "Das ist zu weit weg."
	else:
		_problem = HomeRules.check_piece(plot, _element, _placement)
	if _problem.is_empty() and not _can_pay(plot):
		_problem = "Dir fehlt Material."
	_paint(_ghost, _good if _problem.is_empty() else _bad)


func _can_pay(plot: HomePlot) -> bool:
	var inventory: Inventory = Client.get_state().inventory
	var store: Dictionary = HomeService.store_of(plot, Client.get_department())
	for cost: ItemAmount in _element.costs:
		if inventory.count(cost.item.id) + int(store.get(cost.item.id, 0)) < cost.amount:
			return false
	return true


# Rohbau: Feld auf der Ebene des gewählten Geschosses, das in der Bildmitte liegt.
func _aim_structure(plot: HomePlot) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var ahead: Vector3 = -camera.global_basis.z
	var height: float = plot.global_position.y + HomeGrid.floor_y(level)
	var reach: float = GameData.home_config.build_reach * 0.7
	var flat: Vector3 = (ahead * Vector3(1, 0, 1)).normalized()
	var point: Vector3 = global_position + flat * reach
	if absf(ahead.y) > 0.02:
		var steps: float = (height - camera.global_position.y) / ahead.y
		var hit: Vector3 = camera.global_position + ahead * steps
		if steps > 0.0 and Vector2(hit.x - global_position.x, hit.z - global_position.z).length() < reach:
			point = hit
	var at: Vector3 = plot.to_grid(point)
	var cells: int = plot.cells()
	var cell: Vector2i = HomeGrid.cell_of(cells, at.x, at.z).clamp(Vector2i.ZERO, Vector2i.ONE * (cells - 1))
	_placement = structure_placement(plot, _element, cell, Vector2(at.x, at.z), level, _turns)
	return true


## Wo ein Rohbauteil einrastet, wenn man auf «spot» in diesem Feld zielt.
static func structure_placement(plot: HomePlot, element: HomeElementData, cell: Vector2i, spot: Vector2, on_level: int, turns: int) -> Transform3D:
	var middle: Vector2 = HomeGrid.cell_center(plot.cells(), cell)
	var turn: int = posmod(turns, 4)
	var place := Vector3(middle.x, HomeGrid.floor_y(on_level), middle.y)
	match element.snap:
		HomeElementData.Snap.EDGE:
			turn = _nearest_side(spot - middle)
			var out: Vector2i = HomeGrid.front(turn)
			place += Vector3(out.x, 0, out.y)
			var has_floor: bool = plot.slots.has(HomeGrid.floor_slot(on_level, cell)) or plot.slots.has(HomeGrid.floor_slot(on_level, cell + out))
			if element.is_fence() and on_level == 0 and not has_floor:
				place.y = 0.0  # Zaun auf dem Rasen
			var half: int = on_level * 2
			while plot.slots.has(HomeGrid.edge_slot_of(half, cell, out)) and half < on_level * 2 + 6 and not element.is_fence():
				half += 1  # auf die Wand, die schon steht
			if half != on_level * 2:
				place.y = HomeGrid.LIFT + half * HomeGrid.HALF
			turn = (turn + turns * 2) % 4
		HomeElementData.Snap.STAIRS:
			var ahead: Vector2i = HomeGrid.front(turn)
			place -= Vector3(ahead.x, 0, ahead.y)  # das angezielte Feld ist das untere
		HomeElementData.Snap.ROOF:
			place.y = HomeGrid.LIFT + _roof_half(plot, cell, on_level, turn) * HomeGrid.HALF
		HomeElementData.Snap.EAVE:
			turn = _nearest_side(spot - middle)
			var out: Vector2i = HomeGrid.front(turn)
			place += Vector3(out.x, 0, out.y)
			place.y = HomeGrid.LIFT + _roof_half(plot, cell, on_level, turn) * HomeGrid.HALF
	return Transform3D(Basis(Vector3.UP, turn * PI * 0.5), plot.from_grid(place))


static func _nearest_side(offset: Vector2) -> int:
	if absf(offset.x) > absf(offset.y):
		return 3 if offset.x > 0.0 else 1
	return 2 if offset.y > 0.0 else 0


# Höhe eines Dachteils in halben Geschossen: schliesst an das Dach daneben an, sonst liegt es auf der Wand.
static func _roof_half(plot: HomePlot, cell: Vector2i, on_level: int, turn: int) -> int:
	var lowest: int = on_level * 2
	for half: int in range(lowest, lowest + 10):
		if plot.slots.has(HomeGrid.roof_slot(half, cell)):
			return half  # Traufe unter dem Dach dieses Felds
	for side: int in 4:
		var out: Vector2i = HomeGrid.front(side)
		for half: int in range(lowest, lowest + 10):
			var roof: HomePiece = plot.slots.get(HomeGrid.roof_slot(half, cell + out))
			if roof == null:
				continue
			var roof_turn: int = maxi(HomeGrid.turn_of(roof.global_rotation.y), 0)
			if roof_turn == side:
				continue  # dort ist die Rückseite zu uns: der Nachbar fällt von uns weg
			if (roof_turn + 2) % 4 == side:
				return maxi(half - 1, lowest) if turn == roof_turn else half
			return half
	for side: int in 4:  # Nachbar, der zu uns hin ansteigt
		var out: Vector2i = HomeGrid.front(side)
		for half: int in range(lowest, lowest + 10):
			if plot.slots.has(HomeGrid.roof_slot(half, cell + out)):
				return half + 1
	var result: int = lowest if on_level > 0 else 2
	for side: int in 4:
		var half: int = lowest
		while plot.slots.has(HomeGrid.edge_slot_of(half, cell, HomeGrid.front(side))):
			half += 1
		if side == turn and half > lowest:
			return half
		result = maxi(result, half)
	return result


# Möbel: auf den Boden oder auf ein Möbel; Wandsachen an die Wand; Lampen an die Decke.
func _aim_furniture() -> bool:
	var hit: Dictionary = _look(HomePiece.WORLD_LAYER)
	if hit.is_empty():
		return false
	var config: HomeConfig = GameData.home_config
	var point: Vector3 = hit.position
	var normal: Vector3 = hit.normal
	match _element.snap:
		HomeElementData.Snap.WALL:
			if absf(normal.y) > 0.3:
				return false
			normal = (normal * Vector3(1, 0, 1)).normalized()
			var side: Vector3 = Vector3.UP.cross(normal)
			point += side * (snappedf(point.dot(side), config.furniture_grid) - point.dot(side)) + normal * 0.01
			point.y = snappedf(point.y - _element.footprint.y * 0.5, WALL_GRID)
			_placement = Transform3D(Basis(Vector3.UP, atan2(-normal.x, -normal.z)), point)
			return true
		HomeElementData.Snap.CEILING:
			if normal.y > -0.4:
				var up := PhysicsRayQueryParameters3D.create(point + normal * 0.1 + Vector3.UP * 0.2, point + normal * 0.1 + Vector3.UP * 7.0, HomePiece.WORLD_LAYER)
				hit = get_world_3d().direct_space_state.intersect_ray(up)
				if hit.is_empty():
					return false
				point = hit.position
		_:
			if normal.y < 0.6:  # an der Wand entlang auf den Boden
				var from: Vector3 = point + normal * (_element.footprint.z * 0.5 + 0.05)
				var down := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0, HomePiece.WORLD_LAYER)
				hit = get_world_3d().direct_space_state.intersect_ray(down)
				if hit.is_empty():
					return false
				point = hit.position
	point.x = snappedf(point.x, config.furniture_grid)
	point.z = snappedf(point.z, config.furniture_grid)
	_placement = Transform3D(Basis(Vector3.UP, deg_to_rad(_turns * config.furniture_turn)), point)
	return true


# Was in der Bildmitte liegt (erst ab der Figur, nicht zwischen Kamera und Figur).
func _look(mask: int) -> Dictionary:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return {}
	var ahead: Vector3 = -camera.global_basis.z
	var from: Vector3 = camera.global_position + ahead * maxf((global_position + Vector3.UP - camera.global_position).dot(ahead), 0.0)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * RAY_LENGTH, mask))


func _highlight(piece: HomePiece) -> void:
	if piece == _target:
		return
	if is_instance_valid(_target):
		_set_overlay(_target, null)
	_target = piece
	if _target != null:
		_set_overlay(_target, _bad)


static func _set_overlay(node: Node, material: Material) -> void:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_overlay = material


static func _paint(node: Node, material: Material) -> void:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = material
