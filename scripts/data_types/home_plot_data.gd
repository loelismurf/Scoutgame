# Bauplan für ein Grundstück (data/buildings/grundstueck_*.tres): Pfadiheim einer Abteilung oder Eigenheim.
# Das Grundstück ist selbst ein gebautes Objekt (HomePlot) – so wird es wie jedes Gebäude gespeichert und verteilt.
class_name HomePlotData
extends BuildingData

enum Kind { CLUB, HOME }

@export var kind: Kind = Kind.HOME
## Kantenlänge in Feldern zu 2 m (gerade Zahl).
@export_range(4, 20, 2) var cells: int = 8
## Kantenlänge von Grundstücken aus älteren Spielständen (dort steht keine Grösse). Sie wachsen beim Umziehen.
@export_range(4, 20, 2) var first_cells: int = 8
## So viele Batzen kostet es zusätzlich zum Material. Beim Pfadiheim zahlt die Vereinskasse.
@export var cash_cost: int = 0


func side() -> float:
	return cells * HomeGrid.CELL


func create_instance() -> Node3D:
	return HomePlot.new()
