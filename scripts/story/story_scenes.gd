# Spielt die Filmszenen der Geschichte (StorySceneData) ab, sobald die eigene Aufgabe so weit ist.
# Hängt in der Hauptszene. Offene Fenster (z. B. das Gespräch, das die Szene auslöst) darf man zuerst fertig lesen.
#
# Solange eine Szene wartet, bleibt auch der Schauplatz, wie er ist (StoryPresence, StoryNight): Umgebaut wird im Schwarzbild
# am Anfang der Szene. So verschwindet niemand vor den Augen der Spielenden.
class_name StoryScenes
extends Node

const GROUP: StringName = &"story_scenes"
const DONE: int = 99

@export var scenes: Array[StorySceneData] = []
@export var player: Player
@export var hud: Hud

# Aufgabe → Ziel, bei dem sie zuletzt war (−1 = läuft nicht, DONE = erledigt).
var _steps: Dictionary[String, int] = {}
var _waiting: StorySceneData = null


func _ready() -> void:
	add_to_group(GROUP)
	Client.quests_changed.connect(_look)
	_look()


func _process(_delta: float) -> void:
	if _waiting != null and hud.get_open_panel() == null:
		_play()


## Kommt gleich eine Szene? (für alles, was sich erst mit ihr ändern soll)
static func is_waiting(tree: SceneTree) -> bool:
	var scenes_node := tree.get_first_node_in_group(GROUP) as StoryScenes
	if scenes_node == null:
		return false
	scenes_node._look()  # vielleicht hat diese Änderung hier noch niemand angeschaut
	return scenes_node._waiting != null


# Ist eine laufende Aufgabe gerade bei einem Ziel angekommen, zu dem es eine Szene gibt?
func _look() -> void:
	var state: PlayerState = Client.get_state()
	if state == null:
		return
	var now: Dictionary[String, int] = {}
	for scene: StorySceneData in scenes:
		var id: String = scene.quest_id
		now[id] = DONE if state.quest_log.is_completed(id) else state.quest_log.get_step(id) if state.quest_log.is_active(id) else -1
		var before: int = _steps.get(id, -1)
		if before >= 0 and before < scene.step and now[id] >= scene.step and _is_near(scene):
			_waiting = scene
	_steps = now


func _is_near(scene: StorySceneData) -> bool:
	var anchor: Node3D = _anchor_of(scene)
	if anchor == null and not scene.anchor.is_empty():
		return false
	var away: Vector3 = player.global_position - Cutscene.scene_point(scene.place, anchor)
	return Vector2(away.x, away.z).length() <= scene.within


# Das eigene Ding, von dem aus die Szene gemessen ist (null = Punkte der Welt).
func _anchor_of(scene: StorySceneData) -> Node3D:
	if scene.anchor.is_empty():
		return null
	for node: Node in get_tree().get_nodes_in_group(scene.anchor):
		if not CampSite.is_foreign(node):
			return node as Node3D
	return null


func _play() -> void:
	var cutscene := Cutscene.new()
	cutscene.anchor = _anchor_of(_waiting)
	cutscene.name = "StoryScene"
	cutscene.data = _waiting
	cutscene.player = player
	_waiting = null
	get_parent().add_child(cutscene)
	get_tree().call_group(StoryPresence.GROUP, &"refresh")  # im Schwarzbild umbauen
