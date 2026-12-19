# Infotafel: zeigt beim Benutzen einen Titel und einen Text im HUD.
#
# Ablauf: Kind-Node «Interactable» meldet die Benutzung → diese Datei sendet
# Events.message_requested → das HUD (scripts/ui/hud.gd) zeigt den Text an.
# Titel und Text werden pro Tafel im Inspektor gesetzt (Szene der Testwelt).
extends StaticBody3D

## Überschrift; steht auch auf der Tafel selbst.
@export var title: String = ""
## Text, der beim Lesen erscheint.
@export_multiline var message: String = ""

@onready var _title_label: Label3D = $TitleLabel


func _ready() -> void:
	_title_label.text = title


func _on_interactable_interacted(_user: Node3D) -> void:
	Events.message_requested.emit(title, message)
