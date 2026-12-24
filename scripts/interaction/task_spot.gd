# Eine Arbeitsstelle für Quest-Ziele «interact»: Teigtisch, Ofen, Ast auf dem Weg, Abfall am Ufer …
# Benutzen meldet interaction_id an den Server; passt sie zum aktuellen Ziel einer Aufgabe (Job, gute Tat),
# geht die Aufgabe weiter. Aussehen: Kind-Nodes in der Szene (scenes/interactables/task_*.tscn).
class_name TaskSpot
extends StaticBody3D

## Kennung für Quest-Ziele «interact» (muss zur Quest-Datei passen).
@export var interaction_id: String = ""
## Text im Hinweis, z. B. «Teig kneten».
@export var prompt_text: String = "Anpacken"
## Optional: Beschriftung über dem Objekt (leer = keine).
@export var label_text: String = ""
## true = nur zu sehen, solange eine eigene Aufgabe genau darauf wartet (z. B. das ausgerissene Ferkel, das immer
## an einem anderen Ort auftaucht).
@export var only_when_needed: bool = false

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interaction_id = interaction_id
	_interactable.prompt_text = prompt_text
	_interactable.quest_only = true  # Passiert nichts, sagt der Server warum.
	var label := get_node_or_null("Label") as Label3D
	if label != null:
		label.text = label_text
		label.visible = not label_text.is_empty()
	if only_when_needed:
		Client.quests_changed.connect(_show_if_needed)
		_show_if_needed()


func _show_if_needed() -> void:
	var state: PlayerState = Client.get_state()
	var is_needed: bool = false
	if state != null:
		for quest_id: String in state.quest_log.get_active_ids():
			var objective := state.quest_log.get_current_objective(quest_id) as InteractObjective
			is_needed = is_needed or (objective != null and objective.interaction_id == interaction_id)
	visible = is_needed
	_interactable.enabled = is_needed
	process_mode = Node.PROCESS_MODE_INHERIT if is_needed else Node.PROCESS_MODE_DISABLED
