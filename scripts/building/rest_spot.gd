# Ein Ort zum Ausruhen (Sitzbank, Baumstamm am Feuer). Rasten gibt Energie zurück (data/needs/energy.tres,
# rest_amount) – die Anfrage geht an den Server, der prüft, ob man wirklich hier sitzt.
class_name RestSpot
extends StaticBody3D

const GROUP: StringName = &"rest_spots"
## So weit neben der Mitte darf man sitzen (Stuhl: 0).
@export var half_width: float = 0.55
## Überschrift der Meldung.
@export var title: String = "Pause"
## Text der Meldung.
@export_multiline var message: String = "Du setzt dich kurz hin und schaust ins Tal."
## Nur am Feuer: Text, solange dort keines brennt. Leer = message gilt immer.
@export_multiline var message_without_fire: String = ""
## Nur am Feuer: So nah muss die Feuerstelle sein, damit sie wärmt.
@export_range(0.5, 10.0, 0.1, "suffix:m") var fire_radius: float = 4.0


## Kennung für Quest-Ziele «interact», z. B. die Sitze am Lagerfeuer (leer = nur zum Rasten).
@export var interaction_id: String = ""


func _ready() -> void:
	add_to_group(GROUP)
	if not interaction_id.is_empty():
		($Interactable as Interactable).interaction_id = interaction_id


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.message_requested.emit(title, current_message())
		(user as Player).sit_on(seat_for(user.global_position))
		Client.rest(self)


## Der Text der Meldung: Wärmen kann man sich nur, wenn das Feuer auch brennt.
func current_message() -> String:
	return message if message_without_fire.is_empty() or has_fire() else message_without_fire


## Brennt in der Nähe ein Feuer? Es zählt, was diese Person sieht (Campfire.is_lit).
func has_fire() -> bool:
	for fire: Campfire in get_tree().get_nodes_in_group(Campfire.GROUP):
		if fire.is_lit and fire.global_position.distance_to(global_position) <= fire_radius:
			return true
	return false


## Sitzplatz, der dieser Stelle am nächsten ist: Ort am Boden, Blick nach vorn (−Z der Lage = Blickrichtung).
func seat_for(from: Vector3) -> Transform3D:
	var aside: float = clampf(to_local(from).x, -half_width, half_width)
	return global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, PI), Vector3(aside, 0.0, 0.0))
