# Schenken und Tauschen (E-166): zwei Personen, der Test spielt den Server.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/trade"
const ME: int = Server.LOCAL_PLAYER_ID
const GUEST: int = 77

var _main: Node
var _sync: PlayerSync
var _trades: TradeService
var _guest_key: String = ""


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_guest_key = ""
	await _start()


func after_each() -> void:
	_stop()
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_sync = _main.get_node("PlayerSync")
	_trades = Server.trades
	await wait_physics_frames(2)
	if _guest_key.is_empty():
		_guest_key = (_main.get_node("SaveSession") as SaveSession).resolve_account("")["access_key"]
	assert_true(_sync.server_add_player(GUEST, "Dachs", _guest_key))
	_place_guest(2.0)
	await wait_physics_frames(2)


func _stop() -> void:
	_main.free()
	Server.reset()


# Den Gast so viele Meter neben die eigene Figur stellen.
func _place_guest(distance: float) -> void:
	var me: Vector3 = Server.get_player_node(ME).global_position
	_sync.server_teleport(GUEST, WorldPosition.of(me + Vector3(distance, 0, 0)), 0.0)


func _bag(player_id: int) -> Inventory:
	return Server.get_state(player_id).inventory


# Die gefragte Person antwortet; danach ist die Pause bis zur nächsten Frage vorbei.
func _answer(player_id: int, is_yes: bool) -> void:
	assert_true(Server.asks.request_answer(player_id, is_yes).ok, "es gab eine Anfrage")
	Server.asks.tick(AskService.CONFIG.pause_seconds)


func _open_trade() -> void:
	assert_true(_trades.request_invite(ME, GUEST).ok)
	_answer(GUEST, true)


func _confirm(player_id: int) -> RequestResult:
	return _trades.request_confirm(player_id, _trades.view_for(player_id)["revision"])


func test_a_gift_needs_a_yes() -> void:
	_bag(ME).add("holz", 5)
	assert_true(_trades.request_gift(ME, GUEST, "holz", 3).ok)
	assert_eq(_bag(ME).count("holz"), 5, "vor der Antwort wechselt nichts die Hand")
	_answer(GUEST, false)
	assert_eq(_bag(ME).count("holz"), 5)
	assert_eq(_bag(GUEST).count("holz"), 0)
	_trades.request_gift(ME, GUEST, "holz", 3)
	_answer(GUEST, true)
	assert_eq(_bag(ME).count("holz"), 2)
	assert_eq(_bag(GUEST).count("holz"), 3)


func test_only_the_first_gift_to_a_person_gives_xp() -> void:
	_bag(ME).add("holz", 5)
	var progression: Progression = Server.get_state(ME).progression
	var before: int = progression.xp_total
	for i: int in 2:
		_trades.request_gift(ME, GUEST, "holz", 1)
		_answer(GUEST, true)
	assert_eq(progression.xp_total, before + TradeService.CONFIG.first_gift_xp)
	assert_eq(progression.get_stat("people_gifted"), 1)


func test_gift_is_refused_when_something_is_wrong() -> void:
	_bag(ME).add("holz", 5)
	_bag(ME).add("halstuch_eule", 1)
	assert_false(_trades.request_gift(ME, GUEST, "holz", 6).ok, "mehr als man hat")
	assert_false(_trades.request_gift(ME, GUEST, "holz", 0).ok, "nichts")
	assert_false(_trades.request_gift(ME, GUEST, "holz", -3).ok, "negativ")
	assert_false(_trades.request_gift(ME, GUEST, "gibtsnicht", 1).ok, "unbekannt")
	assert_false(_trades.request_gift(ME, GUEST, "halstuch_eule", 1).ok, "gehört zur Geschichte")
	assert_false(_trades.request_gift(ME, ME, "holz", 1).ok, "sich selbst")
	assert_false(_trades.request_gift(ME, 99, "holz", 1).ok, "niemand")
	_place_guest(TradeService.CONFIG.max_distance + 5.0)
	assert_false(_trades.request_gift(ME, GUEST, "holz", 1).ok, "zu weit weg")
	_place_guest(2.0)
	Server.get_state(GUEST).blocked.append(Server.get_state(ME).account_id)
	assert_false(_trades.request_gift(ME, GUEST, "holz", 1).ok, "blockiert")
	assert_eq(_bag(ME).count("holz"), 5)


func test_gift_that_is_gone_before_the_yes_changes_nothing() -> void:
	_bag(ME).add("holz", 5)
	_trades.request_gift(ME, GUEST, "holz", 5)
	_bag(ME).remove("holz", 1)
	_answer(GUEST, true)
	assert_eq(_bag(ME).count("holz"), 4)
	assert_eq(_bag(GUEST).count("holz"), 0)


func test_full_bag_keeps_the_gift_with_the_giver() -> void:
	_bag(ME).add("holz", 5)
	_fill(GUEST, "stein")
	_trades.request_gift(ME, GUEST, "holz", 5)
	_answer(GUEST, true)
	assert_eq(_bag(ME).count("holz"), 5)
	assert_eq(_bag(GUEST).count("holz"), 0)


func _fill(player_id: int, item_id: String) -> void:
	_bag(player_id).add(item_id, _bag(player_id).get_free_space(item_id))


func test_trade_needs_both_confirmations() -> void:
	_bag(ME).add("holz", 5)
	_bag(GUEST).add("stein", 4)
	_open_trade()
	assert_true(_trades.request_offer(ME, "holz", 5).ok)
	assert_true(_trades.request_offer(GUEST, "stein", 2).ok)
	assert_eq(_trades.view_for(ME)["theirs"], {"stein": 2})
	assert_true(_confirm(ME).ok)
	assert_true(_trades.view_for(GUEST)["they_confirmed"])
	assert_eq(_bag(ME).count("holz"), 5, "eine Bestätigung reicht nicht")
	assert_true(_confirm(GUEST).ok)
	assert_eq([_bag(ME).count("holz"), _bag(ME).count("stein")], [0, 2])
	assert_eq([_bag(GUEST).count("holz"), _bag(GUEST).count("stein")], [5, 2])
	assert_eq(_trades.view_for(ME), {}, "der Tausch ist zu Ende")


func test_every_change_needs_new_confirmations() -> void:
	_bag(ME).add("holz", 5)
	_bag(GUEST).add("stein", 4)
	_open_trade()
	_trades.request_offer(ME, "holz", 5)
	_trades.request_offer(GUEST, "stein", 4)
	var seen: int = _trades.view_for(ME)["revision"]
	_confirm(ME)
	_trades.request_offer(GUEST, "stein", 1)
	assert_false(_trades.view_for(ME)["i_confirmed"], "die Bestätigung gilt nicht mehr")
	assert_false(_trades.request_confirm(ME, seen).ok, "die alte Fassung kann man nicht mehr bestätigen")
	assert_true(_confirm(GUEST).ok)
	assert_eq(_bag(ME).count("holz"), 5, "nichts getauscht")


func test_trade_checks_the_bags_again_at_the_end() -> void:
	_bag(ME).add("holz", 5)
	_bag(GUEST).add("stein", 4)
	_open_trade()
	_trades.request_offer(ME, "holz", 5)
	_trades.request_offer(GUEST, "stein", 4)
	_confirm(ME)
	_bag(GUEST).remove("stein", 1)
	assert_false(_confirm(GUEST).ok, "der Gast hat nicht mehr alles")
	assert_eq([_bag(ME).count("holz"), _bag(GUEST).count("stein")], [5, 3], "nichts verändert")
	assert_false(_trades.view_for(ME)["i_confirmed"], "man kann das Angebot anpassen")


func test_full_bags_can_still_swap() -> void:
	_fill(ME, "holz")
	_fill(GUEST, "stein")
	var amount: int = GameData.get_item("holz").max_stack
	assert_eq(amount, GameData.get_item("stein").max_stack, "gleich grosse Stapel")
	_open_trade()
	_trades.request_offer(ME, "holz", amount)
	_trades.request_offer(GUEST, "stein", amount)
	_confirm(ME)
	assert_true(_confirm(GUEST).ok, "was weggeht, macht Platz")
	assert_eq(_bag(ME).count("stein"), amount)


func test_empty_trade_and_foreign_things_are_refused() -> void:
	assert_false(_trades.request_offer(ME, "holz", 1).ok, "ohne Tausch")
	assert_false(_trades.request_confirm(ME, 1).ok)
	_open_trade()
	assert_false(_confirm(ME).ok, "leerer Tisch")
	assert_false(_trades.request_offer(ME, "holz", 1).ok, "hat man nicht")
	_bag(ME).add("pfadikrawatte", 1)
	assert_false(_trades.request_offer(ME, "pfadikrawatte", 1).ok, "die Krawatte gibt man nicht weg")
	assert_false(_trades.request_invite(ME, GUEST).ok, "nur ein Tausch auf einmal")


func test_walking_away_or_leaving_ends_the_trade() -> void:
	_open_trade()
	_place_guest(TradeService.CONFIG.max_distance + 5.0)
	_trades.tick()
	assert_eq(_trades.view_for(ME), {}, "zu weit weg")
	_place_guest(2.0)
	_open_trade()
	_sync.server_remove_player(GUEST)
	assert_eq(_trades.view_for(ME), {}, "der Gast ist gegangen")


func test_manipulated_requests_are_refused() -> void:
	_bag(ME).add("holz", 5)
	for args: Array in [[], ["gift"], ["gift", [ME, "holz"]], ["gift", ["1", "holz", 1]], ["offer", [1, "holz"]],
			["confirm", ["1"]], ["cancel", [1]], ["steal", []], [3, []]]:
		assert_false(Client._run_action(GUEST, &"trade", args).ok, str(args))
	assert_eq(_bag(ME).count("holz"), 5)


# Absturz gleich nach dem Tausch: Beide Rucksäcke stehen in derselben Buchung, also genau einmal getauscht.
func test_trade_happens_exactly_once_after_a_crash() -> void:
	_bag(ME).add("holz", 5)
	_bag(GUEST).add("stein", 4)
	await wait_process_frames(2)
	_open_trade()
	_trades.request_offer(ME, "holz", 5)
	_trades.request_offer(GUEST, "stein", 4)
	_confirm(ME)
	_confirm(GUEST)
	await wait_process_frames(2)
	var journal: Array[Dictionary] = SaveStore.new(ROOT).read_journal()
	assert_eq((journal.back()["players"] as Dictionary).size(), 2, "eine Buchung für beide")
	(_main.get_node("SaveSession") as SaveSession).simulate_crash()
	for i: int in 2:
		_stop()
		await _start()
		assert_eq([_bag(ME).count("holz"), _bag(ME).count("stein")], [0, 4], "Start %d" % (i + 1))
		assert_eq([_bag(GUEST).count("holz"), _bag(GUEST).count("stein")], [5, 0], "Start %d" % (i + 1))


func test_window_opens_for_a_trade_and_closing_ends_it() -> void:
	_bag(ME).add("holz", 5)
	var hud: Hud = _main.get_node("HUD")
	_open_trade()
	assert_true(hud.get_open_panel() is TradePanel, "geht von selbst auf")
	var panel: TradePanel = hud.get_open_panel()
	(panel.find_child("Bag", true, false).find_child("holz", true, false).get_child(-1) as Button).pressed.emit()
	assert_eq(_trades.view_for(ME)["mine"], {"holz": 5}, "«Alle» legt alles hin")
	hud.close_panel()
	assert_eq(_trades.view_for(GUEST), {}, "Fenster zu, Tausch zu Ende")
	panel.open_gift(GUEST, "Dachs")
	hud.open_panel(panel)
	(panel.find_child("Bag", true, false).find_child("holz", true, false).get_child(1) as Button).pressed.emit()
	assert_string_contains(Server.asks.view_of(GUEST)["text"], "Holz")
