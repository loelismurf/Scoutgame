# Infotafel (und andere Dinge zum Anschauen): zeigt beim Benutzen einen Titel und einen Text im HUD.
#
# Ablauf: Kind-Node «Interactable» meldet die Benutzung → diese Datei sendet
# Events.message_requested → das HUD (scripts/ui/hud.gd) zeigt den Text an.
# Titel und Text werden pro Tafel im Inspektor gesetzt (Szene der Testwelt).
extends StaticBody3D

## Überschrift; steht auch auf der Tafel selbst.
@export var title: String = ""
## Text, der beim Lesen erscheint.
@export_multiline var message: String = ""
## Optional: Kennung für Quest-Ziele «interact» (z. B. «aussichtstafel»).
@export var quest_interaction_id: String = ""

# Schrift auf der Tafel – fehlt bei Dingen, die man nur anschaut (z. B. Nähtisch).
@onready var _title_label: Label3D = get_node_or_null(^"TitleLabel")
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	if _title_label != null:
		_title_label.text = title
	_interactable.interaction_id = quest_interaction_id


func _on_interactable_interacted(_user: Node3D) -> void:
	Events.message_requested.emit(title, message)
