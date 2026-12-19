# Eine ebene Fläche für einen Ort (Dorfplatz, Pfadiheim, Lagerwiese …). Innerhalb des Radius ist das
# Gelände genau auf «height», danach läuft es über «falloff» Meter weich in die Umgebung aus.
# Gebäude und Spielobjekte auf einer solchen Fläche stehen garantiert eben.
class_name TerrainPad
extends Resource

@export var name: String = ""
@export var center: Vector2 = Vector2.ZERO
@export_range(1.0, 500.0, 0.5, "suffix:m") var radius: float = 20.0
@export_range(-50.0, 500.0, 0.1, "suffix:m") var height: float = 0.0
@export_range(1.0, 200.0, 1.0, "suffix:m") var falloff: float = 20.0
