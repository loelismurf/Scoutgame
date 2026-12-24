# Regeln «Darf hier gebaut werden?». Benutzt vom Server (verbindliche Prüfung) und von der
# Bauvorschau (grün/rot) – beide prüfen also genau dasselbe.
class_name BuildRules
extends RefCounted

## Gruppe des Nodes, unter den gebaute Objekte gehängt werden.
const CONTAINER_GROUP: StringName = &"building_container"
## Physik-Ebenen, die einen Bauplatz blockieren: 1 «world» und 2 «player».
const BLOCKING_LAYERS: int = 1 | 2
## Die Prüfbox schwebt so hoch über dem Boden, damit der Boden selbst nicht als Hindernis zählt.
const GROUND_CLEARANCE: float = 0.05


## Das Gebäude, zu dem ein Node gehört (z. B. die Sitzfläche einer Bank), oder null.
## Gebäude erkennt man an der Objekt-ID, die der Server beim Bauen vergibt.
static func find_building(node: Node) -> Node3D:
	while node != null:
		if node.has_meta(&"object_id") and node.get_parent() != null \
				and node.get_parent().is_in_group(CONTAINER_GROUP):
			return node as Node3D
		node = node.get_parent()
	return null


## Gibt "" zurück, wenn gebaut werden darf, sonst den Grund auf Deutsch.
static func check_placement(context: Node3D, building: BuildingData, placement: Transform3D) -> String:
	if not building.anchor.is_empty():
		return _check_anchor(context.get_tree(), building, placement)
	var zone: BuildZone = zone_for(context.get_tree(), building, placement)
	if zone == null:
		return "Hier darf nicht gebaut werden – nur in einer Bauzone." \
			if building.is_allowed_in(BuildZone.Kind.PUBLIC) else "Das stellt man nur auf einem Lagerfeld auf."
	if not building.is_allowed_in(zone.kind):
		return "Das gehört nicht auf ein Lagerfeld." if zone.kind == BuildZone.Kind.CAMP \
			else "Das stellt man nur auf einem Lagerfeld auf."
	if _is_blocked(context.get_world_3d(), building, placement):
		return "Hier ist kein Platz."
	return ""


# Gebäude mit festem Bauplatz (Baumhaus): Platz und Drehung gibt der BuildAnchor vor. Die Prüfbox entfällt,
# denn der Baum selbst steht ja mitten im Gebäude.
static func _check_anchor(tree: SceneTree, building: BuildingData, placement: Transform3D) -> String:
	var anchor: BuildAnchor = BuildAnchor.nearest(
		tree, building.anchor, placement.origin, BuildAnchor.POSITION_TOLERANCE)
	if anchor == null or not anchor.matches(placement):
		return building.anchor_hint
	if anchor.is_occupied():
		return "Hier steht schon ein Bau."
	return ""


## Die Bauzone, in der das ganze Gebäude liegt (oder null): Alle vier Ecken der Grundfläche müssen darin sein.
static func zone_for(tree: SceneTree, building: BuildingData, placement: Transform3D) -> BuildZone:
	var half_x: float = building.footprint.x * 0.5
	var half_z: float = building.footprint.z * 0.5
	var corners: Array[Vector3] = [
		placement * Vector3(-half_x, 0.0, -half_z), placement * Vector3(half_x, 0.0, -half_z),
		placement * Vector3(-half_x, 0.0, half_z), placement * Vector3(half_x, 0.0, half_z),
	]
	for zone: BuildZone in tree.get_nodes_in_group(BuildZone.GROUP):
		var all_inside: bool = true
		for corner: Vector3 in corners:
			if not zone.contains_point(corner):
				all_inside = false
				break
		if all_inside:
			return zone
	return null


static func _is_blocked(world: World3D, building: BuildingData, placement: Transform3D) -> bool:
	var box := BoxShape3D.new()
	box.size = building.footprint
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = BLOCKING_LAYERS
	query.transform = placement.translated_local(
		Vector3(0.0, building.footprint.y * 0.5 + GROUND_CLEARANCE, 0.0))
	return not world.direct_space_state.intersect_shape(query, 1).is_empty()
