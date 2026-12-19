# Ein grossflächiger Anstieg in eine Richtung, z. B. «nach Norden steigt das Gelände zu den Bergen an».
# Zwischen start und end (Abstand entlang der Richtung, gemessen vom Weltmittelpunkt) steigt das Gelände
# weich um «height» an; dahinter bleibt es oben.
class_name TerrainRamp
extends Resource

@export var name: String = ""
## Richtung des Anstiegs (x, z), z. B. (0, −1) = nach Norden.
@export var direction: Vector2 = Vector2(0, -1)
@export var start: float = 100.0
@export var end: float = 500.0
@export_range(-500.0, 1000.0, 1.0, "suffix:m") var height: float = 50.0
