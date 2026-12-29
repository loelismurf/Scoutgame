# Feuerstelle: Brennt sie nicht, zündet man sie an. Brennt sie, kocht man darauf (Station «feuerstelle»);
# das Kochfenster hat dafür zusätzlich Knöpfe zum Löschen und für die Feuerwache (side_actions).
#
# Wartet eine Aufgabe auf genau dieses Feuer (Ziel «minigame» mit «fire:<quest_interaction_id>»), öffnet sich das
# Feuer-Minispiel (FirePanel). Brennt es schon, geht es dafür aus.
#
# Verwittert (ruined_until_quest): Voller Laub und Moos, bis man das Feuer in dieser Aufgabe zum ersten Mal gemacht hat.
# Vorher lässt es sich nicht anzünden. Jede Person sieht ihren eigenen Stand.
#
# Licht und Flamme kommen von der Laterne (lantern.gd). Ob es brennt und wer aufpasst, weiss der Server (FireWatch, E-130);
# is_lit ist nur, was diese Person sieht. Beim Kochen prüft der Server, ob man neben der Feuerstelle steht.
class_name Campfire
extends "res://scripts/interaction/lantern.gd"

## Alle Feuerstellen, z. B. für den Baumstamm daneben (RestSpot).
const GROUP: StringName = &"campfires"
## So viele Figuren stehen höchstens zur Auswahl, wenn man die Wache übergibt.
const MAX_HELPERS: int = 3
const OVERGROWN_SCENE: String = "res://assets/models/props/overgrown_fire.glb"

## Verwittert, bis diese Aufgabe beim Ziel ruined_until_step angekommen ist (leer = nie verwittert).
@export var ruined_until_quest: String = ""
## Nummer des Ziels nach dem Feuermachen (0 = erstes Ziel).
@export var ruined_until_step: int = 0

## Feuer eines Dorfes: Diese Figur (NpcData.id) zündet es an, wenn sie laut Tagesplan daran sitzt, und löscht es, wenn sie geht.
@export var tended_by: String = ""

var _overgrown: Node3D = null

@onready var _station: CraftingStation = $Station
@onready var _bucket: Node3D = $Bucket


func _ready() -> void:
	super()
	add_to_group(GROUP)
	if not ruined_until_quest.is_empty() or not quest_interaction_id.is_empty():
		Client.quests_changed.connect(refresh)
	Client.fires_changed.connect(refresh)
	refresh()


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player and is_needed():
		Events.fire_requested.emit(self)
	elif is_ruined():
		Events.message_requested.emit(tr("Verwilderte Feuerschale"),
			tr("Nasses Laub, Moos und alte Äste: Hier hat seit Jahren niemand mehr Feuer gemacht. Zuerst muss das Falkennest wieder bewohnt sein."))
	elif is_lit:
		Events.crafting_requested.emit(_station.station_id, tr("Kochen am Feuer"), self)
	else:
		Client.fire_watch("light", self)
		if user is Player:
			SafetyHints.show_once(safety_hint_id)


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


## Ist die Feuerstelle für diese Person noch verwittert?
func is_ruined(state: PlayerState = Client.get_state()) -> bool:
	return state != null and not ruined_until_quest.is_empty() \
		and not StoryPresence.is_reached(state.quest_log, ruined_until_quest, ruined_until_step)


## Zusätzliche Knöpfe im Kochfenster (CraftingPanel): [{text, run}].
func side_actions() -> Array[Dictionary]:
	if not tended_by.is_empty() and Client.fire_at(self).get("keeper", 0) == 0:
		return []  # das Dorf passt selbst auf
	var actions: Array[Dictionary] = [{"text": tr("Feuer löschen"), "run": Client.fire_watch.bind("douse", self)}]
	if Client.fire_at(self).get("keeper", 0) != Client.my_id():
		return actions
	for npc: Npc in _helpers():
		actions.append({"text": tr("Feuerwache an %s übergeben") % npc.data.display_name, "run": Client.fire_watch.bind("npc", self, npc)})
	var sync := get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	for peer_id: int in sync.get_avatar_ids() if sync != null else [] as Array[int]:
		if sync.get_avatar(peer_id).global_position.distance_to(global_position) <= FireWatch.CONFIG.helper_radius:
			actions.append({"text": tr("%s um die Feuerwache bitten") % sync.name_of(peer_id), "run": Client.fire_watch.bind("ask", self, peer_id)})
	return actions


## Zeile über den Knöpfen: wer aufpasst.
func side_info() -> String:
	var entry: Dictionary = Client.fire_at(self)
	if entry.get("keeper", 0) == Client.my_id():
		return tr("Du hast die Feuerwache. Lass das Feuer nicht allein.")
	return tr("Feuerwache: %s") % entry["name"] if not String(entry.get("name", "")).is_empty() else ""


# Die nächsten Figuren, die aufpassen könnten.
func _helpers() -> Array[Npc]:
	var result: Array[Npc] = []
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if FireWatch.can_watch(npc, global_position):
			result.append(npc)
	result.sort_custom(func(a: Npc, b: Npc) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return result.slice(0, MAX_HELPERS)


## Zeigt, was der Server weiss. Wer das Feuer für eine Aufgabe machen soll, findet es kalt vor – auch wenn es für andere brennt.
func refresh() -> void:
	is_lit = not Client.fire_at(self).is_empty() and not is_ruined() and not is_needed()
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
