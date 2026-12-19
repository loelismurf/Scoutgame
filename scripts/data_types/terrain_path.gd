# Ein Weg, eine Strasse oder ein Bach als Linienzug. Das Gelände wird entlang des Weges geglättet;
# ein Bach gräbt zusätzlich eine Rinne. Sichtbar wird der Weg als Band knapp über dem Boden.
class_name TerrainPath
extends Resource

@export var name: String = ""
## Punkte (x, z) in Metern, der Reihe nach.
@export var points: PackedVector2Array = PackedVector2Array()
@export_range(0.5, 20.0, 0.1, "suffix:m") var width: float = 2.0
## Farbfeld der Palette für das Band (z. B. weg, kies). Bei Wasser ohne Bedeutung.
@export var swatch: StringName = &"weg"
## Bach: gräbt eine Rinne dieser Tiefe und zeigt Wasser statt eines Weges.
@export var is_water: bool = false
@export_range(0.0, 10.0, 0.1, "suffix:m") var depth: float = 0.0
## Wie hoch das Band über dem Boden liegt (Schienen etwas höher als ein Weg).
@export_range(0.0, 1.0, 0.01, "suffix:m") var lift: float = 0.1
## Glättet das Gelände entlang des Weges (aus für schmale Zierlinien wie Schienen).
@export var flattens_ground: bool = true
