# Quest-Markierungen in der Welt – damit niemand ratlos herumirrt:
#   «!» (gelb) über Figuren, die eine neue Quest anbieten,
#   «▼» (blau) mit Entfernung über dem Ziel des aktuellen Quest-Schritts
#       (Figur, Objekt, Ort, Werkbank oder Bauzone).
# Form UND Farbe unterscheiden sich (farbenblind-freundlich, Konzept Kapitel 4 «Barrierefreiheit»).
#
# Liest nur den Quest-Stand des lokalen Spielers – ändert nichts. Sammelziele bekommen keine
# Markierung (es gibt viele Sammelpunkte, die Quest-Beschreibung sagt, wo sie liegen).
class_name QuestMarkers
extends Node3D

const OFFER_TEXT: String = "!"
const OFFER_COLOR: Color = Color(1.0, 0.82, 0.2)
const TARGET_TEXT: String = "▼"
const TARGET_COLOR: Color = Color(0.45, 0.8, 1.0)

## Die Spielerfigur (für die Entfernungsanzeige).
@export var player: Node3D
## Höhe der Markierung über dem Ursprung des Ziels.
@export var marker_height: float = 2.6
## Ab dieser Entfernung wird die Distanz in Metern angezeigt.
@export var show_distance_from: float = 8.0

# Pro Markierung: {"label": Label3D, "target": Node3D, "is_target": bool}
var _markers: Array[Dictionary] = []


func _ready() -> void:
	Client.quests_changed.connect(_on_changed)
	Client.inventory_changed.connect(_on_changed)
	refresh.call_deferred()  # erst, wenn die ganze Welt bereit ist


## Baut alle Markierungen neu auf (bei jeder Quest- oder Rucksack-Änderung).
func refresh() -> void:
	for marker: Dictionary in _markers:
		(marker["label"] as Label3D).queue_free()
	_markers.clear()
	var state: PlayerState = Client.get_state()
	if state == null:
		return

	var targets: Array[Node3D] = []
	for quest_id: String in state.quest_log.get_active_ids():
		for target: Node3D in find_targets(state.quest_log.get_current_objective(quest_id)):
			if not targets.has(target):
				targets.append(target)
	for target: Node3D in targets:
		_add_marker(target, true)

	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if not targets.has(npc) and _has_offer(npc, state.quest_log):
			_add_marker(npc, false)


## Anzahl Markierungen (für Tests): [Angebote, Ziele]
func count_markers() -> Vector2i:
	var result := Vector2i.ZERO
	for marker: Dictionary in _markers:
		if marker["is_target"]:
			result.y += 1
		else:
			result.x += 1
	return result


## Welche Nodes in der Welt gehören zu diesem Quest-Ziel?
func find_targets(objective: QuestObjective) -> Array[Node3D]:
	var result: Array[Node3D] = []
	if objective == null:
		return result
	var tree: SceneTree = get_tree()
	if objective is TalkObjective or objective is DeliverObjective:
		var npc_id: String = objective.get("npc_id")
		for npc: Npc in tree.get_nodes_in_group(Npc.GROUP):
			if npc.data.id == npc_id:
				result.append(npc)
	elif objective is InteractObjective:
		for interactable: Interactable in tree.get_nodes_in_group(Interactable.GROUP):
			if interactable.interaction_id == (objective as InteractObjective).interaction_id:
				result.append(interactable)
	elif objective is GoToObjective:
		for location: QuestLocation in tree.get_nodes_in_group(QuestLocation.GROUP):
			if location.location_id == (objective as GoToObjective).location_id:
				result.append(location)
	elif objective is CraftObjective:
		for station: Node in tree.get_nodes_in_group(CraftingStation.GROUP):
			result.append(station as Node3D)
	elif objective is BuildObjective:
		for zone: Node in tree.get_nodes_in_group(BuildZone.GROUP):
			result.append(zone as Node3D)
	return result


func _process(_delta: float) -> void:
	for marker: Dictionary in _markers:
		var label := marker["label"] as Label3D
		var target := marker["target"] as Node3D
		if not is_instance_valid(target):
			label.hide()
			continue
		label.global_position = _marker_position(target)
		if marker["is_target"] and player != null:
			var distance: float = player.global_position.distance_to(target.global_position)
			label.text = TARGET_TEXT if distance < show_distance_from else tr("%d m\n%s") % [roundi(distance), TARGET_TEXT]


# «!» nur für neue Aufgaben – wiederholbare Schichten (Jobs) würden sonst immer leuchten.
func _has_offer(npc: Npc, quest_log: QuestLog) -> bool:
	for quest: QuestData in GameData.get_all_quests():
		if quest.giver_npc_id == npc.data.id and not quest.repeatable and quest_log.can_accept(quest):
			return true
	return false


func _add_marker(target: Node3D, is_target: bool) -> void:
	var label := Label3D.new()
	label.text = TARGET_TEXT if is_target else OFFER_TEXT
	label.modulate = TARGET_COLOR if is_target else OFFER_COLOR
	label.outline_modulate = Color(0.1, 0.07, 0.04)
	label.font_size = 96
	label.outline_size = 24
	label.pixel_size = 0.0007
	label.fixed_size = true  # bleibt aus jeder Entfernung gleich gross
	label.no_depth_test = is_target  # Ziele sieht man auch durch Hindernisse hindurch
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.render_priority = 10
	# Text wächst nach oben – das Zeichen unten zeigt immer genau auf das Ziel.
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(label)
	label.global_position = _marker_position(target)
	_markers.append({"label": label, "target": target, "is_target": is_target})


func _marker_position(target: Node3D) -> Vector3:
	# Interaktionsbereiche sitzen schon etwas über dem Boden – dann reicht weniger Höhe.
	var height: float = marker_height
	if target is Interactable:
		height -= target.position.y
	return target.global_position + Vector3.UP * height


func _on_changed() -> void:
	refresh.call_deferred()
