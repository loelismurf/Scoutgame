# Raum für eine Szene der Geschichte, gebaut aus den Bauteilen der Heime (z. B. der Estrich bei Tante Vreni).
#
# Der Plan ist eine Liste [Element, x, y, z, Grad] wie bei den fertigen Bauplänen; tools/data/make_heim_blueprints.py schreibt ihn.
# Die Teile sind nur Ausstattung: Man kann dagegenstossen, aber nichts daran benutzen oder abbauen.
class_name StoryRoom
extends Node3D

@export_file("*.json") var plan: String = ""


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(plan))
	for entry: Array in data["pieces"]:
		var piece: HomePiece = HomePiece.create(GameData.homes.get_element(entry[0]))
		piece.is_usable = false
		piece.position = Vector3(entry[1], entry[2], entry[3])
		piece.rotation.y = deg_to_rad(entry[4])
		add_child(piece)
