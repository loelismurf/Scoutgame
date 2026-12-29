# Wer hat schon welchen Teil der Welt gesehen? Läuft auf dem Server. Zugriff: Server.exploration.
#
# Einmal pro Sekunde wird rund um jede Figur die Karte frei: auf ihrer eigenen (PlayerState.explored) und auf der ihres Vereins
# (Department.explored). Auf der Karte sieht man beides zusammen (view_of). Wer einem Verein beitritt, bringt seine Entdeckungen mit;
# wer ihn verlässt, behält nur die eigenen. Werte: data/map/map_view.tres.
class_name ExplorationService
extends RefCounted

## Für diese Person ist rund um eine Stelle die Karte frei geworden.
signal revealed(player_id: int, place: Vector2, radius: float)
## Die ganze Karte dieser Person ist neu (Spiel geladen, Verein gewechselt).
signal replaced(player_id: int)

const CONFIG: MapViewConfig = preload("res://data/map/map_view.tres")

var _server: Node
# Was jede Person sieht: eigene Entdeckungen und die des Vereins.
var _views: Dictionary[int, ExploredMap] = {}
var _cells: Dictionary[int, Vector2i] = {}
var _clubs: Dictionary[int, String] = {}


func _init(server: Node) -> void:
	_server = server


## Schaut nach, wo alle sind.
func tick() -> void:
	for player_id: int in _server.get_player_ids():
		_follow_club(player_id)
		var figure: Node3D = _server.get_player_node(player_id)
		if figure == null or not figure.is_inside_tree() or StoryInstances.is_instance_position(figure.global_position):
			continue
		var place := Vector2(figure.global_position.x, figure.global_position.z)
		var cell: Vector2i = ExploredMap.cell_of(place)
		if not _cells.has(player_id) or _cells[player_id] != cell:
			_cells[player_id] = cell
			reveal(player_id, place, CONFIG.reveal_radius)
			_discover_region(player_id, WorldPosition.of(figure.global_position))


# Was jemand gesehen hat, kommt ins Landbuch. Wer zum ersten Mal ins Seenland, in die Hochalpen … kommt, bekommt eine Meldung und
# Erfahrung.
func _discover_region(player_id: int, place: WorldPosition) -> void:
	var world := _server.get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	if world == null:
		return
	world.remember_land(place)
	var region: DiscoveryData = world.region_discovery_at(place)
	if region != null and _server.get_state(player_id) != null:
		_server.discover(player_id, region)


## Deckt die Karte rund um eine Stelle auf, für diese Person und ihren Verein.
func reveal(player_id: int, place: Vector2, radius: float) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null:
		return
	state.explored.mark(place, radius)
	var department: Department = _server.departments.of_account(state.account_id)
	if department != null:
		department.explored.mark(place, radius)
	for seer: int in _seers(player_id, department):
		if view_of(seer).mark(place, radius):
			revealed.emit(seer, place, radius)


## Deckt das ganze Tannental auf (alte Spielstände, Tests).
func reveal_valley(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	var area := WorldPosition.rect_scene_of(GameData.map.area())
	if state != null and state.explored.mark_rect(area):
		_renew(player_id)


## Was diese Person auf der Karte sieht.
func view_of(player_id: int) -> ExploredMap:
	if not _views.has(player_id):
		var view := ExploredMap.new()
		var state: PlayerState = _server.get_state(player_id)
		if state != null:
			view.merge(state.explored)
			var department: Department = _server.departments.of_account(state.account_id)
			if department != null:
				view.merge(department.explored)
		_views[player_id] = view
	return _views[player_id]


## Beim Laden. data: was im Spielstand steht (null = nichts). Wer schon vor E-127 gespielt hat (has_played), kennt das Tannental und die
## Dörfer, in denen er oder sie war.
func restore(player_id: int, data: Variant, has_played: bool, planner: WildPlanner) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null:
		return
	state.explored.load_from_dict(data)
	if data == null and has_played:
		state.explored.mark_rect(WorldPosition.rect_scene_of(GameData.map.area()))
		for key: String in state.progression.stats:
			var cell: Vector2i = SettlementPlan.cell_of(key.trim_prefix("discovery:"))
			var village: SettlementPlan = planner.village_in(cell) if planner != null and cell != SettlementPlan.NO_CELL else null
			if village != null:
				state.explored.mark(WorldPosition.flat_scene_of(village.center), CONFIG.reveal_radius)
	_renew(player_id)


## Nach dem Ein- oder Austritt gilt eine andere gemeinsame Karte.
func _follow_club(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	var department: Department = _server.departments.of_account(state.account_id) if state != null and not state.account_id.is_empty() else null
	var club: String = department.id if department != null else ""
	if _clubs.get(player_id, "") == club:
		return
	_clubs[player_id] = club
	if department == null or not department.explored.merge(state.explored):
		_renew(player_id)
		return
	for seer: int in _seers(player_id, department):
		_renew(seer)


func _renew(player_id: int) -> void:
	_views.erase(player_id)
	replaced.emit(player_id)


# Alle, die sehen, was diese Person entdeckt: sie selbst und wer aus dem Verein gerade spielt.
func _seers(player_id: int, department: Department) -> Array[int]:
	var result: Array[int] = [player_id]
	if department != null:
		for other: int in _server.get_player_ids():
			if other != player_id and department.has_member(_server.get_state(other).account_id):
				result.append(other)
	return result


func forget(player_id: int) -> void:
	_views.erase(player_id)
	_cells.erase(player_id)
	_clubs.erase(player_id)


func clear() -> void:
	_views.clear()
	_cells.clear()
	_clubs.clear()
