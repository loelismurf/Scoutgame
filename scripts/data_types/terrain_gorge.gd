# Eine Schlucht: gräbt entlang eines Linienzugs einen tiefen Einschnitt mit flachem Boden und steilen Wänden ins Gelände.
# Die Tiefe geht gleichmässig von «depth_start» (erster Punkt) zu «depth_end» (letzter Punkt) über. Die Felswände sind
# ein eigenes Modell (tools/blender/places/make_gorge.py), das genau in diese Form passt.
class_name TerrainGorge
extends Resource

@export var name: String = ""
## Punkte (x, z) der Mittellinie, der Reihe nach.
@export var points: PackedVector2Array = PackedVector2Array()
## Bis zu diesem Abstand von der Mitte ist der Boden ganz unten.
@export_range(1.0, 50.0, 0.5, "suffix:m") var floor_half_width: float = 7.0
## Ab diesem Abstand ist das Gelände wieder auf normaler Höhe.
@export_range(1.0, 60.0, 0.5, "suffix:m") var rim_half_width: float = 11.0
@export_range(0.0, 60.0, 0.1, "suffix:m") var depth_start: float = 10.0
@export_range(0.0, 60.0, 0.1, "suffix:m") var depth_end: float = 1.0
