# Alle Figuren daneben (in derselben Gruppe) klatschen und jubeln, sobald sie zu sehen sind – z. B. nach der Taufe.
class_name StoryCheer
extends Node3D

const MOVES: Array[StringName] = [FigureMoves.CHEER, FigureMoves.CLAP, FigureMoves.CLAP, FigureMoves.THUMBS_UP]

## So lange wird gejubelt.
@export_range(1.0, 120.0, 1.0, "suffix:s") var seconds: float = 22.0
## Pause zwischen zwei Gesten einer Figur (von, bis).
@export var pause: Vector2 = Vector2(1.2, 2.6)

var _left: float = 0.0
# Figur → Sekunden bis zur nächsten Geste.
var _waits: Dictionary[Npc, float] = {}


func _ready() -> void:
	visibility_changed.connect(_start)
	_start()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	for npc: Npc in _waits:
		_waits[npc] -= delta
		if _waits[npc] <= 0.0:
			_waits[npc] = randf_range(pause.x, pause.y)
			npc.perform(MOVES.pick_random())


func _start() -> void:
	_left = seconds if is_visible_in_tree() else 0.0
	_waits.clear()
	if _left > 0.0:
		for npc: Node in get_parent().find_children("*", "StaticBody3D"):
			if npc is Npc:
				_waits[npc as Npc] = randf_range(0.1, pause.x)
