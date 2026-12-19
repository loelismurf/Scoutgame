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

## Alle Sammelpunkte sind in dieser Gruppe (z. B. für «alle nachwachsen lassen» im Spieltest-Modus).
const GROUP: StringName = &"gather_points"

## Art des Sammelpunkts (z. B. data/gathering/totholz.tres).
@export var source: GatherSourceData

var _available: bool = true
# Zählt jedes Leeren mit. Ein alter Nachwachs-Timer wirkt nur, wenn seither nichts passiert ist.
var _deplete_count: int = 0

@onready var _visual: Node3D = $Visual
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	assert(source != null, "GatherPoint %s: Keine GatherSourceData zugewiesen." % name)
	_interactable.prompt_text = source.prompt_text
	_interactable.interacted.connect(_on_interacted)
	add_to_group(GROUP)


func is_available() -> bool:
	return _available


## Vom Server aufgerufen: Punkt ist leer und wächst nach respawn_seconds nach.
func deplete() -> void:
	_set_available(false)
	_deplete_count += 1
	get_tree().create_timer(source.respawn_seconds).timeout.connect(_on_respawn_timer.bind(_deplete_count))


## Sofort wieder voll (Spieltest-Werkzeug, später evtl. Spielleitung).
func respawn_now() -> void:
	_deplete_count += 1  # laufenden Timer ungültig machen
	_set_available(true)


func _on_respawn_timer(deplete_number: int) -> void:
	if deplete_number == _deplete_count:
		_set_available(true)


func _on_interacted(user: Node3D) -> void:
	var player := user as Player
	if player != null:
		Server.request_gather(player.player_id, self)


func _set_available(value: bool) -> void:
	_available = value
	_visual.visible = value
	_interactable.enabled = value
