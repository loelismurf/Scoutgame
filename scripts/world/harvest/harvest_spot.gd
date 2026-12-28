# Ein abbaubares Objekt der Landschaft (Baum, Stein) in einer geladenen Zone. Der WorldStreamer legt es an.
# Es kennt nur, wo das Objekt steht und wie es gezeichnet wird. Ob es gefällt ist, weiss das HarvestField.
class_name HarvestSpot
extends RefCounted

## Feste Kennung «Startwert der Schicht:Zelle x:Zelle z» – auf Server und Clients gleich.
var id: String = ""
var data: HarvestData
## Szene des Objekts (für den gefällten Baum als eigenes Objekt).
var scene: PackedScene
## Standort ab der Ecke der Zone, mit Drehung und voller Grösse.
var transform: Transform3D
## Ecke der Zone (x, z), gemessen ab der Mitte der Welt.
var corner: Vector2
## Stamm-Kollision oder null. Sie entsteht erst, wenn jemand in die Nähe kommt (ZoneCollision).
var shape: CollisionShape3D

var _is_solid: bool = true
# So wurde das Objekt zuletzt gezeichnet (nur wenn es nicht mehr aussieht wie am Anfang).
var _basis: Basis
var _is_changed: bool = false

# Hier wird das Objekt gezeichnet: Einträge [MultiMesh, Nummer darin, Mittelpunkt des Blocks].
var _drawings: Array[Array] = []


## Wo das Objekt gerade in der Szene steht.
func place() -> Vector3:
	return transform.origin + Vector3(corner.x - WorldPosition.origin.x, 0.0, corner.y - WorldPosition.origin.y)


## Feld (Seitenlänge «size»), in dem das Objekt steht, gezählt ab der Mitte der Welt. Es ändert sich nie, auch wenn die Szene nachrückt.
func cell(size: float) -> Vector2i:
	return Vector2i(floori((corner.x + transform.origin.x) / size), floori((corner.y + transform.origin.z) / size))


func add_drawing(multimesh: MultiMesh, index: int, center: Vector3) -> void:
	_drawings.append([multimesh, index, center])
	if _is_changed:  # die Zeichnung kam erst, nachdem der Baum gefällt wurde
		multimesh.set_instance_transform(index, Transform3D(_basis, transform.origin - center))


## Zeichnet das Objekt in dieser Grösse (0 = unsichtbar) und auf Wunsch leicht geneigt (Wackeln).
func draw(scale: float, tilt: Basis = Basis.IDENTITY) -> void:
	var basis: Basis = tilt * transform.basis.scaled(Vector3.ONE * maxf(scale, 0.0001))
	_basis = basis
	_is_changed = true
	for drawing: Array in _drawings:
		(drawing[0] as MultiMesh).set_instance_transform(drawing[1],
			Transform3D(basis, transform.origin - (drawing[2] as Vector3)))


## Der Stamm ist jetzt da. Ist der Baum schon gefällt, bleibt er durchlässig.
func set_shape(node: CollisionShape3D) -> void:
	shape = node
	shape.disabled = not _is_solid


func set_solid(solid: bool) -> void:
	_is_solid = solid
	if is_instance_valid(shape):
		shape.set_deferred(&"disabled", not solid)
