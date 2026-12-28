# Story-Instanzen (Konzept 3.4 «Geschichte und Multiplayer»): Story-Momente, die einen Ort stark verändern,
# spielen in einer eigenen Kopie des Ortes – z. B. «das verwilderte Falkennest». Die öffentliche Welt bleibt,
# wie sie ist.
#
# Technik: Jede Instanz ist eine Szene, die hoch über der Welt (ALTITUDE) in einem eigenen «Platz» (slot)
# aufgebaut wird – ein Platz pro Spieler, der gerade drin ist. Der Server entscheidet (Server.request_enter_instance)
# und baut die Instanz bei sich und beim betroffenen Mitspieler unter gleichem Namen auf, damit Anfragen
# (Benutzen in der Instanz) denselben Pfad haben. Später können Mitglieder einer Spielgruppe dieselbe Instanz teilen.
class_name StoryInstances
extends Node3D

const GROUP: StringName = &"story_instances"
## Instanzen liegen so hoch über dem Tal – kein Gelände, keine Bäume, kein Regen.
const ALTITUDE: float = 600.0
## Abstand zwischen zwei Plätzen.
const SLOT_SPACING: float = 80.0

## Instanz-ID → Szene (im Inspector eintragen).
@export var instance_scenes: Dictionary[String, PackedScene] = {}

# Spieler-ID → {"node": Node3D, "slot": int, "return": WorldPosition, "yaw": float}
var _by_player: Dictionary = {}
# Kennung → Instanz, in der sie vorkommt (instance_with)
var _contents: Dictionary[String, String] = {}


func _ready() -> void:
	add_to_group(GROUP)


## Ist diese Position in einer Instanz?
static func is_instance_position(position: Vector3) -> bool:
	return position.y > ALTITUDE - 100.0


func has_instance(instance_id: String) -> bool:
	return instance_scenes.has(instance_id)


## In welcher Instanz steht etwas mit dieser Kennung (Interactable, TaskSpot)? Leer = in keiner. Für die Wegzeiger.
func instance_with(interaction_id: String) -> String:
	if _contents.is_empty():
		for id: String in instance_scenes:
			var state: SceneState = instance_scenes[id].get_state()
			for node: int in state.get_node_count():
				for property: int in state.get_node_property_count(node):
					if state.get_node_property_name(node, property) == &"interaction_id":
						_contents[state.get_node_property_value(node, property)] = id
	return _contents.get(interaction_id, "")


## Instanz eines Spielers (oder null).
func get_instance_of(player_id: int) -> Node3D:
	var entry: Dictionary = _by_player.get(player_id, {})
	return entry.get("node") as Node3D


## Wohin der Spieler beim Verlassen zurückkommt (und was gespeichert wird, solange er drin ist).
func get_return_position(player_id: int) -> WorldPosition:
	return _by_player.get(player_id, {}).get("return", WorldPosition.new())


func get_return_yaw(player_id: int) -> float:
	return float(_by_player.get(player_id, {}).get("yaw", 0.0))


## Server: Instanz für einen Spieler aufbauen. Gibt den Startpunkt (Marker «Spawn») zurück.
func open_for(player_id: int, instance_id: String, return_position: WorldPosition, return_yaw: float) -> Transform3D:
	close_for(player_id)
	var slot: int = _free_slot()
	var instance: Node3D = _build(instance_id, slot)
	_by_player[player_id] = {"node": instance, "slot": slot, "return": return_position, "yaw": return_yaw,
		"instance_id": instance_id}
	if Network.is_online() and player_id != Server.LOCAL_PLAYER_ID and player_id in multiplayer.get_peers():
		_open_on_client.rpc_id(player_id, instance_id, slot)
	var spawn := instance.get_node_or_null("Spawn") as Node3D
	return spawn.global_transform if spawn != null else instance.global_transform


## Server: Instanz eines Spielers abbauen (beim Verlassen oder wenn er das Spiel verlässt).
func close_for(player_id: int) -> void:
	var entry: Dictionary = _by_player.get(player_id, {})
	if entry.is_empty():
		return
	_by_player.erase(player_id)
	var instance: Node3D = entry["node"]
	if is_instance_valid(instance):
		instance.queue_free()
	if Network.is_online() and player_id != Server.LOCAL_PLAYER_ID and player_id in multiplayer.get_peers():
		_close_on_client.rpc_id(player_id, entry["instance_id"], entry["slot"])


func _free_slot() -> int:
	var used: Array[int] = []
	for entry: Dictionary in _by_player.values():
		used.append(entry["slot"])
	var slot: int = 0
	while slot in used:
		slot += 1
	return slot


func _build(instance_id: String, slot: int) -> Node3D:
	var instance: Node3D = instance_scenes[instance_id].instantiate()
	instance.name = "%s_%d" % [instance_id, slot]
	add_child(instance)
	instance.position = Vector3(slot * SLOT_SPACING, ALTITUDE, 0.0)
	return instance


# Mitspieler: dieselbe Instanz am selben Ort und unter demselben Namen aufbauen.
@rpc("authority", "call_remote", "reliable")
func _open_on_client(instance_id: String, slot: int) -> void:
	if has_instance(instance_id) and get_node_or_null("%s_%d" % [instance_id, slot]) == null:
		_build(instance_id, slot)


@rpc("authority", "call_remote", "reliable")
func _close_on_client(instance_id: String, slot: int) -> void:
	var instance: Node = get_node_or_null("%s_%d" % [instance_id, slot])
	if instance != null:
		instance.queue_free()
