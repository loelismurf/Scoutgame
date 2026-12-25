# Feuerstelle: Brennt sie nicht, zündet man sie an. Brennt sie, kocht man darauf (Station «feuerstelle»);
# das Kochfenster hat dafür zusätzlich den Knopf «Feuer löschen».
#
# Wartet eine Aufgabe auf genau dieses Feuer (Ziel «minigame» mit «fire:<quest_interaction_id>»), öffnet sich das
# Feuer-Minispiel (FirePanel), egal ob es schon brennt.
#
# Licht, Flamme und Anzünden kommen von der Laterne (lantern.gd). Ob es brennt, ist reine Darstellung:
# Der Server prüft beim Kochen nur, ob man neben der Feuerstelle steht.
class_name Campfire
extends "res://scripts/interaction/lantern.gd"

@onready var _station: CraftingStation = $Station


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player and is_needed():
		Events.fire_requested.emit(self)
	elif is_lit:
		Events.crafting_requested.emit(_station.station_id, tr("Kochen am Feuer"), self)
	else:
		super(user)


## Wartet eine eigene Aufgabe darauf, dass man hier Feuer macht?
func is_needed() -> bool:
	var state: PlayerState = Client.get_state()
	if state == null or quest_interaction_id.is_empty():
		return false
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as MinigameObjective
		if objective != null and objective.minigame_id == FireGameData.PREFIX + quest_interaction_id:
			return true
	return false


## Anzünden nach dem Minispiel (reine Darstellung).
func light() -> void:
	is_lit = true
	_apply_state()
	SafetyHints.show_once(safety_hint_id)


## Knopf im Kochfenster (siehe CraftingPanel.show_station).
func side_action_text() -> String:
	return prompt_when_lit


func do_side_action() -> void:
	is_lit = false
	_apply_state()


func _apply_state() -> void:
	super()
	if is_lit:
		_interactable.prompt_text = "Kochen"
