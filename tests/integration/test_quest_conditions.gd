# Quests nur zu bestimmten Zeiten (Konzept 5 «Vorbedingungen»): Wochentag, Tageszeit und Wetter.
# Die Bedingung gilt fürs Annehmen – Figur und Brett bieten nur Passendes an, der Server prüft beim Annehmen,
# und die Figur sagt, wann es die Aufgabe gibt. Eine angenommene Quest läuft weiter.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
## Tag 0 ist ein Montag (WorldClock).
const TUESDAY: int = 1
const WEDNESDAY: int = 2
const THURSDAY: int = 3

var _main: Node
var _player: Player
var _clock: WorldClock


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_clock = _main.get_node("World/Clock")
	_clock.paused = true
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	_clock.forced_weather = null
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _npc(node_name: String) -> Npc:
	return _main.get_node("World/Interactables/" + node_name) as Npc


func _go_to(target: Node3D) -> void:
	if target is Npc:
		(target as Npc).follow_schedule()  # nach dem Verstellen der Uhr gleich an den neuen Ort
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _offer_ids(talk: TalkResult) -> Array[String]:
	var ids: Array[String] = []
	for quest: QuestData in talk.offers:
		ids.append(quest.id)
	return ids


func test_1_rules_of_the_conditions() -> void:
	var quest := QuestData.new()
	assert_false(quest.has_time_conditions(), "ohne Felder: immer")
	assert_true(quest.is_available(6, 3.0, "gewitter"))
	quest.only_weekdays = [2, 5] as Array[int]
	assert_true(quest.is_available(2, 12.0, "sonnig"), "Mittwoch")
	assert_false(quest.is_available(3, 12.0, "sonnig"), "nicht Donnerstag")
	quest.only_weekdays.clear()
	quest.only_from_hour = 22
	quest.only_to_hour = 6
	assert_true(quest.is_available(0, 23.5, ""), "über Mitternacht: spät abends")
	assert_true(quest.is_available(0, 2.0, ""), "über Mitternacht: früh morgens")
	assert_false(quest.is_available(0, 12.0, ""), "nicht mittags")
	quest.only_from_hour = 0
	quest.only_to_hour = 0
	quest.only_weathers = ["regen", "gewitter"] as Array[String]
	assert_true(quest.is_available(0, 12.0, "gewitter"))
	assert_false(quest.is_available(0, 12.0, "sonnig"))
	assert_eq(quest.conditions_text(), "bei Gewitter oder Regen")
	assert_eq(GameData.get_quest("side_markttag").conditions_text(), "am Mittwoch")
	assert_eq(GameData.get_quest("scout_nachtwanderung").conditions_text(), "von 22 bis 6 Uhr")
	assert_eq(GameData.get_quest("scout_nebellauf").conditions_text(), "bei Nebel")


func test_2_condition_data_is_valid() -> void:
	var weather_ids: Array[String] = []
	for weather: WeatherData in WeatherTable.all():
		weather_ids.append(weather.id)
	var location_ids: Array[String] = []
	for location: Node in get_tree().get_nodes_in_group(QuestLocation.GROUP):
		location_ids.append((location as QuestLocation).location_id)
	var with_conditions: int = 0
	for quest: QuestData in GameData.get_all_quests():
		if quest.has_time_conditions():
			with_conditions += 1
			assert_ne(quest.category, "main", "%s: Die Hauptgeschichte wartet nie auf Wetter oder Wochentag" % quest.id)
		for weekday: int in quest.only_weekdays:
			assert_between(weekday, 0, 6, "%s: Wochentag 0 (Montag) bis 6 (Sonntag)" % quest.id)
		for weather_id: String in quest.only_weathers:
			assert_has(weather_ids, weather_id, "%s: Wetter gibt es in data/weather/" % quest.id)
		for objective: QuestObjective in quest.objectives:
			if objective is GoToObjective and quest.has_time_conditions():
				assert_has(location_ids, (objective as GoToObjective).location_id,
					"%s: Ort steht in der Welt" % quest.id)
	assert_gte(with_conditions, 3, "Markttag, Nachtwanderung und Nebellauf")


func test_3_market_day_only_on_wednesday() -> void:
	var imhof: Npc = _npc("Imhof")
	_clock.set_time(TUESDAY, 10.0)
	await _go_to(imhof)
	var talk: TalkResult = Server.request_talk(PLAYER_ID, imhof)
	assert_does_not_have(_offer_ids(talk), "side_markttag", "Dienstag: kein Markt")
	assert_string_contains(talk.text, "am Mittwoch", "Frau Imhof sagt, wann Markt ist")
	assert_false(Server.request_accept_quest(PLAYER_ID, "side_markttag").ok, "Server lehnt ab")

	_clock.set_time(WEDNESDAY, 10.0)
	await _go_to(imhof)  # Tagesplan: mittwochs steht Frau Imhof am Marktstand
	talk = Server.request_talk(PLAYER_ID, imhof)
	assert_has(_offer_ids(talk), "side_markttag", "Mittwoch: Markttag")
	assert_false(talk.text.contains("am Mittwoch –"), "kein Hinweis, wenn es passt")
	assert_true(Server.request_accept_quest(PLAYER_ID, "side_markttag").ok)

	_clock.set_time(THURSDAY, 10.0)
	await _go_to(imhof)
	assert_true(_state().quest_log.is_active("side_markttag"), "angenommen bleibt angenommen (nichts verfällt)")
	assert_true(_state().inventory.add("beeren", 5))
	Server.request_talk(PLAYER_ID, imhof)  # Sammelziel erfüllt (im Spiel schon beim Pflücken)
	Server.request_talk(PLAYER_ID, imhof)  # abgeben
	assert_eq(_state().progression.get_stat("quest:side_markttag"), 1, "abgeben geht auch am Donnerstag")
	assert_false(_state().quest_log.is_active("side_markttag"))


func test_4_night_hike_only_at_night() -> void:
	_state().quest_log.load_from_dict({"completed": ["scout_aussicht"]})
	var eule: Npc = _npc("Eule")
	_clock.set_time(WEDNESDAY, 14.0)
	await _go_to(eule)
	var talk: TalkResult = Server.request_talk(PLAYER_ID, eule)
	assert_does_not_have(_offer_ids(talk), "scout_nachtwanderung", "am Nachmittag nicht")
	assert_string_contains(talk.text, "Orientierung Stufe 3", "die Eule sagt, was noch fehlt")
	_clock.set_time(WEDNESDAY, 23.0)
	await _go_to(eule)
	assert_does_not_have(_offer_ids(Server.request_talk(PLAYER_ID, eule)), "scout_nachtwanderung", "Stufe fehlt")
	assert_false(Server.request_accept_quest(PLAYER_ID, "scout_nachtwanderung").ok, "Server lehnt ab")
	_state().progression.add_xp(240, ["orientierung"])
	_clock.set_time(WEDNESDAY, 14.0)
	await _go_to(eule)
	talk = Server.request_talk(PLAYER_ID, eule)
	assert_does_not_have(_offer_ids(talk), "scout_nachtwanderung", "am Nachmittag nicht")
	assert_string_contains(talk.text, "von 22 bis 6 Uhr")
	_clock.set_time(WEDNESDAY, 23.0)
	await _go_to(eule)  # Tagesplan: abends ist die Eule vor dem Heim
	assert_has(_offer_ids(Server.request_talk(PLAYER_ID, eule)), "scout_nachtwanderung", "nachts ja")
	_clock.set_time(THURSDAY, 4.0)
	await _go_to(eule)
	assert_true(Server.request_accept_quest(PLAYER_ID, "scout_nachtwanderung").ok, "auch kurz vor Sonnenaufgang")


func test_5_fog_run_only_in_fog_and_without_marker() -> void:
	_state().quest_log.load_from_dict({"completed": ["main_3_2"]})
	_state().progression.add_xp(420, ["orientierung"])
	var eule: Npc = _npc("Eule")
	_clock.set_time(WEDNESDAY, 12.0)
	await _go_to(eule)
	_clock.force_weather("sonnig")
	assert_does_not_have(_offer_ids(Server.request_talk(PLAYER_ID, eule)), "scout_nebellauf", "bei Sonne nicht")
	assert_false(Server.request_accept_quest(PLAYER_ID, "scout_nebellauf").ok)
	_clock.force_weather("nebel")
	assert_has(_offer_ids(Server.request_talk(PLAYER_ID, eule)), "scout_nebellauf", "bei Nebel ja")
	assert_true(Server.request_accept_quest(PLAYER_ID, "scout_nebellauf").ok)
	_clock.force_weather("sonnig")
	assert_true(_state().quest_log.is_active("scout_nebellauf"), "Nebel weg: Lauf geht trotzdem weiter")

	# Die Peilung im Auftrag passt zur Welt: von der Eule zum Fuchsenhubel.
	var goal: GoToObjective = GameData.get_quest("scout_nebellauf").objectives[0] as GoToObjective
	var hill: Node3D = _main.get_node("World/FuchsenhubelLocation")
	assert_eq(goal.compass_bearing, roundi(MapImage.bearing(eule.global_position, hill.global_position)))
	assert_string_contains(goal.description, "%d°" % goal.compass_bearing)
	var markers: QuestMarkers = get_tree().get_first_node_in_group(QuestMarkers.GROUP) as QuestMarkers
	assert_false(markers.is_revealed("scout_nebellauf", 0, goal), "Kompass-Rätsel: zuerst keine Markierung")
	_clock.forced_weather = null


func test_6_board_keeps_notes_for_later() -> void:
	var board: DeedBoard = _main.get_node("World/Interactables/DeedBoardHeim") as DeedBoard
	await _go_to(board)
	var brunnen: QuestData = GameData.get_quest("gt_brunnen")
	brunnen.only_weathers = ["regen"] as Array[String]  # nur für diesen Test
	_clock.force_weather("sonnig")
	_state().quest_log.load_from_dict({})
	_state().deed_board.last_day = ServerTime.day_index()
	_state().deed_board.offered.assign(["gt_wegweiser", "gt_brunnen"])
	var talk: TalkResult = Server.request_use_board(PLAYER_ID, board)
	assert_eq(_offer_ids(talk), ["gt_wegweiser"] as Array[String], "der Regen-Zettel ist noch nicht dran")
	assert_string_contains(talk.text, "Erst später")
	assert_string_contains(talk.text, "bei Regen")
	assert_has(_state().deed_board.offered, "gt_brunnen", "… bleibt aber hängen")
	assert_false(Server.request_accept_quest(PLAYER_ID, "gt_brunnen").ok)
	_clock.force_weather("regen")
	assert_has(_offer_ids(Server.request_use_board(PLAYER_ID, board)), "gt_brunnen", "bei Regen anzunehmen")
	brunnen.only_weathers.clear()
	_clock.forced_weather = null
