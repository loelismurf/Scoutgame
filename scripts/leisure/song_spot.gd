# Platz am Feuer mit einer Leihgitarre: Hier kann jede Person Lieder spielen, auch ohne eigene Gitarre.
class_name SongSpot
extends Node3D

const GROUP: StringName = &"song_spots"


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.songs_requested.emit()
