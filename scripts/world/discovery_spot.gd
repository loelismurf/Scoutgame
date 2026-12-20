# Ein Entdeckungsort in der Welt (Bereich um einen Hochsitz, einen Gipfel, einen Steg …).
# Betritt eine Spielerfigur den Bereich, meldet der Ort das dem Server (wie QuestLocation): für die eigene
# Figur (Solo/Host) und für die Figuren der Mitspieler (RemotePlayer). Ein Client meldet nichts.
# Was man entdeckt und wie viel Erfahrung es gibt, steht in der DiscoveryData (data/discoveries/).
#
# Der Bereich ist ein stehender Zylinder mit «radius». Sichtbare Landmarken (Steinmann, Steg …) hängen als
# Kinder darunter (scenes/world/landmarks/). Der Ort gehört zur Gruppe «snap_to_ground».
class_name DiscoverySpot
extends Area3D

## Alle Entdeckungsorte sind in dieser Gruppe (Karte, Tests).
const GROUP: StringName = &"discovery_spots"
## Höhe des Bereichs (reicht vom Boden bis über den Kopf, auch an Hängen).
const AREA_HEIGHT: float = 8.0

@export var discovery: DiscoveryData
## So nah muss man herankommen (Meter).
@export_range(2.0, 30.0, 0.5, "suffix:m") var radius: float = 8.0


func _ready() -> void:
	assert(discovery != null, "DiscoverySpot %s: Keine DiscoveryData zugewiesen." % name)
	collision_layer = 0
	collision_mask = 2  # Ebene 2 «player»
	monitorable = false
	add_to_group(GROUP)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = AREA_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0, 1.0, 0)  # etwas über dem Boden, damit auch Figuren am Hang drin sind
	add_child(collision)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not Network.is_server():
		return
	if body is Player:
		Server.request_discover((body as Player).player_id, self)
	elif body is RemotePlayer:
		Server.request_discover((body as RemotePlayer).peer_id, self)
