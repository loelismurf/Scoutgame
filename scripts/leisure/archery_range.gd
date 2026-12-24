# Schiessstand: Scheibe, Linie am Boden und der Platz, an dem man steht. Der Ursprung ist die Linie, geschossen wird nach −Z.
# Ausgelöst wird das Fenster ArcheryPanel; die Punkte zählt der Server (LeisureService.request_archery).
class_name ArcheryRange
extends Node3D

const GROUP: StringName = &"archery_ranges"

## Mitte der Scheibe (Kind-Knoten).
@export var bullseye: Marker3D


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.archery_requested.emit(self)


## Hierhin zeigt ein Treffer (Abstand von der Mitte: rechts, oben, in Metern).
func point_on_target(offset: Vector2) -> Vector3:
	return bullseye.global_transform * Vector3(offset.x, offset.y, 0.0)


## Wo die Blicklinie die Scheibe trifft: Abstand von der Mitte; INF, wenn sie daran vorbeischaut.
func offset_of_ray(from: Vector3, direction: Vector3) -> Vector2:
	var hit: Variant = Plane(bullseye.global_basis.z.normalized(), bullseye.global_position).intersects_ray(from, direction)
	if hit == null:
		return Vector2.INF
	var local: Vector3 = bullseye.global_transform.affine_inverse() * (hit as Vector3)
	return Vector2(local.x, local.y)
