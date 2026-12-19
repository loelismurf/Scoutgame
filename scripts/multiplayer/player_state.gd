# Alles, was der Server über EINEN Spieler weiss: Rucksack und Quests.
# Später (Woche 8) wird dieser Zustand gespeichert und geladen.
class_name PlayerState
extends RefCounted

var player_id: int
var inventory: Inventory
var quest_log: QuestLog


func _init(id: int, backpack_slots: int) -> void:
	player_id = id
	inventory = Inventory.new(backpack_slots)
	quest_log = QuestLog.new()
