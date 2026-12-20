# Die endlose Geschichte auf dem Server (E-039): spinnt den Faden jedes Spielers weiter.
#
#   - Nach der letzten Hauptaufgabe aus Dateien beginnt Episode 0, danach immer die nächste – ohne Ende.
#   - Ab Kapitel 1 (weaver.tres: discoveries_unlock_quest) liegen discovery_count Entdeckungsorte in der
#     Welt. Wer einen betritt, entdeckt ihn: Die Aufgabe des Ortes beginnt. Ist sie erledigt, entsteht
#     anderswo ein neuer Ort.
# Was erzählt wird, erfindet der Geschichtenweber (GameData.story_weaver). Hier steht nur der Ablauf.
# Aufgerufen von Server.start_story, Server._process_quest_event und Server.request_reach_location.
class_name EndlessStory
extends RefCounted

## Aus = keine neuen Episoden und Orte (für Tests, die nur einzelne Quests prüfen – wie SaveSession.enabled).
var enabled: bool = true

var _server: Node


func _init(server: Node) -> void:
	_server = server


## Startet die nächste Episode und füllt die Entdeckungsorte auf, sobald das erlaubt ist.
func continue_for(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	var weaver: StoryWeaver = GameData.story_weaver
	if state == null or weaver == null or not enabled:
		return
	var thread: StoryThread = state.story_thread
	var config: StoryWeaverConfig = weaver.config

	var unlock: String = config.discoveries_unlock_quest
	if unlock.is_empty() or state.quest_log.is_completed(unlock):
		thread.ensure_seed(randi())
		var first_time: bool = thread.next_discovery == 0
		var added: Array[int] = thread.fill_discoveries(config.discovery_count)
		if first_time and not added.is_empty():
			_server.player_message.emit(player_id, tr("Das Tal steckt voller Geheimnisse"),
				tr("Halte die Augen offen: Ein Wimpel an einer Stange zeigt, wo es etwas Neues zu entdecken gibt. Gehst du hin, beginnt dort eine eigene Aufgabe – und ist sie erledigt, taucht anderswo ein neuer Ort auf."))
		elif not added.is_empty():
			for number: int in added:
				var plan: Dictionary = weaver.describe(StoryWeaver.discovery_id(thread.seed_value, number))
				if not plan.is_empty():
					_server._notify(player_id, tr("Man erzählt sich von %s, %s.") % [plan["values"]["ort_dativ"],
						plan["values"]["richtung"]])

	var last_quest: String = GameData.get_last_story_quest()
	if last_quest.is_empty() or state.quest_log.is_completed(last_quest):
		thread.ensure_seed(randi())
		var quest_id: String = StoryWeaver.episode_id(thread.seed_value, thread.episode)
		var quest: QuestData = GameData.get_quest(quest_id)
		if quest != null and not state.quest_log.is_active(quest_id) and state.quest_log.accept(quest):
			_server._notify(player_id, tr("Neue Hauptaufgabe: %s") % quest.title)
			_server.player_message.emit(player_id, quest.title, quest.offer_text)
			_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))


## Eine erfundene Quest ist erledigt: Faden weiterzählen (die nächste Episode startet continue_for).
func on_quest_completed(player_id: int, quest: QuestData) -> void:
	var state: PlayerState = _server.get_state(player_id)
	var weaver: StoryWeaver = GameData.story_weaver
	if state == null or weaver == null or not quest.generated:
		return
	var parsed: Dictionary = StoryWeaver.parse(quest.id)
	var thread: StoryThread = state.story_thread
	if parsed.is_empty() or parsed["seed"] != thread.seed_value:
		return
	if parsed["kind"] == StoryWeaver.KIND_EPISODE and parsed["number"] == thread.episode:
		var is_finale: bool = weaver.is_finale(quest.id)
		var title: String = weaver.story_title_of(quest.id)
		thread.finish_episode(title, is_finale, weaver.config.chronicle_size)
		if is_finale:
			_server.count_stat(player_id, "stories_completed")
			_server._notify(player_id, tr("Geschichte abgeschlossen: %s") % title)
	elif parsed["kind"] == StoryWeaver.KIND_DISCOVERY and parsed["number"] in thread.open_discoveries:
		thread.finish_discovery(parsed["number"])
		_server.count_stat(player_id, "discoveries_completed")


## Ein Spieler betritt einen Quest-Ort. Ist es einer seiner unentdeckten Orte, beginnt dessen Aufgabe.
func on_location_reached(player_id: int, location_id: String) -> void:
	var state: PlayerState = _server.get_state(player_id)
	var parsed: Dictionary = StoryWeaver.parse(location_id)
	if state == null or parsed.is_empty() or parsed["kind"] != StoryWeaver.KIND_DISCOVERY:
		return
	var thread: StoryThread = state.story_thread
	if parsed["seed"] != thread.seed_value or parsed["number"] not in thread.open_discoveries \
			or state.quest_log.is_active(location_id):
		return
	var quest: QuestData = GameData.get_quest(location_id)
	if quest == null or not state.quest_log.accept(quest):
		return
	var plan: Dictionary = GameData.story_weaver.describe(location_id)
	_server._notify(player_id, tr("Neuer Ort entdeckt: %s") % plan["values"]["Ort"])
	_server.player_message.emit(player_id, quest.title, quest.offer_text)
	_server.count_stat(player_id, "places_discovered")


## Alle Orte (Quest-IDs), die für diesen Spieler in der Welt stehen sollen.
static func open_sites(state: PlayerState) -> Array[String]:
	var result: Array[String] = []
	if state == null:
		return result
	for quest_id: String in state.quest_log.get_active_ids():
		if StoryWeaver.is_generated(quest_id) and not StoryWeaver.parse(quest_id).is_empty():
			result.append(quest_id)
	if state.story_thread.seed_value != 0:
		for number: int in state.story_thread.open_discoveries:
			var quest_id: String = StoryWeaver.discovery_id(state.story_thread.seed_value, number)
			if quest_id not in result:
				result.append(quest_id)
	return result
