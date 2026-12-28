# Lässt die Szene mit der eigenen Figur mitwandern (siehe WorldPosition). Ist die Figur weit vom Nullpunkt der Szene weg, rückt alles um
# ein Vielfaches von WorldPosition.STEP zurück: Figuren, Häuser, Boden, Kamera. Zueinander bleibt alles gleich, darum sieht man nichts.
#
# Nur so bleiben die Zahlen klein, mit denen Godot zeichnet und Zusammenstösse rechnet, egal wie weit jemand geht.
# Jeder Rechner macht das für sich: Was über das Netz geht, sind Stellen der Welt. Aufgerufen wird es von GameWorld.
class_name WorldShift
extends RefCounted

## So weit (Meter, in x oder z) darf die Figur vom Nullpunkt der Szene weg sein.
const LIMIT: float = WorldPosition.STEP
## So nah an der Mitte des Tannentals liegt der Nullpunkt immer dort, wo er am Anfang war.
const HOME: float = WorldPosition.STEP * 0.5


## Wo der Nullpunkt liegen soll, wenn die Figur hier steht. Unverändert, solange sie nah genug ist (kein Hin und Her).
static func origin_for(place: WorldPosition) -> Vector2:
	if maxf(absf(place.x), absf(place.z)) <= HOME:
		return Vector2.ZERO
	var here: Vector3 = place.scene()
	if maxf(absf(here.x), absf(here.z)) <= LIMIT:
		return WorldPosition.origin
	return Vector2(roundf(place.x / WorldPosition.STEP), roundf(place.z / WorldPosition.STEP)) * WorldPosition.STEP


## Rückt die Szene nach. Danach liegt «origin» im Nullpunkt.
static func move_to(world: GameWorld, origin: Vector2) -> void:
	if origin == WorldPosition.origin:
		return
	var by := Vector3(WorldPosition.origin.x - origin.x, 0.0, WorldPosition.origin.y - origin.y)
	WorldPosition.origin = origin
	world.position = Vector3(-origin.x, 0.0, -origin.y)
	world.reset_physics_interpolation()
	_move_below(world.get_tree().root, false, by, world)
	world.get_tree().call_group(WorldPosition.FOLLOWERS, &"shift_by", by)
	world.streamer.follow_origin()
	world.cover.follow_origin()


# Geht alle Nodes durch. «follows»: Der Eltern-Node ist schon am neuen Ort, die Kinder kommen von selbst mit.
static func _move_below(parent: Node, follows: bool, by: Vector3, world: GameWorld) -> void:
	for node: Node in parent.get_children():
		if node == world.streamer or node == world.cover:
			continue  # hängt an den Ecken der Landstücke und kommt mit der Welt mit
		if node is Viewport and ((node as Viewport).own_world_3d or (node as Viewport).world_3d != null):
			continue  # Vorschaubild mit einer eigenen kleinen Welt
		var body := node as Node3D
		var is_moved: bool = false
		if body == world:
			is_moved = true
		elif body != null and not _stays(body, world):
			is_moved = follows and not body.top_level
			if body.has_meta(WorldPosition.PLACE_META):
				body.global_position = (body.get_meta(WorldPosition.PLACE_META) as WorldPosition).scene()
				is_moved = true
			elif not is_moved:
				body.global_position += by
				body.reset_physics_interpolation()
				is_moved = true
		_move_below(node, is_moved, by, world)


# Behälter im Nullpunkt und alles, was über der Welt hängt (die Hauptszene).
static func _stays(node: Node3D, world: GameWorld) -> bool:
	return node.is_in_group(WorldPosition.ZERO_GROUP) or node.is_ancestor_of(world)
