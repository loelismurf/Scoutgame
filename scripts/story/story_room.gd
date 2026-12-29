# Raum oder Haus aus den Bauteilen der Heime: der Estrich bei Tante Vreni, die Häuser der Fuchsenrüti.
#
# Der Plan ist eine Liste [Element, x, y, z, Grad] wie bei den fertigen Bauplänen; tools/data/make_heim_blueprints.py schreibt ihn.
# Die Teile sind nur Ausstattung: Man kann dagegenstossen, aber nichts daran benutzen oder abbauen.
class_name StoryRoom
extends Node3D

@export_file("*.json") var plan: String = ""
## Tauscht Stile und Farben aus, z. B. {"natur": "rot", "schindel": "moos"}: So sieht derselbe Bauplan jedes Mal anders aus.
@export var swaps: Dictionary[String, String] = {}
## Nur so viele Teile aufstellen, z. B. für einen Rohbau (0 = alle).
@export var piece_limit: int = 0
## Ab dieser Entfernung (Meter) unsichtbar (0 = nie).
@export var seen_to: float = 0.0


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(plan))
	var entries: Array = data["pieces"]
	for entry: Array in entries.slice(0, piece_limit) if piece_limit > 0 else entries:
		var piece: HomePiece = HomePiece.create(GameData.homes.get_element(_swapped(entry[0])))
		piece.is_usable = false
		piece.position = Vector3(entry[1], entry[2], entry[3])
		piece.rotation.y = deg_to_rad(entry[4])
		add_child(piece)
		if seen_to > 0.0:
			for mesh: Node in piece.find_children("*", "MeshInstance3D", true, false):
				var visual := mesh as MeshInstance3D
				visual.visibility_range_end = minf(visual.visibility_range_end, seen_to) if visual.visibility_range_end > 0.0 else seen_to


func _swapped(element_id: String) -> String:
	var parts: PackedStringArray = element_id.split("_")
	for index: int in parts.size():
		parts[index] = swaps.get(parts[index], parts[index])
	return "_".join(parts)
