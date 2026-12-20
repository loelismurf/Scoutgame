# Abteilungstafel auf der Abteilungswiese: Verzeichnis aller Abteilungen, gründen, beitreten
# (Fenster GuildPanel). Das Fenster geht auch überall mit der Taste G auf.
class_name GuildBoard
extends StaticBody3D


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.guild_requested.emit("")
