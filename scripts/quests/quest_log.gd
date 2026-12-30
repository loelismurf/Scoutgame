# Das Quest-Tagebuch EINES Spielers: welche Quests laufen, wie weit sie sind, welche erledigt sind.
# Reine Logik ohne Grafik (getestet in tests/unit/test_quest_log.gd).
#
# Ablauf: Der Server meldet Ereignisse (handle_event). Das aktuelle Ziel jeder laufenden Quest prüft,
# ob es dadurch erfüllt ist. Wenn ja, geht es zum nächsten Ziel; nach dem letzten ist die Quest fertig.
class_name QuestLog
extends RefCounted

## Umbenannte Aufgaben: Wer sie unter dem alten Namen erledigt hat, muss sie nicht nochmals machen.
const RENAMED: Dictionary[String, String] = {"main_2_3": "side_feuerstelle"}

## Wird nach jeder Änderung gesendet (für die Anzeige).
signal changed

# Laufende Quests: quest_id → {"step": Nummer des aktuellen Ziels, "progress": Fortschritt darin}
var _active: Dictionary = {}
# IDs der abgeschlossenen Quests.
var _completed: Array[String] = []
# Wiederholbare Quests mit Wartezeit: quest_id → Zeitpunkt (ServerTime.now), ab dem es sie wieder gibt.
var _ready_at: Dictionary[String, int] = {}


func is_active(quest_id: String) -> bool:
	return _active.has(quest_id)


func is_completed(quest_id: String) -> bool:
	return quest_id in _completed


func get_active_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_active.keys())
	return ids


func get_completed_ids() -> Array[String]:
	return _completed.duplicate()


## Nummer des aktuellen Ziels (0 = erstes Ziel).
func get_step(quest_id: String) -> int:
	return _active[quest_id]["step"] if is_active(quest_id) else -1


## Ist die Aufgabe bei diesem Ziel angekommen oder schon weiter?
func has_reached(quest_id: String, step: int) -> bool:
	return is_completed(quest_id) or (is_active(quest_id) and get_step(quest_id) >= step)


## Fortschritt im aktuellen Ziel (z. B. 3 von 5 Holz).
func get_progress(quest_id: String) -> int:
	return _active[quest_id]["progress"] if is_active(quest_id) else 0


func get_current_objective(quest_id: String) -> QuestObjective:
	var quest: QuestData = GameData.get_quest(quest_id)
	var step: int = get_step(quest_id)
	if quest == null or step < 0 or step >= quest.objectives.size():
		return null
	return quest.objectives[step]


## Sekunden, bis es eine wiederholbare Quest wieder gibt (0 = jetzt).
func seconds_until_ready(quest_id: String) -> int:
	return maxi(_ready_at.get(quest_id, 0) - ServerTime.now(), 0)


## Darf die Quest jetzt angenommen werden? (nicht schon aktiv/erledigt, Vorbedingungen erfüllt)
func can_accept(quest: QuestData) -> bool:
	if is_active(quest.id) or (is_completed(quest.id) and not quest.repeatable):
		return false
	if seconds_until_ready(quest.id) > 0:
		return false
	for required_id: String in quest.required_quests:
		if not is_completed(required_id):
			return false
	return true


## Wartet gerade eine laufende Quest auf diesen Zähler (CountObjective)?
func waits_for(counter: String) -> bool:
	return _active.keys().any(func(quest_id: String) -> bool:
		var objective := get_current_objective(quest_id) as CountObjective
		return objective != null and objective.counter == counter)


func accept(quest: QuestData) -> bool:
	if not can_accept(quest):
		return false
	_active[quest.id] = {"step": 0, "progress": 0}
	changed.emit()
	return true


## Laufende Quest ohne Abschluss streichen (z. B. ein Ämtli, wenn das Lager vorbei ist). Keine Strafe.
func drop(quest_id: String) -> void:
	if _active.erase(quest_id):
		changed.emit()


## Verarbeitet ein Ereignis für alle laufenden Quests.
## Gibt die IDs der Quests zurück, die dadurch abgeschlossen wurden (der Server verteilt die Belohnung).
func handle_event(event: QuestEvent, inventory: Inventory) -> Array[String]:
	var finished: Array[String] = []
	var anything_changed: bool = false
	for quest_id: String in _active.keys():
		if event.group_only and GameData.get_quest(quest_id).group_mode == QuestData.GROUP_SOLO:
			continue  # Aktion eines Gruppenmitglieds zählt nur für Gruppenquests
		var before: Dictionary = _active[quest_id].duplicate()
		if _advance(quest_id, event, inventory):
			finished.append(quest_id)
		if _active[quest_id] != before:
			anything_changed = true
	for quest_id: String in finished:
		_active.erase(quest_id)
		var quest: QuestData = GameData.get_quest(quest_id)
		if quest.cooldown_minutes > 0:
			_ready_at[quest_id] = ServerTime.now() + quest.cooldown_minutes * 60
		# Erfundene Quests merkt sich der Faden der Geschichte (StoryThread) – sonst würde die Liste endlos.
		if not quest.repeatable and not quest.generated and quest_id not in _completed:
			_completed.append(quest_id)
	if anything_changed or not finished.is_empty():
		changed.emit()
	return finished


# Bringt eine Quest so weit wie möglich voran. true = alle Ziele erfüllt.
func _advance(quest_id: String, event: QuestEvent, inventory: Inventory) -> bool:
	var quest: QuestData = GameData.get_quest(quest_id)
	var state: Dictionary = _active[quest_id]
	var current_event: QuestEvent = event
	while state["step"] < quest.objectives.size():
		var objective: QuestObjective = quest.objectives[state["step"]]
		state["progress"] = objective.update_progress(state["progress"], current_event, inventory)
		if not objective.is_complete(state["progress"]):
			return false
		objective.on_completed(inventory)
		state["step"] += 1
		state["progress"] = 0
		# Das nächste Ziel nur mit einem neutralen Ereignis prüfen: Ein Gespräch soll nicht gleich
		# zwei «Sprich mit …»-Ziele erfüllen, ein schon voller Rucksack aber ein Sammelziel schon.
		current_event = QuestEvent.new(QuestEvent.INVENTORY_CHANGED)
		current_event.progression = event.progression
	return true


## Für den Spielstand: {"active": {quest_id: {"step", "progress"}}, "completed": [quest_id, …], "ready_at": {quest_id: Zeit}}
func to_dict() -> Dictionary:
	return {"active": _active.duplicate(true), "completed": _completed.duplicate(), "ready_at": _ready_at.duplicate()}


## Stellt das Tagebuch aus einem gespeicherten Stand wieder her. Quests, die es in data/quests/ nicht
## (mehr) gibt, werden mit einer Warnung übersprungen.
func load_from_dict(data: Dictionary) -> void:
	_active.clear()
	_completed.clear()
	_ready_at.clear()
	var ready_at: Dictionary = data.get("ready_at", {})
	for quest_id: Variant in ready_at:
		if int(ready_at[quest_id]) > ServerTime.now():  # Abgelaufenes braucht niemand mehr
			_ready_at[String(quest_id)] = int(ready_at[quest_id])
	var active: Dictionary = data.get("active", {})
	for quest_id: String in active:
		var quest: QuestData = GameData.get_quest(quest_id)
		if quest == null:
			push_warning("QuestLog: Unbekannte Quest «%s» im Spielstand übersprungen." % quest_id)
			continue
		var saved: Dictionary = active[quest_id]
		var step: int = clampi(int(saved.get("step", 0)), 0, maxi(quest.objectives.size() - 1, 0))
		_active[quest_id] = {"step": step, "progress": int(saved.get("progress", 0))}
	for saved_id: Variant in data.get("completed", []):
		var quest_id: String = RENAMED.get(String(saved_id), String(saved_id))
		if GameData.get_quest(quest_id) != null:
			_completed.append(quest_id)
		else:
			push_warning("QuestLog: Unbekannte erledigte Quest «%s» übersprungen." % quest_id)
	changed.emit()

