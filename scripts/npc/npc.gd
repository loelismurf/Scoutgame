# Eine Figur, mit der man sprechen kann. Wer sie ist, steht in einer NpcData (data/npcs/).
#
# Ansprechen → Server.request_talk → das Dialogfenster zeigt die Antwort (über Events.dialog_requested).
# Bewegung und Tagesplan kommen in Block C.
class_name Npc
extends StaticBody3D

## Gruppe, über die der Server alle Figuren findet.
const GROUP: StringName = &"npcs"

@export var data: NpcData

@onready var _name_label: Label3D = $NameLabel
@onready var _body: MeshInstance3D = $Visual/Body
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	assert(data != null, "Npc %s: Keine NpcData zugewiesen." % name)
	add_to_group(GROUP)
	_name_label.text = data.display_name
	_interactable.prompt_text = "Mit %s sprechen" % data.display_name
	_interactable.interacted.connect(_on_interacted)
	# Eigene Kopie des Materials, damit jede Figur ihre Farbe bekommt.
	var material := StandardMaterial3D.new()
	material.albedo_color = data.color
	_body.material_override = material


func _on_interacted(user: Node3D) -> void:
	var player := user as Player
	if player == null:
		return
	var talk: TalkResult = Server.request_talk(player.player_id, self)
	if talk != null:
		Events.dialog_requested.emit(talk)
