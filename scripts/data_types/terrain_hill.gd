# Ein runder Hügel (positive Höhe) oder eine Mulde (negative Höhe, z. B. für einen See).
# Teil von WorldData. Der Rand läuft weich aus (Kosinus-Form).
class_name TerrainHill
extends Resource

@export var name: String = ""
## Mittelpunkt in Metern (x, z).
@export var center: Vector2 = Vector2.ZERO
@export_range(1.0, 2000.0, 1.0, "suffix:m") var radius: float = 50.0
@export_range(-200.0, 500.0, 0.5, "suffix:m") var height: float = 10.0
## Mulde mit Wasser (See): Wasserspiegel auf dieser Höhe, Ufer bekommt Sandfarbe.
@export var has_water: bool = false
@export var water_level: float = 0.0
