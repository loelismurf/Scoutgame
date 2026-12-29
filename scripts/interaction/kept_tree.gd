# Ein Baum, den man nicht fällen darf: Wer davorsteht, kann ihn ansehen und erfährt, warum er stehen bleibt.
# Alle übrigen Bäume der Landschaft lassen sich fällen oder abbrechen (HarvestField).
#
# Verwendet in scenes/world/nature/: tree_beech_old, tree_treehouse und tree_leaf_kept (Dorfplatz).
class_name KeptTree
extends Interactable

## Überschrift der Meldung.
@export var title: String = "Dieser Baum bleibt stehen"
## Warum man ihn nicht fällt.
@export_multiline var message: String = ""


func _ready() -> void:
	super()
	interacted.connect(func(_user: Node3D) -> void: Events.message_requested.emit(title, message))
