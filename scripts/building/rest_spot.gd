# Ein Ort zum Ausruhen (Sitzbank, Baumstamm am Feuer). Rasten gibt Energie zurück (data/needs/energy.tres,
# rest_amount) – die Anfrage geht an den Server, der prüft, ob man wirklich hier sitzt.
class_name RestSpot
extends StaticBody3D

const GROUP: StringName = &"rest_spots"
## So weit neben der Mitte darf man sitzen (Meter).
const SEAT_HALF_WIDTH: float = 0.55

## Überschrift der Meldung.
@export var title: String = "Pause"
## Text der Meldung.
@export_multiline var message: String = "Du setzt dich kurz hin und schaust ins Tal."


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.message_requested.emit(title, message)
		(user as Player).sit_on(seat_for(user.global_position))
		Client.rest(self)


## Sitzplatz, der dieser Stelle am nächsten ist: Ort am Boden, Blick nach vorn (−Z der Lage = Blickrichtung).
func seat_for(from: Vector3) -> Transform3D:
	var aside: float = clampf(to_local(from).x, -SEAT_HALF_WIDTH, SEAT_HALF_WIDTH)
	return global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, PI), Vector3(aside, 0.0, 0.0))
