# Findet Tiere auf einem Bild: nah genug, gross genug, nicht am Rand und nicht verdeckt. Werte: data/balancing/photo.tres.
class_name PhotoSubjects
extends RefCounted

## Tiere (Animal und AnimalStand) sind in dieser Gruppe und haben ein Feld «data».
const GROUP: StringName = &"photo_animals"
const WORLD_LAYER: int = 1
## So nah am Tier darf der Sichtstrahl enden (sein eigener Körper zählt nicht als Hindernis).
const OWN_BODY: float = 1.6


## IDs der Tierarten im Bild, das grösste zuerst.
static func find(camera: Camera3D) -> Array[String]:
	var config: PhotoConfig = GameData.photo
	var screen: Vector2 = camera.get_viewport().get_visible_rect().size
	var sizes: Dictionary[String, float] = {}
	for node: Node in camera.get_tree().get_nodes_in_group(GROUP):
		var animal := node as Node3D
		if not animal.is_visible_in_tree() or animal.global_position.distance_to(camera.global_position) > config.animal_distance:
			continue
		var tall: float = _height_of(animal)
		var middle: Vector3 = animal.global_position + Vector3.UP * tall * 0.5
		if camera.is_position_behind(middle):
			continue
		var spot: Vector2 = camera.unproject_position(middle) / screen
		if not Rect2(Vector2.ZERO, Vector2.ONE).grow(-config.edge).has_point(spot):
			continue
		var share: float = tall / (2.0 * camera.global_position.distance_to(middle) * tan(deg_to_rad(camera.fov * 0.5)))
		if share < config.animal_min_size or _is_hidden(camera, middle):
			continue
		var id: String = (animal.get("data") as AnimalData).id
		sizes[id] = maxf(sizes.get(id, 0.0), share)
	var result: Array[String] = sizes.keys()
	result.sort_custom(func(a: String, b: String) -> bool: return sizes[a] > sizes[b])
	return result


static func _height_of(animal: Node3D) -> float:
	var tall: float = 0.0
	for mesh: Node in animal.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).get_aabb()
		tall = maxf(tall, box.end.y - animal.global_position.y)
	return tall


static func _is_hidden(camera: Camera3D, middle: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, middle, WORLD_LAYER)
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and (hit["position"] as Vector3).distance_to(middle) > OWN_BODY
