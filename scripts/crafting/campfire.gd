# Feuerstelle: Brennt sie nicht, zündet man sie an. Brennt sie, kocht man darauf (Station «feuerstelle»);
# das Kochfenster hat dafür zusätzlich den Knopf «Feuer löschen».
#
# Wartet eine Aufgabe auf genau dieses Feuer (Ziel «minigame» mit «fire:<quest_interaction_id>»), öffnet sich das
# Feuer-Minispiel (FirePanel). Brennt es schon, geht es dafür aus.
#
# Verwittert (ruined_until_quest): Voller Laub und Moos, bis man das Feuer in dieser Aufgabe zum ersten Mal gemacht hat.
# Vorher lässt es sich nicht anzünden. Jede Person sieht ihren eigenen Stand.
#
# Licht, Flamme und Anzünden kommen von der Laterne (lantern.gd). Ob es brennt, ist reine Darstellung:
# Der Server prüft beim Kochen nur, ob man neben der Feuerstelle steht.
class_name Campfire
extends "res://scripts/interaction/lantern.gd"

const OVERGROWN_SCENE: String = "res://assets/models/props/overgrown_fire.glb"

## Verwittert, bis diese Aufgabe beim Ziel ruined_until_step angekommen ist (leer = nie verwittert).
@export var ruined_until_quest: String = ""
## Nummer des Ziels nach dem Feuermachen (0 = erstes Ziel).
@export var ruined_until_step: int = 0

var _overgrown: Node3D = null

@onready var _station: CraftingStation = $Station
@onready var _bucket: Node3D = $Bucket


func _ready() -> void:
	super()
	if not ruined_until_quest.is_empty() or not quest_interaction_id.is_empty():
		Client.quests_changed.connect(_on_quests_changed)
		_on_quests_changed()


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player and is_needed():
		Events.fire_requested.emit(self)
	elif is_ruined():
		Events.message_requested.emit(tr("Verwilderte Feuerschale"),
			tr("Nasses Laub, Moos und alte Äste: Hier hat seit Jahren niemand mehr Feuer gemacht. Zuerst muss das Falkennest wieder bewohnt sein."))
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


## Ist die Feuerstelle noch verwittert?
func is_ruined() -> bool:
	var state: PlayerState = Client.get_state()
	return state != null and not ruined_until_quest.is_empty() \
		and not StoryPresence.is_reached(state.quest_log, ruined_until_quest, ruined_until_step)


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


# Wer das Feuer für eine Aufgabe machen soll, findet es kalt vor – auch wenn es vorher gebrannt hat.
func _on_quests_changed() -> void:
	if is_lit and (is_ruined() or is_needed()):
		is_lit = false
	_apply_state()


func _apply_state() -> void:
	super()
	var ruined: bool = is_ruined()
	if ruined and _overgrown == null:
		_overgrown = (load(OVERGROWN_SCENE) as PackedScene).instantiate()
		_overgrown.name = "Overgrown"
		add_child(_overgrown)
	elif not ruined and _overgrown != null:
		_overgrown.queue_free()
		_overgrown = null
	_bucket.visible = not ruined
	if is_needed():
		_interactable.prompt_text = "Feuer machen"
	elif ruined:
		_interactable.prompt_text = "Feuerschale ansehen"
	elif is_lit:
		_interactable.prompt_text = "Kochen"
