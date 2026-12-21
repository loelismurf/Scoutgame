# Ein abbaubares Objekt der Landschaft (Baum, Stein) in einer geladenen Zone. Der WorldStreamer legt es an.
# Es kennt nur, wo das Objekt steht und wie es gezeichnet wird. Ob es gefällt ist, weiss das HarvestField.
class_name HarvestSpot
extends RefCounted

## Feste Kennung «Startwert der Schicht:Zelle x:Zelle z» – auf Server und Clients gleich.
var id: String = ""
var data: HarvestData
## Szene des Objekts (für den gefällten Baum als eigenes Objekt).
var scene: PackedScene
## Standort in der Welt mit Drehung und voller Grösse.
var transform: Transform3D
## Stamm-Kollision oder null.
var shape: CollisionShape3D

# Hier wird das Objekt gezeichnet: Einträge [MultiMesh, Nummer darin, Mittelpunkt des Blocks].
var _drawings: Array[Array] = []


func add_drawing(multimesh: MultiMesh, index: int, center: Vector3) -> void:
	_drawings.append([multimesh, index, center])


## Zeichnet das Objekt in dieser Grösse (0 = unsichtbar) und auf Wunsch leicht geneigt (Wackeln).
func draw(scale: float, tilt: Basis = Basis.IDENTITY) -> void:
	var basis: Basis = tilt * transform.basis.scaled(Vector3.ONE * maxf(scale, 0.0001))
	for drawing: Array in _drawings:
		(drawing[0] as MultiMesh).set_instance_transform(drawing[1],
			Transform3D(basis, transform.origin - (drawing[2] as Vector3)))


func set_solid(solid: bool) -> void:
	if is_instance_valid(shape):
		shape.set_deferred(&"disabled", not solid)
