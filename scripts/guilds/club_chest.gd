# Vereinskiste: steht auf dem Materiallagerplatz einer Abteilung (GuildPlot) und neben dem Gartentor ihres Pfadiheims.
# Mitglieder legen hier Material hinein (es landet im Materiallager, daraus wird das Pfadiheim gebaut) und zahlen Batzen
# in die Vereinskasse ein. Andere Leute kommen nicht daran – das prüft der Server (DepartmentRegistry).
class_name ClubChest
extends DepartmentStorage

## Materiallagerplatz auf der Abteilungswiese, zu dem die Kiste gehört (leer = sie steht bei einem Pfadiheim).
var plot_id: String = ""
## Besitzerin des Pfadiheims, «department:<id>».
var owner_text: String = ""

@onready var _interactable: Interactable = $Interactable
@onready var _shape: CollisionShape3D = $CollisionShape3D


func serves(department: Department) -> bool:
	if department == null:
		return false
	return department.plot_id == plot_id if not plot_id.is_empty() else owner_text == Permissions.department_owner(department.id)


## Auf einem freien Materiallagerplatz steht noch keine Kiste.
func set_present(present: bool) -> void:
	visible = present
	_interactable.enabled = present
	_shape.disabled = not present


func _on_interactable_interacted(user: Node3D) -> void:
	if not user is Player:
		return
	if serves(Client.get_department()):
		super(user)
	else:
		Client.notified.emit(tr("Diese Vereinskiste gehört einer anderen Abteilung."))
