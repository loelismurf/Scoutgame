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
## Kreis in der Mitte, in dem nichts wächst (0 = keiner); Wege enden am Rand. Das Pflaster oder der Sand selbst ist
## ein Modell in der Zonen-Szene (Dorfplatz: lw_plaza).
@export_range(0.0, 100.0, 0.5, "suffix:m") var paved_radius: float = 0.0
## So viel liegt das Pflaster über dem Boden. Es hat keine Kollision; Figuren und Tiere werden so weit angehoben.
@export_range(0.0, 0.5, 0.01, "suffix:m") var paved_lift: float = 0.0
## Gehört schon jemandem (Dorf, Lagerplatz eines Gastgebers): Hier baut niemand etwas Eigenes.
@export var reserved: bool = false
