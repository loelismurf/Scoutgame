# Findet das beste interaktive Objekt in Reichweite der Spielerfigur.
#
# Funktionsweise: Eine Kugel (Area3D) um die Figur meldet alle Interactables, die sie berührt.
# Davon wird jedes Physik-Bild das passendste gewählt:
#   - das nächste Objekt gewinnt,
#   - Objekte HINTER der Figur zählen aber doppelt so weit weg – was man anschaut, hat Vorrang.
# Das HUD liest «current_target», um den Hinweis «[E] Tafel lesen» anzuzeigen.
#
# Benutzt von: scripts/player/player.gd (ruft try_interact auf), scripts/ui/hud.gd (liest current_target)
class_name Interactor
extends Area3D

## Strafe für Objekte hinter der Figur (2.0 = zählen doppelt so weit entfernt).
const BEHIND_PENALTY: float = 2.0

## Node, dessen Blickrichtung bestimmt, was «vor» der Figur liegt (normalerweise «Visual»).
@export var facing_node: Node3D

## Das aktuell gewählte Objekt oder null, wenn nichts in Reichweite ist.
var current_target: Interactable = null

@onready var _shape: CollisionShape3D = $CollisionShape3D


## Setzt den Erkennungsradius (Wert aus data/balancing/player.tres).
func set_radius(radius: float) -> void:
	var sphere := _shape.shape as SphereShape3D
	sphere.radius = radius


func _physics_process(_delta: float) -> void:
	current_target = _find_best_target()


## Benutzt das aktuell gewählte Objekt – falls es eines gibt.
## Ausschalten, z. B. beim Reiten: Vom Sattel aus benutzt man nichts.
func set_active(is_active: bool) -> void:
	set_physics_process(is_active)
	if not is_active:
		current_target = null


func try_interact() -> void:
	if current_target != null:
		# Die Figur (der Eltern-Node) ist die «benutzende» Person.
		current_target.interact(get_parent() as Node3D)


func _find_best_target() -> Interactable:
	var best: Interactable = null
	var best_score: float = INF
	var facing: Vector3 = -facing_node.global_basis.z

	for area: Area3D in get_overlapping_areas():
		var candidate := area as Interactable
		if candidate == null or not candidate.enabled:
			continue
		if not candidate.is_inside_tree():
			continue  # gerade entfernt (z. B. abgebaut), die Physik meldet es noch einen Moment lang

		var to_candidate: Vector3 = candidate.global_position - global_position
		to_candidate.y = 0.0  # Höhe ignorieren, nur waagrechte Entfernung zählt.
		var distance: float = to_candidate.length()
		var is_behind: bool = distance > 0.01 and facing.dot(to_candidate) < 0.0
		var score: float = distance * BEHIND_PENALTY if is_behind else distance

		if score < best_score:
			best_score = score
			best = candidate
	return best
