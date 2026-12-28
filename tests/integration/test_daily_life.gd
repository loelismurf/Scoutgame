# Alltagssysteme im echten Spiel: Energie, Rasten, Essen, Laden, Jobs und Gute-Tat-Brett.
# Alles läuft über die Server-Anfragen – so, wie es Fenster und Welt-Objekte auch tun.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID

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
	ServerTime.offset_seconds = 0
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _node(path: String) -> Node3D:
	return _main.get_node("World/Interactables/" + path)


func _go_to(target: Node3D) -> void:
	if target is Npc:
		(target as Npc).follow_schedule()  # nach dem Verstellen der Uhr gleich an den neuen Ort
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _use(spot_name: String) -> void:
	var spot: TaskSpot = _node(spot_name) as TaskSpot
	await _go_to(spot)
	assert_true(Server.request_interact(PLAYER_ID, spot.get_node("Interactable") as Interactable).ok,
		"%s benutzt" % spot_name)


func test_1_energy_rest_and_food() -> void:
	var energy: NeedData = GameData.get_need("energy")
	assert_eq(_state().needs.value("energy"), energy.max_value, "voll beim Start")
	_state().needs.change("energy", -90.0)
	assert_true(_state().needs.is_low("energy"))
	assert_almost_eq(_state().needs.speed_factor(), energy.low_speed_factor, 0.001, "müde = etwas langsamer")
	var log: Node3D = _node("RestLogFeuer")
	assert_false(Server.request_rest(PLAYER_ID, log).ok, "zu weit weg")
	await _go_to(log)
	assert_true(Server.request_rest(PLAYER_ID, log).ok)
	assert_almost_eq(_state().needs.value("energy"), 10.0 + energy.rest_amount, 0.001)
	_state().inventory.add("brot", 1)
	assert_true(Server.request_eat(PLAYER_ID, "brot").ok)
	assert_eq(_state().inventory.count("brot"), 0)
	assert_almost_eq(_state().needs.value("energy"), 10.0 + energy.rest_amount + 25.0, 0.001)
	assert_false(Server.request_eat(PLAYER_ID, "holz").ok, "Holz isst man nicht")


func test_2_shop_buy_and_sell() -> void:
	var batzen_before: int = _state().progression.batzen
	assert_false(Server.request_buy(PLAYER_ID, "baeckerei", "brot", 1).ok, "nur im Laden")
	await _go_to(_node("Gisler"))
	assert_true(Server.request_buy(PLAYER_ID, "baeckerei", "brot", 2).ok)
	assert_eq(_state().inventory.count("brot"), 2)
	assert_eq(_state().progression.batzen, batzen_before - 8)
	assert_false(Server.request_buy(PLAYER_ID, "baeckerei", "naegel", 1).ok, "Nägel gibt es im Dorfladen")
	assert_false(Server.request_buy(PLAYER_ID, "baeckerei", "zopf", 50).ok, "zu wenig Batzen")
	assert_false(Server.request_buy(PLAYER_ID, "baeckerei", "brot", -3).ok, "negative Menge")
	_state().inventory.add("beeren", 2)
	assert_true(Server.request_sell(PLAYER_ID, "baeckerei", "beeren", 2).ok)
	assert_false(Server.request_sell(PLAYER_ID, "baeckerei", "beeren", 1).ok, "keine mehr da")
	assert_false(Server.request_sell(PLAYER_ID, "baeckerei", "brot", 1).ok, "ohne Verkaufspreis")
	var talk: TalkResult = Server.request_talk(PLAYER_ID, _node("Gisler") as Npc)
	assert_eq(talk.shop_id, "baeckerei", "Dialog bietet den Laden an")


func test_3_bakery_shift_pays_wage() -> void:
	_clock.set_time(0, 20.0)
	await _go_to(_node("Gisler"))
	assert_false(Server.request_accept_quest(PLAYER_ID, "job_baeckerei").ok, "abends geschlossen")
	_clock.set_time(1, 6.0)
	await _go_to(_node("Gisler"))  # Tagesplan: abends auf der Bank am Dorfplatz, morgens in der Backstube
	assert_true(Server.request_accept_quest(PLAYER_ID, "job_baeckerei").ok)
	var batzen_before: int = _state().progression.batzen
	var energy_before: float = _state().needs.value("energy")
	for spot_name: String in ["BaeckereiTeig", "BaeckereiOfen", "BaeckereiKorb", "BaeckereiTeig",
			"BaeckereiOfen", "BaeckereiKorb"]:
		await _use(spot_name)
	assert_lt(_state().needs.value("energy"), energy_before, "Arbeit macht müde")
	await _go_to(_node("Gisler"))
	Server.request_talk(PLAYER_ID, _node("Gisler") as Npc)
	assert_false(_state().quest_log.is_active("job_baeckerei"), "Schicht fertig")
	assert_eq(_state().progression.batzen, batzen_before + 40, "Lohn Stufe 1")
	assert_eq(_state().progression.get_stat("jobs_done"), 1)
	assert_true(_state().progression.has_badge("erster_lohn"))
	assert_true(Server.request_accept_quest(PLAYER_ID, "job_baeckerei").ok, "Schicht wiederholbar")


func test_4_good_deed_board() -> void:
	var board: DeedBoard = _node("DeedBoardHeim") as DeedBoard
	assert_null(Server.request_use_board(PLAYER_ID, board), "zu weit weg")
	await _go_to(board)
	var talk: TalkResult = Server.request_use_board(PLAYER_ID, board)
	assert_eq(talk.offers.size(), GameData.good_deeds.start_count, "drei Zettel beim ersten Besuch")
	assert_eq(Server.request_use_board(PLAYER_ID, board).offers.size(), 3, "am selben Tag nicht mehr")
	ServerTime.offset_seconds = 86400 * 5  # fünf Tage weg: Brett voll, aber nicht übervoll
	assert_eq(Server.request_use_board(PLAYER_ID, board).offers.size(), GameData.good_deeds.max_count)

	# Die Wegweiser-Aufgabe gezielt aufhängen und erledigen.
	if "gt_wegweiser" not in _state().deed_board.offered:
		_state().deed_board.offered[0] = "gt_wegweiser"
	assert_true(Server.request_accept_quest(PLAYER_ID, "gt_wegweiser").ok)
	assert_false("gt_wegweiser" in _state().deed_board.offered, "Zettel ist vom Brett genommen")
	var batzen_before: int = _state().progression.batzen
	await _use("WegweiserNord")
	await _go_to(_node("Rueegg"))
	Server.request_talk(PLAYER_ID, _node("Rueegg") as Npc)
	assert_eq(_state().progression.get_stat("good_deeds"), 1)
	assert_eq(_state().progression.batzen, batzen_before + GameData.good_deeds.batzen_per_deed)
	assert_false(_state().quest_log.is_completed("gt_wegweiser"), "gute Taten sind wiederholbar")


func test_5_network_actions_reject_bad_values() -> void:
	assert_false(Client.handle_action(PLAYER_ID, &"buy", ["baeckerei", "brot"], WorldPosition.of(_player.global_position)),
		"falsche Anzahl Werte")
	assert_false(Client.handle_action(PLAYER_ID, &"eat", [42], WorldPosition.of(_player.global_position)), "falscher Typ")
	assert_false(Client.handle_action(PLAYER_ID, &"steal", [], WorldPosition.of(_player.global_position)), "unbekannt")


func test_6_clock_weather_and_sky() -> void:
	_clock.set_time(3, 13.5)
	assert_eq(_clock.weekday_name(), "Donnerstag")
	assert_true(_clock.describe().begins_with("Donnerstag 13:30"))
	assert_true(_clock.is_daytime())
	# Gleicher Tag = gleiches Wetter (Server und Mitspieler rechnen es selbst aus).
	var weathers: Array[WeatherData] = WeatherTable.all()
	assert_eq(WeatherTable.for_day(42, 1907, weathers), WeatherTable.for_day(42, 1907, weathers))
	var seen: Dictionary = {}
	for day: int in 200:
		seen[WeatherTable.for_day(day, 1907, weathers).id] = true
	assert_gte(seen.size(), 5, "über 200 Tage kommt fast jedes Wetter vor")

	var sky: SkyController = _main.get_node("World/Sky")
	var sun: DirectionalLight3D = _main.get_node("World/Sun")
	_clock.force_weather("sonnig")
	sky.update_now()
	var noon_energy: float = sun.light_energy
	assert_lt(sun.rotation_degrees.x, -40.0, "Mittags steht die Sonne hoch")
	_clock.set_time(3, 1.0)
	sky.update_now()
	assert_lt(sun.light_energy, noon_energy * 0.5, "nachts nur Mondlicht")
	_clock.force_weather("regen")
	sky.update_now()
	assert_true((sky.get_node("Rain") as GPUParticles3D).emitting, "es regnet")
	assert_true(Server.request_rain_jump(PLAYER_ID).ok, "Sprung im Regen zählt")
	_check_wetness_and_mood(sky)
	_clock.force_weather("sonnig")
	assert_false(Server.request_rain_jump(PLAYER_ID).ok, "bei Sonne nicht")
	_clock.forced_weather = null


func test_7_sitting_on_a_bench() -> void:
	var bench := _node("BankDorfplatz") as RestSpot
	await _go_to(bench)
	var before: Vector3 = _player.global_position
	_player.sit_on(bench.seat_for(before))
	await wait_physics_frames(60)
	assert_true(_player.is_sitting())
	assert_lt(Vector2(_player.global_position.x - bench.global_position.x, _player.global_position.z - bench.global_position.z).length(),
		bench.half_width + 0.05, "sitzt auf der Bank")
	assert_gt(_player.get_facing_direction().dot(bench.global_basis.z), 0.95, "Blick nach vorn")
	var animator := _player.get_node("Visual/Animator") as FigureAnimator
	assert_eq(animator.get_current(), FigureMoves.SIT_BENCH)
	_player.stand_up()
	assert_lt(_player.global_position.distance_to(before), 0.5, "steht wieder vor der Bank")
	assert_false(animator.is_performing())


# Der Boden wird langsam nass und trocknet noch langsamer; die Nacht hat weniger Farbe als der Tag.
func _check_wetness_and_mood(sky: SkyController) -> void:
	_clock.force_weather("sonnig")
	sky.settle_wetness()
	assert_eq(sky._wetness, 0.0, "bei Sonne trocken")
	_clock.force_weather("regen")
	sky._update_wetness(5.0)
	assert_between(sky._wetness, 0.01, 0.5, "nach fünf Sekunden erst feucht")
	sky.settle_wetness()
	var soaked: float = sky._wetness
	assert_gt(soaked, 0.5, "im Regen nass")
	_clock.force_weather("sonnig")
	sky._update_wetness(5.0)
	assert_gt(sky._wetness, soaked * 0.8, "nach dem Regen noch nass")
	sky.settle_wetness()

	var environment: Environment = (_main.get_node("World") as GameWorld).get_environment()
	_clock.set_time(3, 1.0)
	sky.update_now()
	var night: float = environment.adjustment_saturation
	_clock.set_time(3, 13.0)
	sky.update_now()
	assert_gt(environment.adjustment_saturation, night, "Tag ist farbiger als die Nacht")
	_clock.set_time(3, 1.0)
	_clock.force_weather("regen")
	sky.update_now()
