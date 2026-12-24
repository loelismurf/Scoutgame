# Der Lagerplatz auf der Lagerwiese: Zelte, Fahne, Kochstelle, Posten im Wald. Sichtbar und benutzbar nur,
# solange das eigene Lager läuft (jeder Spieler sieht sein Lager – wie bei der Story-Instanz bleibt die
# öffentliche Wiese sonst leer). Ausgeblendet hat das Lager auch keine Kollision. Ob ein Benutzen zählt, entscheidet der Server über die Lager-Mission.
class_name CampSite
extends Node3D

const TENTS_ID: String = "camp_zelte"
## Was mit «Zelte abbauen» verschwindet.
const TENT_PARTS: Array[String] = ["Tents", "Gate", "PennantsLeft", "PennantsRight", "FlagPole"]


func _ready() -> void:
	Client.needs_changed.connect(_update)
	Client.quests_changed.connect(_update)
	_update()


func is_shown() -> bool:
	var state: PlayerState = Client.get_state()
	return state != null and state.camp.phase in [CampState.RUNNING, CampState.TEARDOWN]


# Sind die Zelte der Falkennest schon abgebaut (Schritt «Bau die Zelte ab» der Abbau-Aufgabe)?
func _tents_are_down() -> bool:
	var teardown: QuestData = GameData.get_quest(GameData.camp_rules.teardown_quest)
	var step: int = Client.get_state().quest_log.get_step(teardown.id)
	for index: int in step:
		var objective := teardown.objectives[index] as InteractObjective
		if objective != null and objective.interaction_id == TENTS_ID:
			return true
	return false


func _update() -> void:
	var shown: bool = is_shown()
	visible = shown
	var tents_down: bool = shown and _tents_are_down()
	for part: String in TENT_PARTS:
		(get_node(part) as Node3D).visible = not tents_down
	for interactable: Node in find_children("*", "Interactable", true, false):
		(interactable as Interactable).enabled = shown
	# Unsichtbare Zelte und Kisten dürfen niemandem im Weg stehen. Nur die Körper abschalten: Der Ort des
	# Postens («PostenLocation») muss auf dem Server immer melden, wer ankommt.
	for body: Node in find_children("*", "StaticBody3D", true, false):
		body.process_mode = Node.PROCESS_MODE_INHERIT if shown and (body as Node3D).is_visible_in_tree() else Node.PROCESS_MODE_DISABLED
