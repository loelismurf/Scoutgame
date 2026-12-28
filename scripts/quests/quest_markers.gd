# Quest-Markierungen in der Welt – damit niemand ratlos herumirrt:
#   «!» (gelb) über Figuren, die eine neue Quest anbieten,
#   «▼» (blau) mit Entfernung über dem Ziel des aktuellen Quest-Schritts
#       (Figur, Objekt, Ort, Werkbank oder Lager).
# Form UND Farbe unterscheiden sich (farbenblind-freundlich, Konzept Kapitel 4 «Barrierefreiheit»).
#
# Liest nur den Quest-Stand des lokalen Spielers – ändert nichts. Sammelziele bekommen keine
# Markierung (es gibt viele Sammelpunkte, die Quest-Beschreibung sagt, wo sie liegen).
#
# Rätsel-Ziele (QuestObjective.marker_delay_seconds > 0) bleiben zuerst ohne Markierung – auch auf der
# Karte (MapPanel fragt is_revealed). Nach der Wartezeit erscheint die Markierung mit einem Tipp.
# Die Zeit zählt ab dem Moment, in dem dieser Bildschirm das Ziel zum ersten Mal sieht (nicht gespeichert:
# nach einem Neustart beginnt die Wartezeit von vorne).
#
# Quests «nur zu bestimmten Zeiten» (Markttag, nachts, bei Nebel) bekommen ihr «!» nur, wenn sie gerade
# anzunehmen sind. Darum wird zu jeder vollen Spielstunde und bei Wetterwechsel neu aufgebaut.
class_name QuestMarkers
extends Node3D

const GROUP: StringName = &"quest_markers"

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
# Rätsel-Ziele: «Quest-ID:Schritt» → Zeitpunkt (ms), seit dem das Ziel aktuell ist.
var _hidden_since: Dictionary[String, int] = {}
# Rätsel-Ziele, deren Markierung noch wartet: «Quest-ID:Schritt» → Wartezeit (ms).
var _waiting: Dictionary[String, int] = {}
# Wochentag, Stunde und Wetter beim letzten Aufbau – ändert sich das, wird neu aufgebaut.
var _time_key: String = ""


func _ready() -> void:
	Events.cutscene_toggled.connect(func(is_running: bool) -> void: visible = not is_running)
	add_to_group(GROUP)
	Client.quests_changed.connect(_on_changed)
	Client.inventory_changed.connect(_on_changed)
	Accessibility.changed.connect(_on_changed)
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
	_waiting.clear()
	for quest_id: String in state.quest_log.get_active_ids():
		var objective: QuestObjective = state.quest_log.get_current_objective(quest_id)
		if not is_revealed(quest_id, state.quest_log.get_step(quest_id), objective):
			continue
		for target: Node3D in find_targets(objective):
			if not targets.has(target):
				targets.append(target)
	for target: Node3D in targets:
		_add_marker(target, true)

	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.is_visible_in_tree() and not targets.has(npc) and _has_offer(npc, state):
			_add_marker(npc, false)


## Darf das Ziel markiert werden? Bei Rätsel-Zielen erst nach der Wartezeit (siehe oben).
func is_revealed(quest_id: String, step: int, objective: QuestObjective) -> bool:
	if objective == null or objective.marker_delay_seconds <= 0.0:
		return true
	var key: String = "%s:%d" % [quest_id, step]
	if not _hidden_since.has(key):
		_hidden_since[key] = Time.get_ticks_msec()
	var delay_ms: int = roundi(objective.marker_delay_seconds * 1000.0)
	if Time.get_ticks_msec() - _hidden_since[key] >= delay_ms:
		return true
	_waiting[key] = _hidden_since[key] + delay_ms
	return false


## Wartezeit eines Rätsel-Ziels sofort beenden (Tests, später evtl. ein «Tipp»-Knopf).
func reveal_now(quest_id: String, step: int) -> void:
	_hidden_since["%s:%d" % [quest_id, step]] = -1_000_000_000
	refresh()


## Anzahl Markierungen (für Tests): [Angebote, Ziele]
func count_markers() -> Vector2i:
	var result := Vector2i.ZERO
	for marker: Dictionary in _markers:
		if marker["is_target"]:
			result.y += 1
		else:
			result.x += 1
	return result


## Orte der Markierungen in der Welt (für die Minikarte): Ziele laufender Aufgaben oder neue Angebote.
func positions(targets: bool) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for marker: Dictionary in _markers:
		if marker["is_target"] == targets and is_instance_valid(marker["target"]):
			result.append((marker["target"] as Node3D).global_position)
	return result


## Welche Nodes in der Welt gehören zu diesem Quest-Ziel?
func find_targets(objective: QuestObjective) -> Array[Node3D]:
	var result: Array[Node3D] = []
	if objective == null:
		return result
	var tree: SceneTree = get_tree()
	if objective is TalkObjective or objective is DeliverObjective:
		result.append_array(_npcs(objective.get("npc_id")))
	elif objective is InteractObjective:
		for interactable: Interactable in tree.get_nodes_in_group(Interactable.GROUP):
			if interactable.interaction_id == (objective as InteractObjective).interaction_id:
				result.append(interactable)
	elif objective is SequenceObjective:
		result.append_array(_next_in_sequence(objective as SequenceObjective))
	elif objective is ProjectObjective:
		var site: BuildProject = Server.community_site((objective as ProjectObjective).building.id)
		if site != null:
			result.append(site)
	elif objective is GoToObjective:
		for location: QuestLocation in tree.get_nodes_in_group(QuestLocation.GROUP):
			if location.location_id == (objective as GoToObjective).location_id:
				result.append(location)
		for door: InstanceDoor in tree.get_nodes_in_group(InstanceDoor.GROUP):
			if not door.is_exit() and door.instance_id == (objective as GoToObjective).location_id:
				result.append(door)
	elif objective is KnotExamObjective:
		var exam := objective as KnotExamObjective
		if exam.needs_practice(Client.get_state()):
			result.append_array(_practice_places("knot:"))
		else:
			result.append_array(_npcs(exam.npc_id))
	elif objective is MinigameObjective:
		result.append_array(_practice_places((objective as MinigameObjective).minigame_id))
		for interactable: Interactable in tree.get_nodes_in_group(Interactable.GROUP):
			if not interactable.interaction_id.is_empty() \
					and FireGameData.PREFIX + interactable.interaction_id == (objective as MinigameObjective).minigame_id:
				result.append(interactable)
	elif objective is CraftObjective:
		for station: CraftingStation in tree.get_nodes_in_group(CraftingStation.GROUP):
			if GameData.get_recipes_for_station(station.station_id).any(
					func(recipe: RecipeData) -> bool: return recipe.result.item == (objective as CraftObjective).item):
				result.append(station)
	elif objective is BuildObjective:
		result.append_array(_build_places(objective as BuildObjective))
	elif objective is CampClearedObjective:
		for build: Dictionary in Client.get_state().camp.builds:
			var instance: Node3D = Server.find_building(build["id"])
			if instance != null:
				result.append(instance)
	return result.filter(func(target: Node3D) -> bool: return not CampSite.is_foreign(target))


func _npcs(npc_id: String) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id and npc.is_visible_in_tree():  # nicht das ausgeblendete Doppel (StoryPresence)
			result.append(npc)
	return result


# Der nächste richtige Stein (sichtbar erst nach der Wartezeit des Rätsels).
func _next_in_sequence(objective: SequenceObjective) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var quest_log: QuestLog = Client.get_state().quest_log
	for quest_id: String in quest_log.get_active_ids():
		if quest_log.get_current_objective(quest_id) != objective:
			continue
		for interactable: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
			if interactable.interaction_id == objective.interaction_ids[quest_log.get_progress(quest_id)]:
				result.append(interactable)
	return result


# Knotentafeln und Übungsposten zu «knot:…» und «lesson:…».
func _practice_places(minigame_id: String) -> Array[Node3D]:
	var result: Array[Node3D] = []
	if minigame_id.begins_with("knot:"):
		for table: Node in get_tree().get_nodes_in_group(KnotTable.GROUP):
			result.append(table as Node3D)
	elif minigame_id.begins_with(LessonData.PREFIX):
		for post: Node in get_tree().get_nodes_in_group(LessonPost.GROUP):
			result.append(post as Node3D)
	return result


# Lagerbauten: Das Ziel ist das eigene Lager. Alles andere baut man, wo man will – da gibt es nichts zu markieren.
func _build_places(objective: BuildObjective) -> Array[Node3D]:
	var result: Array[Node3D] = []
	if objective.in_camp and not objective.building.is_camp_site:
		for site: CampSite in get_tree().get_nodes_in_group(CampSite.GROUP):
			if site.is_mine():
				result.append(site)
	return result


func _process(_delta: float) -> void:
	_check_waiting()
	_check_time_window()
	for marker: Dictionary in _markers:
		var label := marker["label"] as Label3D
		if not is_instance_valid(marker["target"]):  # z. B. ein Dorf, das nicht mehr geladen ist
			label.hide()
			continue
		var target := marker["target"] as Node3D
		label.global_position = _marker_position(target)
		if marker["is_target"] and player != null:
			var distance: float = player.global_position.distance_to(target.global_position)
			label.text = TARGET_TEXT if distance < show_distance_from else tr("%d m\n%s") % [roundi(distance), TARGET_TEXT]


# «!» nur für Neues: Wiederholbares leuchtet, bis man es einmal erledigt hat, Schichten (Jobs) nie.
func _has_offer(npc: Npc, state: PlayerState) -> bool:
	for quest: QuestData in GameData.get_all_quests():
		if quest.giver_npc_id == npc.data.id and quest.category != "job" \
				and not (quest.repeatable and state.progression.get_stat("quest:" + quest.id) > 0) and state.quest_log.can_accept(quest) \
				and state.progression.has_skill(quest.required_skill, quest.required_level) \
				and Server.is_quest_available_now(quest):
			return true
	return false


func _add_marker(target: Node3D, is_target: bool) -> void:
	var label := Label3D.new()
	label.text = TARGET_TEXT if is_target else OFFER_TEXT
	label.modulate = TARGET_COLOR if is_target else OFFER_COLOR
	label.outline_modulate = Color(0.1, 0.07, 0.04)
	label.font_size = 96
	label.outline_size = 24
	label.pixel_size = 0.0007 * Accessibility.text_size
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


# Ist die Wartezeit eines Rätsel-Ziels vorbei? Dann Markierung zeigen und einen Tipp melden.
func _check_waiting() -> void:
	if _waiting.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	for key: String in _waiting:
		if now >= _waiting[key]:
			Events.system_message.emit(tr("Tipp: Das Ziel ist jetzt markiert – auch auf der Karte (M)."))
			refresh()
			return


# Neue Spielstunde, neuer Tag oder anderes Wetter? Dann können Angebote dazukommen oder wegfallen.
func _check_time_window() -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock == null:
		return
	var weather: WeatherData = clock.weather()
	var key: String = "%d:%d:%s" % [clock.day(), floori(clock.hour()), weather.id if weather != null else ""]
	if key == _time_key:
		return
	var first_time: bool = _time_key.is_empty()
	_time_key = key
	if not first_time:
		refresh()
