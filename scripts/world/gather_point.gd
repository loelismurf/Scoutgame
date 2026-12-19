# Sammelpunkt in der Welt (Totholz, Steinhaufen, Brennnesseln …).
#
# Was man bekommt und wie schnell es nachwächst, steht in der GatherSourceData (data/gathering/).
# Beim Benutzen fragt der Punkt den Server (request_gather); nur der Server legt Gegenstände in den
# Rucksack und ruft danach deplete() auf.
#
# Hinweis Konzept 8.5: Später hat jeder Spieler eigene Sammelpunkt-Zustände. Im Solo-Prototyp gibt es
# nur einen Zustand pro Punkt.
class_name GatherPoint
extends Node3D

## Art des Sammelpunkts (z. B. data/gathering/totholz.tres).
@export var source: GatherSourceData

var _available: bool = true

@onready var _visual: Node3D = $Visual
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	assert(source != null, "GatherPoint %s: Keine GatherSourceData zugewiesen." % name)
	_interactable.prompt_text = source.prompt_text
	_interactable.interacted.connect(_on_interacted)


func is_available() -> bool:
	return _available


## Vom Server aufgerufen: Punkt ist leer und wächst nach respawn_seconds nach.
func deplete() -> void:
	_set_available(false)
	get_tree().create_timer(source.respawn_seconds).timeout.connect(_set_available.bind(true))


func _on_interacted(user: Node3D) -> void:
	var player := user as Player
	if player != null:
		Server.request_gather(player.player_id, self)


func _set_available(value: bool) -> void:
	_available = value
	_visual.visible = value
	_interactable.enabled = value
