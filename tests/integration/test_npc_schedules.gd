# Tagespläne der Figuren (Konzept 2 «NPC-Tagesabläufe»): Regeln, Daten, ein ganzer Spieltag im echten
# Spiel, Marktstand am Mittwoch, Karte – und dass keine Figur je springt (ganze Woche, Minute für Minute).
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
## Tag 0 ist ein Montag.
const MONDAY: int = 0
const WEDNESDAY: int = 2
const THURSDAY: int = 3
const SATURDAY: int = 5
const SUNDAY: int = 6
## Mehr als so viele Meter pro Spielminute = Sprung (gehen: 1.3 m/s × 2 s = 2.6 m).
const MAX_STEP_PER_MINUTE: float = 4.0  # bei normalem Gehtempo (NpcSchedule.walk_speed 1.3)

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
	await wait_physics_frames(30)  # Gelände, das nach den Sprüngen noch lädt, fertig werden lassen
	SaveSession.enabled = true
	_clock.forced_weather = null
	remove_child(_main)
	_main.free()
	Server.reset()


func _npc(node_name: String) -> Npc:
	return _main.get_node("World/Interactables/" + node_name) as Npc


func _spot(spot_id: String) -> Vector3:
	for spot: NpcSpot in get_tree().get_nodes_in_group(NpcSpot.GROUP):
		if spot.spot_id == spot_id:
			return spot.global_position
	return Vector3.INF


func _set_time(day: int, hour: float) -> void:
	_clock.set_time(day, hour)
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.use_schedule and npc.data.schedule != null:
			npc.follow_schedule()


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _scheduled_npcs() -> Array[Npc]:
	var result: Array[Npc] = []
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.schedule != null and npc.use_schedule:
			result.append(npc)
	return result


func _entry(from_hour: float, spot_id: String, days: Array = [], weathers: Array = []) -> NpcScheduleEntry:
	var entry := NpcScheduleEntry.new()
	entry.from_hour = from_hour
	entry.spot_id = spot_id
	entry.only_weekdays.assign(days)
	entry.only_weathers.assign(weathers)
	return entry


func test_1_rules_of_a_schedule() -> void:
	var schedule := NpcSchedule.new()
	schedule.entries.assign([_entry(0.0, "bett"), _entry(5.0, "backstube"), _entry(12.0, "brunnen"),
		_entry(12.0, "backstube", [], ["regen"]), _entry(12.0, "markt", [2]), _entry(21.0, "bett")])
	var state: Dictionary = schedule.state_at(MONDAY, 12.5, "sonnig", "sonnig")
	assert_eq((state["entry"] as NpcScheduleEntry).spot_id, "brunnen", "spätester erreichter Eintrag")
	assert_eq((state["previous"] as NpcScheduleEntry).spot_id, "backstube", "kommt von der Backstube")
	assert_almost_eq(float(state["minutes"]), 30.0, 0.01)
	assert_eq((schedule.state_at(MONDAY, 12.5, "regen", "") ["entry"] as NpcScheduleEntry).spot_id, "backstube",
		"Regen-Eintrag steht danach und gewinnt")
	assert_eq((schedule.state_at(WEDNESDAY, 12.5, "sonnig", "") ["entry"] as NpcScheduleEntry).spot_id, "markt",
		"Mittwochs-Eintrag")
	assert_eq((schedule.state_at(MONDAY, 4.0, "sonnig", "") ["entry"] as NpcScheduleEntry).spot_id, "bett")
	schedule.entries.remove_at(0)  # ohne Eintrag um 0 Uhr gilt nachts noch der letzte von gestern
	state = schedule.state_at(MONDAY, 2.0, "sonnig", "sonnig")
	assert_eq((state["entry"] as NpcScheduleEntry).from_hour, 21.0)
	assert_almost_eq(float(state["minutes"]), 300.0, 0.01, "seit gestern 21 Uhr")


func test_2_schedule_data_is_valid() -> void:
	var weather_ids: Array[String] = []
	for weather: WeatherData in WeatherTable.all():
		weather_ids.append(weather.id)
	var npcs: Array[Npc] = _scheduled_npcs()
	assert_gte(npcs.size(), 6, "mindestens sechs Figuren haben einen Tagesplan")
	for npc: Npc in npcs:
		var schedule: NpcSchedule = npc.data.schedule
		assert_false(schedule.entries.is_empty(), npc.data.id)
		for entry: NpcScheduleEntry in schedule.entries:
			var spot_ids: Array[String] = entry.via.duplicate()
			spot_ids.append(entry.spot_id)
			for spot_id: String in spot_ids:
				if not spot_id.is_empty():
					assert_ne(_spot(spot_id), Vector3.INF, "%s: Treffpunkt «%s» steht in der Welt" % [npc.data.id, spot_id])
			for weekday: int in entry.only_weekdays:
				assert_between(weekday, 0, 6, npc.data.id)
			for weather_id: String in entry.only_weathers:
				assert_has(weather_ids, weather_id, "%s: Wetter gibt es" % npc.data.id)
		for weekday: int in 7:
			assert_false(schedule.state_at(weekday, 0.0, "sonnig", "sonnig").is_empty(),
				"%s: hat an jedem Tag einen Eintrag" % npc.data.id)


func test_3_a_day_in_lindwil() -> void:
	var gisler: Npc = _npc("Gisler")
	_set_time(MONDAY, 6.0)
	var bakery: Vector3 = gisler.global_position
	assert_string_contains(gisler.figure_text.activity, "backt Brot", "Tätigkeit unter dem Namen")
	assert_eq((gisler.get_node("Visual/Animator") as FigureAnimator).rest_move, FigureMoves.KNEAD, "knetet dazu Teig")
	_set_time(MONDAY, 12.03)
	assert_true(gisler.is_walking, "um 12 Uhr geht er los")
	var halfway: float = _flat_distance(gisler.global_position, bakery)
	assert_gt(halfway, 1.0)
	assert_lt(halfway, _flat_distance(_spot("brunnen_gisler"), bakery), "unterwegs zwischen Backstube und Brunnen")
	_set_time(MONDAY, 12.5)
	assert_false(gisler.is_walking)
	assert_lt(_flat_distance(gisler.global_position, _spot("brunnen_gisler")), 0.1, "Mittagspause am Brunnen")
	assert_almost_eq(gisler.global_position.y, (_main.get_node("World") as GameWorld).ground_position(gisler.global_position).y,
		0.01, "steht auf dem Boden")

	# Ansprechen: Der Server findet ihn am neuen Ort, der Gruss passt zur Tätigkeit (nach der Schicht).
	_set_time(MONDAY, 18.5)
	_player.global_position = gisler.global_position + Vector3(1.2, 0.1, 0)
	await wait_physics_frames(3)
	var talk: TalkResult = Server.request_talk(PLAYER_ID, gisler)
	assert_not_null(talk, "auf der Bank am Dorfplatz ansprechbar")
	assert_string_contains(talk.text, "Feierabend!")
	Server.talks.end(PLAYER_ID)

	_set_time(MONDAY, 15.0)
	var shop: Vector3 = gisler.global_position  # vor der Bäckerei
	_clock.force_weather("regen")
	_set_time(MONDAY, 12.5)
	assert_lt(_flat_distance(gisler.global_position, shop), 0.1, "bei Regen isst er in der Backstube")
	_clock.forced_weather = null


func test_3b_nobody_walks_off_during_a_talk() -> void:
	var gisler: Npc = _npc("Gisler")
	_set_time(MONDAY, 12.03)
	assert_true(gisler.is_walking)
	_player.global_position = gisler.global_position + Vector3(1.2, 0.1, 0)
	await wait_physics_frames(2)
	assert_not_null(Server.request_talk(PLAYER_ID, gisler))
	var place: Vector3 = gisler.global_position
	_clock.total_minutes += 10.0
	await wait_physics_frames(3)
	assert_almost_eq(gisler.global_position, place, Vector3.ONE * 0.05, "bleibt stehen, solange man spricht")
	assert_false(gisler.is_walking)

	Client.end_talk()
	await wait_physics_frames(2)
	assert_almost_eq(gisler.global_position, place, Vector3.ONE * 0.1, "geht von dort weiter und springt nicht")
	assert_true(gisler.is_walking)
	_clock.total_minutes += 21.0  # nach doppelt so langer Zeit ist der Rückstand aufgeholt
	await wait_physics_frames(2)
	assert_almost_eq(gisler.own_minutes(_clock), _clock.total_minutes, 0.01)
	assert_lt(_flat_distance(gisler.global_position, _spot("brunnen_gisler")), 0.1)

	# Weggehen beendet das Gespräch auch.
	Server.request_talk(PLAYER_ID, gisler)
	_player.global_position = gisler.global_position + Vector3(1.2, 0.1, 0)
	await wait_physics_frames(2)
	Server.request_talk(PLAYER_ID, gisler)
	assert_true(gisler.is_held)
	_player.global_position += Vector3(20, 0, 0)
	Server.talks.tick()
	assert_false(gisler.is_held)


func test_4_market_on_wednesday() -> void:
	var imhof: Npc = _npc("Imhof")
	var market: TimedPresence = _main.get_node("World/Markt") as TimedPresence
	_set_time(THURSDAY, 10.0)
	market.update_now()
	assert_false(market.is_present(), "Donnerstag: kein Marktstand")
	assert_gt(_flat_distance(imhof.global_position, _spot("markt_imhof")), 10.0, "Frau Imhof ist im Laden")
	_set_time(WEDNESDAY, 10.0)
	market.update_now()
	assert_true(market.is_present(), "Mittwoch: Marktstand steht")
	assert_lt(_flat_distance(imhof.global_position, _spot("markt_imhof")), 0.1, "Frau Imhof steht am Stand")
	_player.global_position = imhof.global_position + Vector3(-1.8, 0.1, 0)
	await wait_physics_frames(3)
	assert_eq(Server.request_talk(PLAYER_ID, imhof).shop_id, "dorfladen", "der Laden kommt mit an den Markt")
	Server.talks.end(PLAYER_ID)


func test_5_weekend_and_evening() -> void:
	_set_time(SATURDAY, 16.0)
	assert_lt(_flat_distance(_npc("Vreni").global_position, _spot("vreni_heim")), 0.1, "Samstag: Pfadi-Nachmittag im Heim")
	assert_lt(_flat_distance(_npc("Ayla").global_position, _spot("ayla_feuer")), 0.1)
	_set_time(SUNDAY, 10.5)
	assert_string_contains(_npc("Gisler").figure_text.activity, "Sonntagsspaziergang")
	_clock.force_weather("sonnig")
	_set_time(MONDAY, 20.5)
	assert_lt(_flat_distance(_npc("Eule").global_position, _spot("eule_feuer")), 0.1, "abends erzählt die Eule am Feuer")
	_set_time(MONDAY, 19.0)
	assert_lt(_flat_distance(_npc("Rueegg").global_position, _spot("rueegg_hochsitz")), 0.1, "der Förster auf dem Hochsitz")
	_clock.forced_weather = null


func test_6_map_shows_where_people_are() -> void:
	_set_time(MONDAY, 12.5)
	var map: MapPanel = null
	for node: Node in _main.find_children("*", "", true, false):
		if node is MapPanel:
			map = node as MapPanel
	assert_not_null(map, "Kartenfenster gefunden")
	Server.get_state(PLAYER_ID).explored = ExploredMap.new()  # was die Tests vorher unterwegs aufgedeckt haben, zählt nicht
	Server.exploration.clear()
	map.refresh()
	assert_true(map.npc_positions().is_empty(), "im Nebel sieht man niemanden")
	Server.exploration.reveal_valley(PLAYER_ID)
	var names: Array[String] = []
	for npc: Npc in map.npc_positions():
		names.append(npc.data.id)
	assert_has(names, "npc_gisler")
	assert_has(names, "npc_eule")


func test_7_companions_ignore_the_schedule() -> void:
	_set_time(MONDAY, 10.0)
	var companions: CompanionManager = get_tree().get_first_node_in_group(CompanionManager.GROUP) as CompanionManager
	var luca: Npc = _npc("Luca")
	_player.global_position = luca.global_position + Vector3(1.2, 0.1, 0)
	await wait_physics_frames(3)
	assert_true(companions.request_come(PLAYER_ID, "npc_luca").ok)
	var figure: Npc = companions.companion_of(PLAYER_ID)
	assert_false(figure.use_schedule, "der Begleiter folgt der Spielfigur")
	assert_true(companions.request_dismiss(PLAYER_ID).ok)
	await wait_physics_frames(2)  # die Begleiter-Figur wird erst im nächsten Bild freigegeben


func test_8_nobody_ever_jumps() -> void:
	# Ganze Woche mit dem echten Wetter, dann eine Regenwoche: Minute für Minute darf keine Figur weiter
	# «springen», als sie gehen kann (z. B. Weg nicht fertig, bevor der nächste Eintrag beginnt).
	var npcs: Array[Npc] = _scheduled_npcs()
	for rainy: bool in [false, true]:
		if rainy:
			_clock.force_weather("regen")
		var last: Dictionary = {}
		var jumps: Array[String] = []
		for minute: int in range(0, 7 * 1440, 1):
			_clock.set_time(minute / 1440, (minute % 1440) / 60.0)
			for npc: Npc in npcs:
				npc.follow_schedule()
				if last.has(npc) and _flat_distance(npc.global_position, last[npc]) > _max_step(npc) \
						and jumps.size() < 10:
					jumps.append("%s %s %02d:%02d (%.0f m)" % [npc.data.id, _clock.weekday_name(),
						(minute % 1440) / 60, minute % 60, _flat_distance(npc.global_position, last[npc])])
				last[npc] = npc.global_position
		assert_eq(jumps, [] as Array[String], "keine Sprünge%s" % (" (Regen)" if rainy else ""))
	_clock.forced_weather = null


# Kiwi rennt: Wer schneller geht, darf in einer Minute auch weiter kommen.
func _max_step(npc: Npc) -> float:
	return MAX_STEP_PER_MINUTE * maxf(npc.data.schedule.walk_speed / NpcSchedule.new().walk_speed, 1.0)


func test_9_figures_stand_on_top_of_paths() -> void:
	var world: GameWorld = _main.get_node("World")
	var street: TerrainPath = null
	for path: TerrainPath in world.streamer.world_data.paths:
		if path.name == "Weg Alp":
			street = path
	var middle: Vector2 = street.points[0].lerp(street.points[1], 0.5)
	var on_path: Vector3 = world.ground_position(Vector3(middle.x, 0, middle.y))
	var lift: float = world.path_lift_at(on_path)
	assert_between(lift, street.lift * 0.5, street.lift + 0.2, "Weg liegt über dem Boden")
	assert_almost_eq(world.path_lift_at(world.ground_position(Vector3(5, 0, 110))), 0.1, 0.001, "Pflaster des Dorfplatzes liegt über dem Boden")
	assert_eq(world.path_lift_at(on_path + Vector3.UP * 2.0), 0.0, "auf einem Steg darüber gilt das nicht")
	var gubler: Npc = _npc("Gubler")  # ohne Tagesplan: bleibt, wo der Test ihn hinstellt
	var home: Vector3 = gubler.global_position
	gubler.global_position = on_path
	await wait_physics_frames(60)
	assert_almost_eq((gubler.get_node("Visual/Model") as Node3D).position.y, lift, 0.01, "Schuhe auf der Wegfläche")
	gubler.global_position = home
