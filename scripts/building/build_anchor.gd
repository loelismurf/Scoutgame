# Ein fester Bauplatz für besondere Gebäude, z. B. ein Baumhaus-Baum (Konzept 4.3: «bestimmte Baumhaus-Bäume»).
#
# So funktioniert es:
# - Dieser Node steht in der Welt genau dort, wo das Gebäude hinkommt (Position und Drehung).
# - Der Bauplan nennt in «anchor» die Art des Platzes (data/buildings/baumhaus.tres → "baumhaus_baum").
# - Die Bauvorschau rastet am nächsten freien Platz ein, und BuildRules erlaubt den Bau nur dort –
#   dafür braucht es keine Bauzone.
#
# Benutzt von: scenes/world/nature/tree_treehouse.tscn
class_name BuildAnchor
extends Node3D

## Gruppe, über die die Bauregeln alle Plätze finden.
const GROUP: StringName = &"build_anchors"
## So genau muss ein Bau auf dem Platz sitzen (Meter und Grad) – fängt nur Rundungsfehler ab.
const POSITION_TOLERANCE: float = 0.25
const ANGLE_TOLERANCE_DEG: float = 2.0

## Art des Bauplatzes. Gebäude mit demselben Text in «anchor» passen hierher.
@export var kind: String = ""


func _ready() -> void:
	add_to_group(GROUP)


## Lage des Gebäudes: Position und Drehung dieses Nodes, ohne eine allfällige Vergrösserung.
func placement() -> Transform3D:
	return Transform3D(global_basis.orthonormalized(), global_position)


## Sitzt ein Gebäude mit dieser Lage genau auf dem Platz?
func matches(other: Transform3D) -> bool:
	var own: Transform3D = placement()
	return own.origin.distance_to(other.origin) <= POSITION_TOLERANCE \
		and own.basis.y.dot(other.basis.y) >= cos(deg_to_rad(ANGLE_TOLERANCE_DEG)) \
		and own.basis.z.dot(other.basis.z) >= cos(deg_to_rad(ANGLE_TOLERANCE_DEG))


## Steht hier schon ein Gebäude? (Alle gebauten Objekte hängen am selben Behälter.)
func is_occupied() -> bool:
	for container: Node in get_tree().get_nodes_in_group(BuildRules.CONTAINER_GROUP):
		for building: Node in container.get_children():
			if building is Node3D and building.has_meta(&"object_id") and not building.is_queued_for_deletion() \
					and (building as Node3D).global_position.distance_to(global_position) <= POSITION_TOLERANCE:
				return true
	return false


## Der nächste Platz dieser Art im Umkreis (oder null).
static func nearest(tree: SceneTree, wanted_kind: String, position: Vector3, max_distance: float) -> BuildAnchor:
	var best: BuildAnchor = null
	var best_distance: float = max_distance
	for anchor: BuildAnchor in tree.get_nodes_in_group(GROUP):
		var distance: float = anchor.global_position.distance_to(position)
		if anchor.kind == wanted_kind and distance <= best_distance:
			best = anchor
			best_distance = distance
	return best
