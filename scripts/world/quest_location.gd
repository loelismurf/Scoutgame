# Ein Ort für Quest-Ziele «go_to» (z. B. «Erreiche den Aussichtspunkt»).
# Betritt eine Spielerfigur den Bereich, meldet der Ort das dem Server. Das prüft der Server selbst:
# für die eigene Figur (Solo/Host) und für die Figuren der Mitspieler (RemotePlayer). Ein Client
# meldet nichts – sein Server sieht ihn ja ankommen.
# Der Bereich wird über die CollisionShape3D darunter festgelegt.
class_name QuestLocation
extends Area3D

## Alle Quest-Orte sind in dieser Gruppe (z. B. für Quest-Markierungen).
const GROUP: StringName = &"quest_locations"

## Muss zur location_id im Quest-Ziel passen.
@export var location_id: String = ""


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # Ebene 2 «player»
	monitorable = false
	add_to_group(GROUP)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not Network.is_server():
		return
	if body is Player:
		Server.request_reach_location((body as Player).player_id, self)
	elif body is RemotePlayer:
		Server.request_reach_location((body as RemotePlayer).peer_id, self)
