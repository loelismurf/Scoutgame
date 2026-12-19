# Plausibilitätsprüfung der Bewegung (Technik 9.6): Der Client bewegt seine Figur selbst, der Server
# prüft nur, ob die gemeldete Strecke in der vergangenen Zeit überhaupt zu schaffen war.
# Fallen darf man beliebig tief, nach oben und zur Seite höchstens Renn-Tempo plus Reserve.
# Werte: speed_tolerance_factor und distance_tolerance in data/balancing/network.tres.
class_name MovementCheck
extends RefCounted


## Ist der Schritt von «from» nach «to» in «elapsed» Sekunden möglich?
static func is_plausible(from: Vector3, to: Vector3, elapsed: float, max_speed: float,
		config: NetworkConfig) -> bool:
	var allowed: float = max_speed * config.speed_tolerance_factor * maxf(elapsed, 0.0) \
		+ config.distance_tolerance
	var horizontal: float = Vector2(to.x - from.x, to.z - from.z).length()
	var rise: float = to.y - from.y
	return horizontal <= allowed and rise <= allowed
