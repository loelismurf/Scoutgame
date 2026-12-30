# Materiallager der Abteilungen auf der Abteilungswiese. Jede Abteilung ohne Pfadiheim hat darin ihr eigenes Fach (mit
# Pfadiheim ist der Materiallagerplatz dort, siehe ClubChest):
# Einlagern darf jedes Mitglied, Entnehmen mit Tageslimit (Materialverantwortliche unbegrenzt).
# Der Server prüft, ob man wirklich hier steht (Gruppe «department_storages»).
class_name DepartmentStorage
extends StaticBody3D


func _ready() -> void:
	add_to_group(DepartmentRegistry.STORAGE_GROUP)


## Dürfen die Mitglieder dieser Abteilung hier einlagern und entnehmen?
func serves(department: Department) -> bool:
	return department == null or HomeService.plot_of(get_tree(), Permissions.department_owner(department.id)) == null


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player and not serves(Client.get_department()):
		Client.notified.emit(tr("Euer Materiallagerplatz ist beim Pfadiheim. Geh dort zur Vereinskiste."))
	elif user is Player:
		Events.guild_requested.emit("storage")
