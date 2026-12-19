# Laterne: lässt sich an- und ausschalten. Wird auch für Feuerstellen benutzt (andere Texte).
# Erwartet die Kind-Nodes «Light», «Glow» und «Interactable».
#
# Der Zustand ist reine Darstellung (kein Spielstand), deshalb wird er hier direkt geändert.
# Objekte, die den Spielstand ändern (z. B. Holz sammeln), schicken später eine Anfrage an die Spiellogik.
extends StaticBody3D

## Brennt die Laterne beim Start?
@export var is_lit: bool = true
## Hinweistext, wenn die Laterne brennt.
@export var prompt_when_lit: String = "Laterne löschen"
## Hinweistext, wenn die Laterne aus ist.
@export var prompt_when_unlit: String = "Laterne anzünden"
## Optional: Kennung für Quest-Ziele «interact» (z. B. «feuerschale_falkennest»).
@export var quest_interaction_id: String = ""
## Optional: Sicherheitshinweis beim ersten Anzünden (ID aus data/safety_hints/, z. B. «feuer»).
@export var safety_hint_id: String = ""

@onready var _light: OmniLight3D = $Light
@onready var _glow: MeshInstance3D = $Glow
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interaction_id = quest_interaction_id
	_apply_state()


func _on_interactable_interacted(user: Node3D) -> void:
	is_lit = not is_lit
	_apply_state()
	if is_lit and user is Player:
		SafetyHints.show_once(safety_hint_id)


func _apply_state() -> void:
	_light.visible = is_lit
	_glow.visible = is_lit
	_interactable.prompt_text = prompt_when_lit if is_lit else prompt_when_unlit
