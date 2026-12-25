# Ein Seil eines Knotens: sein ganzer Weg über das Brett, vom langen Teil bis zum losen Ende.
# x und y liegen auf dem Brett (150 breit, 100 hoch, y nach unten). z ist die Höhe: Das Seil mit dem grösseren z
# liegt vorne. So entsteht das richtige «drüber» und «drunter».
class_name KnotRope
extends Resource

## Der Weg des Seils, locker gelegt.
@export var path: PackedVector3Array = PackedVector3Array()
## Derselbe Weg nach dem Festziehen (gleich viele Punkte). Leer = der Knoten zieht sich nicht zusammen.
@export var tight_path: PackedVector3Array = PackedVector3Array()
## Bis zu diesem Punkt von «path» liegt das Seil schon da, bevor der erste Schritt beginnt.
@export var start_reach: int = 1
@export var color: Color = Color(0.2, 0.5, 0.8)
## Dicke in Bretteinheiten.
@export var width: float = 4.2
