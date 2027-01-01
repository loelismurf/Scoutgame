# Sucht für eine rennende Figur die beste Richtung. Eine Wegfindung mit Karte gibt es nicht (E-173).
#
# So geht es: Rundherum werden 16 Richtungen geprüft, dazu die genaue Wunschrichtung. Jede bekommt Punkte:
#   Wunsch   – wie gut passt sie zu dem, was die Figur will? (wish, −1 bis 1; kommt von der Runde)
#   frei     – wie weit kommt man dort, bis ein Baum, eine Wand, ein Steilhang oder tiefes Wasser kommt? (0 bis 1)
#   Schwung  – ein kleiner Bonus für die bisherige Richtung, damit die Figur nicht zappelt
# Die Richtung mit den meisten Punkten gewinnt. Bleibt eine Figur trotzdem hängen, weicht sie zur Seite aus (ChaseFigure).
class_name ChaseSteering
extends RefCounted

const DIRECTIONS: int = 16
## Gewichte: freie Bahn und bisherige Richtung, verglichen mit dem Wunsch.
const FREE_WEIGHT: float = 0.9
const MOMENTUM_WEIGHT: float = 0.2
## Ist weniger als dieser Anteil frei, geht es dort praktisch nicht weiter.
const BLOCKED_BELOW: float = 0.3
const BLOCKED_PENALTY: float = 1.5
## Mit dieser Kugel wird vorausgetastet: etwas breiter als der Körper, und so hoch, dass kleine Stufen nicht stören.
const PROBE_RADIUS: float = 0.42
const PROBE_HEIGHT: float = 0.95
const WORLD_LAYER: int = 1

static var _probe: SphereShape3D = null


## wish: func(direction: Vector3) -> float. free: func(direction: Vector3) -> float. Gibt ZERO zurück, wenn alles verstellt ist.
static func choose(wanted: Vector3, heading: Vector3, wish: Callable, free: Callable) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var best_points: float = -INF
	var is_any_free: bool = false
	for direction: Vector3 in candidates(wanted):
		var share: float = free.call(direction)
		var points: float = float(wish.call(direction)) + share * FREE_WEIGHT + heading.dot(direction) * MOMENTUM_WEIGHT
		if share < BLOCKED_BELOW:
			points -= BLOCKED_PENALTY
		else:
			is_any_free = true
		if points > best_points:
			best_points = points
			best = direction
	return best if is_any_free else Vector3.ZERO


## Die genaue Wunschrichtung und 16 rundherum, alle waagrecht und einen Meter lang.
static func candidates(wanted: Vector3) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var flat := Vector3(wanted.x, 0.0, wanted.z)
	if flat.length_squared() > 0.0001:
		result.append(flat.normalized())
	for index: int in DIRECTIONS:
		result.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * index / DIRECTIONS))
	return result


## Anteil der Strecke (0 bis 1), den die Figur in dieser Richtung gehen kann.
static func free_share(figure: CharacterBody3D, world: GameWorld, config: ChaseConfig, direction: Vector3, reach: float) -> float:
	var from: Vector3 = figure.global_position
	var to: Vector3 = world.ground_position(from + direction * reach)
	if world.water_depth_at(to) > config.max_water_depth:
		return 0.0
	if absf(to.y - from.y) > tan(deg_to_rad(config.max_slope)) * reach + 0.5:
		return 0.0
	if _probe == null:
		_probe = SphereShape3D.new()
		_probe.radius = PROBE_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform = Transform3D(Basis.IDENTITY, from + Vector3.UP * PROBE_HEIGHT)
	query.motion = to - from
	query.collision_mask = WORLD_LAYER
	query.exclude = [figure.get_rid()]
	return figure.get_world_3d().direct_space_state.cast_motion(query)[0]
