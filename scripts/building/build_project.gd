# Ein Bauprojekt in der Welt (z. B. die Waldhütte): zuerst eine Baustelle, die Etappe für Etappe wächst.
# Der Stand liegt als Meta «project» am Gebäude (vom Server gesetzt, mitgespeichert, an Clients geschickt):
#   {stage: Nummer der laufenden Etappe, delivered: {Gegenstand: Menge}, work: Arbeitsschritte,
#    contributions: {Konto: {name, points}}, done: fertig?}
# Dieses Skript zeigt nur an (Etappen, Gerüst, Ehrentafel) – entschieden wird in ProjectService.
class_name BuildProject
extends Node3D

const META: StringName = &"project"
const GROUP: StringName = &"build_projects"


func _ready() -> void:
	add_to_group(GROUP)
	refresh()


## Neuer Stand vom Server (oder beim Laden): Meta setzen und Anzeige nachführen.
func set_project(data: Dictionary) -> void:
	set_meta(META, data)
	refresh()


func get_project() -> Dictionary:
	return get_meta(META, {}) if has_meta(META) else {}


func get_building() -> BuildingData:
	return GameData.get_building(String(get_meta(&"building_id", "")))


func is_done() -> bool:
	return bool(get_project().get("done", false))


## Teile der fertigen Etappen zeigen, den Rest ausblenden (ausgeblendete Teile haben keine Kollision).
func refresh() -> void:
	var building: BuildingData = get_building()
	if building == null:
		return
	var project: Dictionary = get_project()
	var finished: int = building.stages.size() if is_done() else int(project.get("stage", 0))
	for index: int in building.stages.size():
		var part: Node3D = get_node_or_null(building.stages[index].part_node) as Node3D
		if part != null:
			_set_present(part, index < finished)
	var scaffold: Node3D = get_node_or_null(^"Geruest") as Node3D
	if scaffold != null:
		_set_present(scaffold, not is_done())
	var board: Node3D = get_node_or_null(^"Ehrentafel") as Node3D
	if board != null:
		_set_present(board, is_done())
		var names: Label3D = board.get_node_or_null(^"Names") as Label3D
		if names != null:
			names.text = tr("Gebaut von\n%s") % ", ".join(contributor_names())
	var interactable: Interactable = get_node_or_null(^"Interactable") as Interactable
	if interactable != null:
		interactable.prompt_text = (tr("%s ansehen") if is_done() else tr("Baustelle: %s")) \
			% tr(building.display_name)


## Namen aller Mitwirkenden, grösster Beitrag zuerst.
func contributor_names() -> Array[String]:
	var contributions: Dictionary = get_project().get("contributions", {})
	var ids: Array = contributions.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return int(contributions[a].get("points", 0)) > int(contributions[b].get("points", 0)))
	var result: Array[String] = []
	for account_id: String in ids:
		result.append(String(contributions[account_id].get("name", "?")))
	return result


static func _set_present(node: Node3D, present: bool) -> void:
	node.visible = present
	node.process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.project_requested.emit(self)
