# Der Lagerplatz eines laufenden Lagers: Zelte, Fahne, Kochstelle, Knotentafel, Luca und Ayla. Wer das Lager leitet, setzt ihn
# frei ins Land (CampGround, Bauplan data/buildings/lagerplatz.tres); alle sehen ihn. Benutzen kann die Posten nur, wem das
# Lager gehört. Ob ein Benutzen zählt, entscheidet der Server über die Lager-Mission.
#
# Jedes Ding setzt sich selbst auf den Boden, darum darf der Platz leicht geneigt sein. Der Posten fürs Geländespiel und das
# Ziel der Nachtwanderung suchen sich eine Stelle in der Umgebung. Alle Rechner kommen dabei auf dieselbe Stelle.
class_name CampSite
extends Node3D

const GROUP: StringName = &"camp_sites"
const TENTS_ID: String = "camp_zelte"
const AWAY_REASON: StringName = &"camp"
## Was mit «Zelte abbauen» verschwindet.
const TENT_PARTS: Array[String] = ["Tents", "Gate", "PennantsLeft", "PennantsRight", "FlagPole"]
## Was die Bauvorschau zeigt.
const PREVIEW_PARTS: Array[String] = ["Tents", "Gate", "PennantsLeft", "PennantsRight", "FlagPole", "PicnicTable1", "PicnicTable2"]
## Entfernungen (Meter), in denen der Posten und die Aussicht gesucht werden, und Richtungen pro Ring.
const POST_DISTANCES: Array[float] = [65.0, 55.0, 75.0, 45.0, 35.0]
const VIEW_DISTANCES: Array[float] = [90.0, 120.0, 150.0]
const DIRECTIONS: int = 16
const MAX_SLOPE: float = 25.0

var _was_mine: bool = false


## Der Platz als Vorschau: nur die grossen Dinge, ohne Skripte, Figuren und Posten.
static func make_preview(scene: PackedScene) -> Node3D:
	var preview: Node3D = scene.instantiate()
	preview.set_script(null)
	for child: Node in preview.get_children():
		if not String(child.name) in PREVIEW_PARTS:
			preview.remove_child(child)
			child.free()
	return preview


## Gehört dieser Knoten zu einem Lager, das nicht das eigene ist?
static func is_foreign(node: Node) -> bool:
	while node != null:
		if node is CampSite:
			return not (node as CampSite).is_mine()
		node = node.get_parent()
	return false


func _ready() -> void:
	add_to_group(GROUP)
	_put_on_ground()
	Client.needs_changed.connect(_update)
	Client.quests_changed.connect(_update)
	_update()


func _exit_tree() -> void:
	if _was_mine:
		_send_doubles_away(false)


## Ist das das eigene Lager?
func is_mine() -> bool:
	var state: PlayerState = Client.get_state()
	return state != null and String(get_meta(&"owner", "")) == Permissions.camp_owner(state.account_id)


func _put_on_ground() -> void:
	var world: GameWorld = GameWorld.of(self)
	if world == null:
		return
	for child: Node in get_children():
		if child is Node3D:
			_set_down(child as Node3D, world)
	for tent: Node in get_node("Tents").get_children():
		_set_down(tent as Node3D, world)
	var post: Vector2 = _find_post(world)
	for part: String in ["Posten", "PostenLocation"]:
		(get_node(part) as Node3D).global_position = world.ground_position(Vector3(post.x, 0, post.y))
	var view: Vector2 = _find_view(world)
	(get_node("AussichtLocation") as Node3D).global_position = world.ground_position(Vector3(view.x, 0, view.y))


func _set_down(node: Node3D, world: GameWorld) -> void:
	node.global_position = world.ground_position(node.global_position)


# Eine begehbare Stelle in der Nähe. Die erste Richtung hängt vom Ort ab, damit nicht jedes Lager gleich ist.
func _find_post(world: GameWorld) -> Vector2:
	var middle := Vector2(global_position.x, global_position.z)
	var first: int = absi(roundi(middle.x * 7.0 + middle.y * 13.0)) % DIRECTIONS
	for distance: float in POST_DISTANCES:
		for step: int in DIRECTIONS:
			var spot: Vector2 = middle + Vector2.from_angle(TAU * (first + step * 5) / DIRECTIONS) * distance
			if _is_walkable(world, spot):
				return spot
	return middle + Vector2(0, 14)


# Der höchste begehbare Punkt der Umgebung.
func _find_view(world: GameWorld) -> Vector2:
	var middle := Vector2(global_position.x, global_position.z)
	var best: Vector2 = middle + Vector2(0, 14)
	var best_height: float = -INF
	for distance: float in VIEW_DISTANCES:
		for step: int in DIRECTIONS:
			var spot: Vector2 = middle + Vector2.from_angle(TAU * step / DIRECTIONS) * distance
			var height: float = world.streamer.height_at(spot.x, spot.y)
			if height > best_height and _is_walkable(world, spot):
				best = spot
				best_height = height
	return best


func _is_walkable(world: GameWorld, spot: Vector2) -> bool:
	var sampler: TerrainSampler = world.streamer.sampler
	var limit: float = world.streamer.world_data.half_extent() - 20.0
	if maxf(absf(spot.x), absf(spot.y)) > limit:
		return false
	var clearance: Array = sampler.path_clearance(spot.x, spot.y)
	return clearance[0] > 2.0 and sampler.gorge_clearance(spot.x, spot.y) > 4.0 and sampler.pad_clearance(spot.x, spot.y) > 2.0 \
		and not sampler.is_under_lake(spot.x, spot.y, sampler.height_at(spot.x, spot.y), 0.4) \
		and sampler.slope_degrees_at(spot.x, spot.y) < MAX_SLOPE


# Sind die Zelte der Falkennest schon abgebaut (Schritt «Zelte abbauen» der Abbau-Aufgabe)?
func _tents_are_down() -> bool:
	var teardown: QuestData = GameData.get_quest(GameData.camp_rules.teardown_quest)
	var step: int = Client.get_state().quest_log.get_step(teardown.id)
	for index: int in step:
		var objective := teardown.objectives[index] as InteractObjective
		if objective != null and objective.interaction_id == TENTS_ID:
			return true
	return false


func _update() -> void:
	var mine: bool = is_mine()
	var tents_down: bool = mine and _tents_are_down()
	for part: String in TENT_PARTS:
		var node: Node3D = get_node(part)
		node.visible = not tents_down
		# Abgebaute Zelte dürfen niemandem im Weg stehen.
		for body: Node in node.find_children("*", "StaticBody3D", true, false):
			body.process_mode = Node.PROCESS_MODE_DISABLED if tents_down else Node.PROCESS_MODE_INHERIT
	for interactable: Node in find_children("*", "Interactable", true, false):
		# Arbeitsstellen entscheiden selbst: [E] nur, wenn gerade etwas zu tun ist, und nur im eigenen Lager.
		if interactable.get_parent() is TaskSpot:
			(interactable.get_parent() as TaskSpot).refresh()
		elif not String((interactable as Interactable).interaction_id).is_empty():
			(interactable as Interactable).enabled = mine
	if mine != _was_mine:
		_was_mine = mine
		_send_doubles_away(mine)


# Solange das eigene Lager steht, sind Luca und Ayla dort und nicht an ihrem gewohnten Platz.
func _send_doubles_away(away: bool) -> void:
	var here: Array[String] = []
	for npc: Node in find_children("*", "Npc", true, false):
		here.append((npc as Npc).data.id)
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id in here and npc.use_schedule and not is_ancestor_of(npc):
			npc.set_away(AWAY_REASON, away)
