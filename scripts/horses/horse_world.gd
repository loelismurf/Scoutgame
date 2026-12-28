# Zeigt alle Pferde, die draussen sind: wartende Pferde und Pferde unter Figuren. Hängt in scenes/main/main.tscn.
# Was draussen ist, sagt der Server (HorseService.world_view → Client.horse_world_changed).
class_name HorseWorld
extends Node3D

const GROUP: StringName = &"horse_world"

@export var player: Player
@export var player_sync: PlayerSync

var _waiting: Dictionary[String, WaitingHorse] = {}


func _ready() -> void:
	WorldPosition.stay_at_zero(self)
	add_to_group(GROUP)
	Client.horse_world_changed.connect(refresh)
	Client.horses_changed.connect(_refresh_rights)
	player_sync.roster_changed.connect(refresh)
	refresh.call_deferred()


func refresh() -> void:
	var riders: Dictionary[int, Dictionary] = {}
	for entry: Dictionary in Client.get_horse_world():
		if int(entry["rider"]) != 0:
			riders[int(entry["rider"])] = entry
	# Zuerst auf- und absteigen, dann die Pferde hinstellen: Sonst stünde beim Absteigen schon das Pferd im Weg.
	if player != null and Network.has_local_player():
		player.set_horse(riders.get(Client.my_id(), {}))
	for peer_id: int in player_sync.get_avatar_ids():
		player_sync.get_avatar(peer_id).set_horse(riders.get(peer_id, {}))
	var seen: Dictionary[String, bool] = {}
	for entry: Dictionary in Client.get_horse_world():
		if int(entry["rider"]) != 0:
			continue
		seen[entry["id"]] = true
		if _waiting.has(entry["id"]):
			_waiting[entry["id"]].refresh(entry)
		else:
			_waiting[entry["id"]] = WaitingHorse.create(entry)
			add_child(_waiting[entry["id"]])
	for horse_id: String in _waiting.keys():
		if not seen.has(horse_id):
			_waiting[horse_id].queue_free()
			_waiting.erase(horse_id)


## Das eigene Pferd, das neben diesem Ort wartet (leer = keines).
func own_horse_near(place: Vector3) -> String:
	for horse_id: String in _waiting:
		if _waiting[horse_id].global_position.distance_to(place) <= GameData.riding.mount_reach and Client.get_horse(horse_id) != null:
			return horse_id
	return ""


func _refresh_rights() -> void:
	for horse: WaitingHorse in _waiting.values():
		horse.refresh_rights()
	if player != null:
		player.refresh_horse()
