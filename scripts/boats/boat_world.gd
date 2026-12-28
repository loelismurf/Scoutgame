# Zeigt alle gemieteten Kanus und setzt Figuren hinein. Hängt in scenes/main/main.tscn.
# Wer wo sitzt, sagt der Server (BoatService.world_view → Client.boat_world_changed).
class_name BoatWorld
extends Node3D

@export var player: Player
@export var player_sync: PlayerSync

var _canoes: Dictionary[String, Canoe] = {}


func _ready() -> void:
	WorldPosition.stay_at_zero(self)
	Client.boat_world_changed.connect(refresh)
	player_sync.roster_changed.connect(refresh)
	refresh.call_deferred()


func get_canoe(boat_id: String) -> Canoe:
	return _canoes.get(boat_id)


func refresh() -> void:
	var seen: Dictionary[String, bool] = {}
	for entry: Dictionary in Client.get_boat_world():
		var boat_id: String = entry["id"]
		seen[boat_id] = true
		if not _canoes.has(boat_id):
			_canoes[boat_id] = Canoe.create(boat_id)
			add_child(_canoes[boat_id])
		_canoes[boat_id].show_entry(entry, _visual_of(entry["driver"]), _visual_of(entry["passenger"]))
	for boat_id: String in _canoes.keys():
		if not seen.has(boat_id):
			_canoes[boat_id].show_entry({}, null, null)
			_canoes[boat_id].queue_free()
			_canoes.erase(boat_id)
	if player != null and Network.has_local_player():
		var own: Dictionary = Client.get_own_boat()
		player.set_boat(own, _canoes.get(own.get("id", "")))


func _visual_of(player_id: int) -> PlayerVisual:
	if player_id == 0:
		return null
	if player != null and Network.has_local_player() and player_id == Client.my_id():
		return player.get_visual()
	var avatar: RemotePlayer = player_sync.get_avatar(player_id)
	return avatar.get_node(^"Visual") as PlayerVisual if avatar != null else null
