# Tür in eine Story-Instanz (z. B. die verklemmte Tür des verwilderten Falkennests) oder aus ihr hinaus.
# Benutzen schickt eine Anfrage an den Server – der prüft, ob die passende Hauptaufgabe läuft.
class_name InstanceDoor
extends StaticBody3D

const GROUP: StringName = &"instance_doors"

## Welche Instanz (Schlüssel in StoryInstances.instance_scenes). Leer = Ausgang aus der Instanz.
@export var instance_id: String = ""
## Nur betretbar, solange diese Quest läuft (leer = immer).
@export var required_quest: String = ""
## Nur mit diesem Gegenstand im Rucksack betretbar, z. B. dem Hebel (leer = ohne). Er wird nicht verbraucht.
@export var required_item: ItemData
## Text, wenn man (noch) nicht hinein darf.
@export_multiline var closed_text: String = "Die Tür klemmt."


func _ready() -> void:
	add_to_group(GROUP)
	if not required_quest.is_empty():
		Client.quests_changed.connect(_update_look)
		_update_look()


## Tür in die Instanz: Bretter und «Tür aufhebeln» nur sichtbar, solange die Hauptaufgabe läuft –
## alle anderen sehen das normale, offene Heim.
func _update_look() -> void:
	var active: bool = Client.get_state() != null and Client.get_state().quest_log.is_active(required_quest)
	var planks := get_node_or_null("Planks") as Node3D
	if planks != null:
		planks.visible = active
	($Interactable as Interactable).enabled = active


func is_exit() -> bool:
	return instance_id.is_empty()


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Client.use_door(self)
