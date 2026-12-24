# Zeigt einen Ort vor und nach einer Aufgabe verschieden, z. B. das verfallene und das geflickte Pfadiheim.
# Reine Anzeige: Jedes Programm entscheidet nach dem Tagebuch der eigenen Figur. Kollision gehört darum nicht in
# diese Teile, sondern in einen gemeinsamen Teil – sonst stünden Mitspieler an verschiedenen Wänden an.
class_name QuestVariant
extends Node3D

## Nach dem Abschluss dieser Quest wird «after» gezeigt, vorher «before».
@export var quest_id: String = ""
@export var before: Node3D
@export var after: Node3D


func _ready() -> void:
	Client.quests_changed.connect(update_now)
	update_now()


func update_now() -> void:
	var done: bool = Client.get_state() != null and Client.get_state().quest_log.is_completed(quest_id)
	before.visible = not done
	after.visible = done
