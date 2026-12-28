# Teilt die gemeinsame Welt mit den Mitspielern (Block B, Woche 7). Hängt in scenes/main/main.tscn.
#
# Der Server meldet allen Clients:
#   - neue Gebäude (Server.building_spawned)        → _receive_building
#   - abgebaute Gebäude (Server.building_removed)    → _receive_building_removed
#   - geänderte Gebäude (Server.building_changed)    → _receive_building_update (Baustelle wächst)
#   - geleerte Sammelpunkte (gather_point_depleted)  → _receive_depleted
#   - gefällte Bäume, Steine, Nachwachsen           → _receive_harvest_state, _receive_harvest_hit
#   - beim Beitreten den ganzen Stand der Welt       → _receive_snapshot
# Clients bauen damit nur nach, was der Server entschieden hat – sie entscheiden nichts selbst.
# Sammelpunkte zählen das Nachwachsen selbst (gleiche Zeit wie auf dem Server); bei Bäumen und Steinen der
# Landschaft meldet der Server jede Wachstumsgrösse (er prüft, ob dort ein Gebäude steht).
class_name WorldSync
extends Node

@export var player_sync: PlayerSync


func _ready() -> void:
	if not Network.is_online() or not Network.is_server():
		return
	Server.building_spawned.connect(_on_building_spawned)
	Server.building_removed.connect(_on_building_removed)
	Server.building_changed.connect(_on_building_changed)
	Server.gather_point_depleted.connect(_on_gather_point_depleted)
	Server.harvest_field().state_changed.connect(_on_harvest_state_changed)
	Server.harvest_field().was_hit.connect(_on_harvest_hit)
	player_sync.player_entered.connect(send_snapshot)


## Server: dem neuen Mitspieler alles schicken, was sich in der Welt verändert hat.
func send_snapshot(peer_id: int) -> void:
	var depleted: Dictionary = {}
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		var seconds_left: float = point.get_respawn_seconds_left()
		if seconds_left > 0.0 and owner.is_ancestor_of(point):
			depleted[owner.get_path_to(point)] = seconds_left
	_receive_snapshot.rpc_id(peer_id, Server.get_buildings_data(), depleted,
		Server.harvest_field().pack_all())


func _on_building_spawned(instance: Node3D, _building: BuildingData) -> void:
	var data: Dictionary = Server.describe_building(instance)
	for peer_id: int in player_sync.get_joined_peers():
		_receive_building.rpc_id(peer_id, data)


func _on_building_removed(object_id: String) -> void:
	for peer_id: int in player_sync.get_joined_peers():
		_receive_building_removed.rpc_id(peer_id, object_id)


func _on_building_changed(instance: Node3D) -> void:
	var data: Dictionary = Server.describe_building(instance)
	for peer_id: int in player_sync.get_joined_peers():
		_receive_building_update.rpc_id(peer_id, data)


func _on_gather_point_depleted(point: GatherPoint) -> void:
	var path: NodePath = owner.get_path_to(point)
	for peer_id: int in player_sync.get_joined_peers():
		_receive_depleted.rpc_id(peer_id, path, point.source.respawn_seconds)


func _on_harvest_state_changed(spot_id: String) -> void:
	var packed: Array = Server.harvest_field().pack_state(spot_id)
	for peer_id: int in player_sync.get_joined_peers():
		_receive_harvest_state.rpc_id(peer_id, spot_id, packed)


func _on_harvest_hit(spot_id: String, progress: float) -> void:
	for peer_id: int in player_sync.get_joined_peers():
		_receive_harvest_hit.rpc_id(peer_id, spot_id, progress)


# --------------------------------------------------------------------------------------------
# Client
# --------------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _receive_snapshot(buildings: Array, depleted: Dictionary, harvested: Dictionary) -> void:
	Server.harvest_field().restore(harvested)
	for data: Variant in buildings:
		if data is Dictionary:
			Server.restore_building(data)
	for path: NodePath in depleted:
		_deplete(path, float(depleted[path]))
	print("WorldSync: Welt vom Server erhalten (%d Gebäude, %d leere Sammelpunkte)." %
		[buildings.size(), depleted.size()])


@rpc("authority", "call_remote", "reliable")
func _receive_building(data: Dictionary) -> void:
	var instance: Node3D = Server.restore_building(data)
	if instance != null:
		# Für Effekte (Aufpoppen) wie beim eigenen Bauen.
		Server.building_spawned.emit(instance, GameData.get_building(String(data["building_id"])))


@rpc("authority", "call_remote", "reliable")
func _receive_building_update(data: Dictionary) -> void:
	var instance: Node3D = Server.find_building(String(data.get("object_id", "")))
	if instance == null:
		return
	instance.set_meta(&"access", String(data.get("access", Permissions.ACCESS_OWNER)))
	if instance is BuildProject:
		(instance as BuildProject).set_project(data.get("project", {}))
	elif instance is HomePlot or instance is HomePiece:
		_update_home(instance, data)
	Server.building_changed.emit(instance)  # offene Fenster nachführen


# Grundstück oder Bauteil: neuer Stand, nach einem Umzug auch ein neuer Ort.
func _update_home(instance: Node3D, data: Dictionary) -> void:
	var place: WorldPosition = WorldPosition.from_list(data.get("position", []))
	var placement := Transform3D(Basis(Vector3.UP, float(data.get("rotation_y", 0.0))), place.scene())
	if instance is HomePlot:
		if not placement.is_equal_approx(instance.global_transform):
			(instance as HomePlot).move_to(placement, place)
		(instance as HomePlot).set_project(data.get("project", {}))
	else:
		WorldPosition.put(instance, place, placement.basis)
		instance.set_meta(HomePiece.META, data.get("project", {}))
		(instance as HomePiece).refresh()


@rpc("authority", "call_remote", "reliable")
func _receive_building_removed(object_id: String) -> void:
	Server.forget_building(object_id)


@rpc("authority", "call_remote", "reliable")
func _receive_harvest_state(spot_id: String, packed: Array) -> void:
	Server.harvest_field().apply_state(spot_id, packed)


@rpc("authority", "call_remote", "unreliable")
func _receive_harvest_hit(spot_id: String, progress: float) -> void:
	Server.harvest_field().show_hit(spot_id, progress)


@rpc("authority", "call_remote", "reliable")
func _receive_depleted(path: NodePath, seconds: float) -> void:
	_deplete(path, seconds)


func _deplete(path: NodePath, seconds: float) -> void:
	var point := owner.get_node_or_null(path) as GatherPoint
	if point != null:
		point.deplete_for(seconds)
