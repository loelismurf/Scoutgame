# Materiallager der Abteilungen auf der Abteilungswiese. Jede Abteilung hat darin ihr eigenes Fach:
# Einlagern darf jedes Mitglied, Entnehmen mit Tageslimit (Materialverantwortliche unbegrenzt).
# Der Server prüft, ob man wirklich hier steht (Gruppe «department_storages»).
class_name DepartmentStorage
extends StaticBody3D


func _ready() -> void:
	add_to_group(DepartmentRegistry.STORAGE_GROUP)


## Dürfen die Mitglieder dieser Abteilung hier einlagern und entnehmen?
func serves(_department: Department) -> bool:
	return true


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.guild_requested.emit("storage")
