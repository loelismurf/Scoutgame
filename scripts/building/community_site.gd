# Fester Platz für einen Bau des ganzen Tals (z. B. die Hängebrücke, Kapitel 5): Hier legt der Server beim Start die
# Baustelle an, falls sie im Spielstand noch fehlt. Sie gehört der Welt, alle dürfen mithelfen, niemand kann sie abreissen.
# Der Stand wird wie bei jedem Gebäude gespeichert und an Mitspieler geschickt (BuildProject, ProjectService).
class_name CommunitySite
extends Marker3D

## Der Bauplan (data/buildings/, mit community = true).
@export var building: BuildingData


func _ready() -> void:
	if Network.is_server():
		_place.call_deferred()  # erst nach dem Laden des Spielstands und wenn der Platz auf dem Boden steht


func _place() -> void:
	if is_inside_tree():
		Server.place_community_building(building, global_transform)
