# Klappt den Deckel einer Truhe auf, wenn jemand sie benutzt, und nach einer Weile wieder zu.
# Reine Anzeige: Was in der Truhe ist und ob eine Aufgabe weitergeht, entscheidet der Server.
class_name ChestLid
extends Node

## Öffnungswinkel in Grad.
@export var open_angle: float = 105.0
## So lange (Sekunden) dauert das Auf- oder Zuklappen.
@export var move_seconds: float = 0.6
## So lange (Sekunden) bleibt der Deckel offen.
@export var open_seconds: float = 2.5
## Der Deckel; sein Drehpunkt liegt an den Scharnieren (tools/blender/buildings/make_chest.py).
@export var lid: Node3D
@export var interactable: Interactable

var _tween: Tween


func _ready() -> void:
	interactable.interacted.connect(func(_user: Node3D) -> void: open())


## Deckel öffnen; läuft die Bewegung schon, beginnt sie von der aktuellen Stellung aus neu.
func open() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(lid, "rotation:x", deg_to_rad(open_angle), move_seconds)
	_tween.tween_interval(open_seconds)
	_tween.tween_property(lid, "rotation:x", 0.0, move_seconds)
