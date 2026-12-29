# Zeigt alles darunter nur zwischen zwei Punkten der Geschichte: Geröll, bis man es weggeräumt hat, Kinder bei der ersten
# Übung, die geschmückte Wiese beim Sternenlager. Jede Spielerin und jeder Spieler sieht den eigenen Stand.
# Ausgeblendetes hat auch keine Kollision. Orte dazu: scenes/story/kapitel_*.tscn (tools/world/make_story_places.py).
class_name StoryPresence
extends Node3D

## Ab dieser Aufgabe zu sehen (leer = von Anfang an) …
@export var from_quest: String = ""
## … genauer: ab diesem Ziel der Aufgabe (0 = sobald sie läuft, 99 = wenn sie erledigt ist).
@export var from_step: int = 0
## Bis zu dieser Aufgabe zu sehen (leer = für immer) …
@export var until_quest: String = ""
## … genauer: bis dieses Ziel an der Reihe ist (99 = bis sie erledigt ist).
@export var until_step: int = 99
## Erst zu sehen, wenn man so nah herankommt (Meter), z. B. eine Figur, die sich dazusetzt. 0 = egal, wo man ist.
@export var starts_within: float = 0.0
## Danach bleibt es noch, bis man so viele Meter weggegangen ist (damit das Fest nicht mitten im Feiern verschwindet). 0 = gleich weg.
@export var lingers_within: float = 0.0
## Diese Figuren (NpcData.id) sind hier unten noch einmal da: Ihr Doppel im Dorf ist so lange ausgeblendet.
@export var replaces_npcs: Array[String] = []

const GROUP: StringName = &"story_presences"

var _shown: bool = false
var _timer: float = 0.0
# Die Doppel im Dorf, die so lange ausgeblendet sind.
var _villagers: Array[Npc] = []


func _ready() -> void:
	add_to_group(GROUP)
	Client.quests_changed.connect(refresh)
	_start.call_deferred()  # erst, wenn die Figuren im Dorf auch da sind


func _start() -> void:
	if not is_inside_tree():
		return
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id in replaces_npcs and not _belongs_to_story(npc):
			_villagers.append(npc)
	refresh()


# Der Taufplatz verschwindet nach dem Lager ganz: Die Doppel kommen zurück.
func _exit_tree() -> void:
	_shown = false
	for npc: Npc in _known_villagers():
		if npc.is_inside_tree():
			npc.set_away(&"story", _is_replaced(npc.data.id))


# Ohne die, die es nicht mehr gibt (z. B. Luca auf einem Lagerplatz, der umgezogen ist).
func _known_villagers() -> Array[Npc]:
	_villagers.assign(_villagers.filter(func(npc: Variant) -> bool: return is_instance_valid(npc)))
	return _villagers


func refresh() -> void:
	if not is_inside_tree() or StoryScenes.is_waiting(get_tree()):
		return
	var state: PlayerState = Client.get_state()
	var present: bool = false
	if state != null:
		present = (from_quest.is_empty() or is_reached(state.quest_log, from_quest, from_step)) \
			and not (not until_quest.is_empty() and is_reached(state.quest_log, until_quest, until_step))
	if starts_within > 0.0 and not _shown and not _is_player_within(starts_within):
		present = false
	present = present or (_shown and _is_player_within(lingers_within))
	var changed: bool = present != _shown
	_shown = present
	_show(self, present)
	if starts_within > 0.0:  # selbst wach bleiben, um zu sehen, ob jemand kommt
		process_mode = Node.PROCESS_MODE_INHERIT
		for child: Node in get_children():
			_show(child as Node3D, present)
	for npc: Npc in _known_villagers():
		npc.set_away(&"story", _is_replaced(npc.data.id))
	if changed:  # «!» nur über Figuren, die man sieht
		get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED | SceneTree.GROUP_CALL_UNIQUE, QuestMarkers.GROUP, &"refresh")


func _belongs_to_story(npc: Npc) -> bool:
	return get_tree().get_nodes_in_group(GROUP).any(func(other: StoryPresence) -> bool: return other.is_ancestor_of(npc))


# Steht diese Figur gerade anderswo in einer Szene der Geschichte?
func _is_replaced(npc_id: String) -> bool:
	return get_tree().get_nodes_in_group(GROUP).any(func(other: StoryPresence) -> bool:
		return other._shown and npc_id in other.replaces_npcs)


# Nur nötig, wenn es auf die Nähe ankommt: schauen, ob man inzwischen gekommen oder weggegangen ist.
func _process(delta: float) -> void:
	_timer += delta
	if (lingers_within > 0.0 or starts_within > 0.0) and _timer > 1.0:
		_timer = 0.0
		refresh()


func _is_player_within(meters: float) -> bool:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	return meters > 0.0 and player != null and player.global_position.distance_to(global_position) < meters


## Ist die Aufgabe bei diesem Ziel angekommen oder schon weiter?
static func is_reached(quest_log: QuestLog, quest_id: String, step: int) -> bool:
	return quest_log.has_reached(quest_id, step)


static func _show(node: Node3D, present: bool) -> void:
	node.visible = present
	node.process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED
