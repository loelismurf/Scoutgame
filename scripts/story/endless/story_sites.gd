# Stellt die Orte der endlosen Geschichte in die Welt (Knoten «World/StorySites», E-039).
#
# Welche Orte es gibt, steht im Zustand der Spieler (StoryThread + laufende erfundene Quests):
#   - Server (Solo, Gastgeber, reiner Server): die Orte ALLER Spieler – der Server muss sehen, wer einen
#     Ort betritt, und Anfragen an Arbeitsstellen und Figuren prüfen können.
#   - Mitspieler: nur die eigenen Orte (aus dem gespiegelten Zustand).
# Wo ein Ort liegt und wie er aussieht, rechnet der Geschichtenweber aus der Quest-ID – überall gleich.
# Jeder Ort heisst wie seine Quest-ID, so finden Anfragen von Mitspielern ihn auf dem Server unter
# demselben Pfad. Orte anderer Spieler sind beim Gastgeber unsichtbar.
#
# Ein Ort besteht aus: Kulisse (StorySiteData.scene) mit Arbeitsstelle «Task», Wimpel (weit sichtbar),
# Quest-Ort (QuestLocation, Umkreis aus weaver.tres) und – falls die Handlung sie braucht – einer
# wandernden Figur am «WandererSpot».
class_name StorySites
extends Node3D

const GROUP: StringName = &"story_sites"
const NPC_SCENE: PackedScene = preload("res://scenes/npc/npc.tscn")
const BEACON_SCENE: PackedScene = preload("res://scenes/story/sites/site_beacon.tscn")
## Zur Sicherheit alle paar Sekunden abgleichen (z. B. wenn ein Mitspieler gegangen ist).
const REFRESH_SECONDS: float = 5.0
## Spurensuche: so viele Fussspuren führen zum Ort, und wie weit sie auseinander liegen (Meter).
const TRACK_STEPS: int = 34
const TRACK_STEP_LENGTH: float = 0.7
## So weit (Meter) bleibt ein Ort vom Zaun eines Grundstücks weg.
const PLOT_GAP: float = 8.0

var _refresh_queued: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	WorldPosition.stay_at_zero(self)
	Server.quests_changed.connect(func(_player_id: int) -> void: queue_refresh())
	Client.quests_changed.connect(queue_refresh)
	var timer := Timer.new()
	timer.wait_time = REFRESH_SECONDS
	timer.timeout.connect(queue_refresh)
	add_child(timer)
	timer.start()
	queue_refresh()


func queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		refresh.call_deferred()


## Gleicht die Orte in der Welt mit dem Zustand ab: neue aufbauen, erledigte abbauen.
func refresh() -> void:
	_refresh_queued = false
	if GameData.story_weaver == null:
		return
	var wanted: Dictionary = _wanted_sites()  # quest_id → gehört dem eigenen Spieler?
	for child: Node in get_children():
		if child is Timer:
			continue
		if not wanted.has(String(child.name)):
			child.queue_free()
			child.name = String(child.name) + "_alt"  # Name sofort frei für einen neuen Ort
	for quest_id: String in wanted:
		var site: Node3D = get_node_or_null(quest_id) as Node3D
		if site != null and place_of(get_tree(), GameData.story_weaver.describe(quest_id)["position"]) \
				.distance_to(Vector2(site.position.x, site.position.z)) > 0.5:  # Grundstück erst später geladen
			site.queue_free()
			site.name = quest_id + "_alt"
			site = null
		if site == null:
			site = _build_site(quest_id)
			if site == null:
				continue
		_set_own(site, wanted[quest_id])


## Ort zu einer Quest-ID (oder null) – für Tests und Kartenanzeige.
func get_site(quest_id: String) -> Node3D:
	return get_node_or_null(quest_id) as Node3D


## Lage eines Orts in der Szene (x, z). point ist die Stelle der Welt aus dem Weber. Der Weber kennt die Grundstücke der Spieler nicht – liegt sein Platz in einem, rückt der Ort
## an dessen Rand. Alle Programme kennen dieselben Grundstücke, also kommt überall dasselbe heraus.
static func place_of(tree: SceneTree, point: Vector2) -> Vector2:
	point = WorldPosition.flat_scene_of(point)
	for plot: Node in tree.get_nodes_in_group(HomePlot.GROUP):
		var area: Rect2 = (plot as HomePlot).rect().grow(PLOT_GAP)
		if area.has_point(point):
			var away: Vector2 = point - area.get_center()
			if absf(away.x) > absf(away.y):
				point.x = area.end.x if away.x > 0.0 else area.position.x
			else:
				point.y = area.end.y if away.y > 0.0 else area.position.y
	return point


func _wanted_sites() -> Dictionary:
	var result: Dictionary = {}
	if Network.is_server():
		for player_id: int in Server.get_player_ids():
			var own: bool = player_id == Server.LOCAL_PLAYER_ID and Network.has_local_player()
			for quest_id: String in EndlessStory.open_sites(Server.get_state(player_id)):
				result[quest_id] = result.get(quest_id, false) or own
	elif Client.has_state():  # vor der ersten Antwort des Servers gibt es noch keine Orte
		for quest_id: String in EndlessStory.open_sites(Client.get_state()):
			result[quest_id] = true
	return result


func _build_site(quest_id: String) -> Node3D:
	var plan: Dictionary = GameData.story_weaver.describe(quest_id)
	var site_data: StorySiteData = plan.get("site")
	if plan.is_empty() or site_data == null or site_data.scene == null:
		return null
	var root := Node3D.new()
	root.name = quest_id
	var point: Vector2 = place_of(get_tree(), plan["position"])
	root.position = _ground(Vector3(point.x, 0.0, point.y))
	WorldPosition.pin(root, WorldPosition.of(root.position))
	# Jeder Ort schaut in eine andere Richtung
	root.rotation.y = fposmod(float(hash(quest_id)), 360.0) * PI / 180.0

	var decor: Node3D = site_data.scene.instantiate() as Node3D
	decor.name = "Decor"
	var task: TaskSpot = decor.get_node_or_null("Task") as TaskSpot
	if task != null:
		task.interaction_id = StoryWeaver.task_id(quest_id)
		task.prompt_text = site_data.prompt_text
		task.label_text = ""
	root.add_child(decor)

	var beacon: Node3D = BEACON_SCENE.instantiate() as Node3D
	beacon.name = "Beacon"
	beacon.position = Vector3(2.5, 0.0, -2.0)
	root.add_child(beacon)

	var location := QuestLocation.new()
	location.name = "Location"
	location.location_id = quest_id
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	var weaver_config: StoryWeaverConfig = GameData.story_weaver.config
	sphere.radius = weaver_config.discovery_radius if plan["kind"] == StoryWeaver.KIND_DISCOVERY \
		else weaver_config.arrival_radius
	shape.shape = sphere
	location.add_child(shape)
	root.add_child(location)

	var wanderer: NpcData = plan.get("wanderer")
	if wanderer != null:
		var npc: Npc = NPC_SCENE.instantiate() as Npc
		npc.name = "Wanderer"
		npc.data = wanderer
		var spot: Node3D = decor.get_node_or_null("WandererSpot") as Node3D
		npc.transform = spot.transform if spot != null else Transform3D(Basis(), Vector3(-2.0, 0.0, 1.5))
		root.add_child(npc)

	add_child(root)
	_settle_on_ground(root)
	if (plan["plot"] as StoryPlotData).shows_tracks:
		_lay_tracks(root, task.global_position if task != null else root.global_position)
	return root


# Fussspuren führen im Bogen von aussen zur Arbeitsstelle (reine Anzeige, verschwinden mit dem Ort).
func _lay_tracks(root: Node3D, target: Vector3) -> void:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	if world == null:
		return
	var marks := GroundMarks.new()
	marks.name = "Tracks"
	root.add_child(marks)
	marks.setup(EffectLayer.TRACK_MATERIAL, TRACK_STEPS)
	var away: Vector3 = root.global_basis.x
	for i: int in TRACK_STEPS:
		var direction: Vector3 = away.rotated(Vector3.UP, 0.05 * i)
		var place: Vector3 = target + direction * (1.2 + TRACK_STEP_LENGTH * i)
		var forward: Vector3 = (target + away.rotated(Vector3.UP, 0.05 * (i - 1)) * (1.2 + TRACK_STEP_LENGTH * (i - 1)) - place).normalized()
		var is_left: bool = i % 2 == 0
		place += forward.cross(Vector3.UP) * StepEffects.FOOT_SIDE * (-1.0 if is_left else 1.0)
		var ground: Vector3 = world.ground_position(place, world.streamer.path_lift_at(place.x, place.z))
		marks.add(ground, forward, Vector3.UP, StepEffects.BOOT_SIZE, 0 if is_left else 1, 0.0, 0.85)


# Setzt die Teile des Ortes einzeln auf den Boden (der Ort liegt an einem leichten Hang).
func _settle_on_ground(root: Node3D) -> void:
	var parts: Array[Node] = [root.get_node("Beacon"), root.get_node_or_null("Wanderer")]
	parts.append_array(root.get_node("Decor").get_children())
	for part: Node in parts:
		var part_3d := part as Node3D
		if part_3d == null:
			continue
		var ground: Vector3 = _ground(part_3d.global_position)
		part_3d.global_position.y += ground.y - root.global_position.y


func _ground(position: Vector3) -> Vector3:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	return world.ground_position(position) if world != null else position


# Orte anderer Spieler: beim Gastgeber unsichtbar und nicht benutzbar (der Server braucht sie trotzdem).
func _set_own(site: Node3D, own: bool) -> void:
	site.visible = own
	for interactable: Node in site.find_children("*", "Interactable", true, false):
		(interactable as Interactable).enabled = own
	for body: Node in site.find_children("*", "StaticBody3D", true, false):
		var static_body := body as StaticBody3D
		if not static_body.has_meta(&"own_layer"):
			static_body.set_meta(&"own_layer", static_body.collision_layer)
		static_body.collision_layer = int(static_body.get_meta(&"own_layer")) if own else 0
