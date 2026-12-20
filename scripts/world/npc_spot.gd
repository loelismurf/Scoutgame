# Ein Treffpunkt für Figuren mit Tagesplan (NpcScheduleEntry.spot_id), z. B. «Bank am Brunnen».
# Die Figur steht genau hier und schaut in die Richtung der blauen Achse (+z) dieses Punkts.
# Liegt in der Welt unter «NpcSpots» (scenes/world/tannental.tscn), Höhe kommt vom Boden.
class_name NpcSpot
extends Marker3D

const GROUP: StringName = &"npc_spots"

@export var spot_id: String = ""


func _ready() -> void:
	add_to_group(GROUP)
