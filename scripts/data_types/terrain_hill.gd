# Ein runder Hügel (positive Höhe) oder eine Mulde (negative Höhe, z. B. für einen See).
# Teil von WorldData. Der Rand läuft weich aus (Kosinus-Form).
class_name TerrainHill
extends Resource

## Anteil des Radius, in dem das tiefe Becken liegt.
const BASIN_SHARE: float = 0.62

@export var name: String = ""
## Mittelpunkt in Metern (x, z).
@export var center: Vector2 = Vector2.ZERO
@export_range(1.0, 2000.0, 1.0, "suffix:m") var radius: float = 50.0
@export_range(-200.0, 500.0, 0.5, "suffix:m") var height: float = 10.0
## Mulde mit Wasser (See): Wasserspiegel auf dieser Höhe, Ufer bekommt Sandfarbe.
@export var has_water: bool = false
@export var water_level: float = 0.0
## So viel tiefer ist die Mitte des Sees zusätzlich (innerhalb BASIN_SHARE des Radius). Das Ufer bleibt, wo es ist.
@export_range(0.0, 50.0, 0.5, "suffix:m") var basin_depth: float = 0.0
