# Ein Lagerfeld auf der Lagerwiese (bauen.md 2.7): eine Bauzone, die der Server einem laufenden Lager zuteilt.
# Hier stehen Zelte, Lagertor, Fahnenmast und andere Lagerbauten – nur bis zum Abschluss des Lagers.
# Wem das Feld gerade gehört, steht im Lagerzustand (CampState.field); vergeben wird es von CampFields.
class_name CampField
extends BuildZone

const FIELD_GROUP: StringName = &"camp_fields"

## Nummer auf dem Schild. Jedes Feld braucht eine eigene, ab 1 (0 heisst im Lagerzustand «kein Feld»).
@export var number: int = 1

@onready var _sign_label: Label3D = $Sign/Label


func _ready() -> void:
	super()
	add_to_group(FIELD_GROUP)
	kind = Kind.CAMP
	Client.needs_changed.connect(_update_sign)
	_update_sign()


## Das Feld mit dieser Nummer (oder null).
static func find(tree: SceneTree, wanted: int) -> CampField:
	for field: CampField in tree.get_nodes_in_group(FIELD_GROUP):
		if field.number == wanted:
			return field
	return null


func _update_sign() -> void:
	var state: PlayerState = Client.get_state()
	var is_mine: bool = state != null and state.camp.field == number
	_sign_label.text = tr("Lagerfeld %d\ndein Lager") % number if is_mine else tr("Lagerfeld %d") % number
