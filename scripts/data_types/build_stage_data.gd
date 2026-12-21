# Eine Etappe eines Bauprojekts (z. B. Waldhütte: Fundament → Rahmen → Wände → Dach).
# Erst wird das Material gebracht, dann wird gearbeitet (Arbeitsschritte an der Baustelle).
# Steht in BuildingData.stages (data/buildings/*.tres).
class_name BuildStageData
extends Resource

@export var display_name: String = ""
## Was man beim Mitarbeiten tut, z. B. «Steine setzen».
@export var work_text: String = ""
## Material für diese Etappe.
@export var costs: Array[ItemAmount] = []
## So viele Arbeitsschritte braucht die Etappe, wenn das Material da ist.
@export var work_steps: int = 5
## Knoten in der Gebäudeszene, der nach dieser Etappe sichtbar wird, z. B. «Model/Stage1_Foundation»
## (Objekt im Blender-Modell).
@export var part_node: String = ""
