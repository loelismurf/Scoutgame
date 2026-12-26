# Serverlogik der Pferde: kaufen, mieten, pflegen, Zubehör, Reitbeteiligung beider Seiten, Truhe, Speichern.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
const ROOT: String = "user://test_saves/horses"

var _main: Node
var _player: Player
var _state: PlayerState
var _clock: WorldClock
var _horses: HorseService


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	await _start()
	_state.progression.batzen = 2000


func after_each() -> void:
	_stop()


func after_all() -> void:
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_clock = _main.get_node("World/Clock")
	_clock.paused = true
	await wait_physics_frames(3)
	_state = Server.get_state(ME)
	_horses = Server.horses
	await _stand_at_stable()


func _stop() -> void:
	if _main == null:
		return
	remove_child(_main)
	_main.free()
	_main = null
	Server.reset()


func _stand_at_stable() -> void:
	var stable: Node3D = _main.get_node("World/Interactables/Reitstall")
	_player.global_position = stable.global_position + stable.global_basis * Vector3(3.4, 0.2, 4.0)
	await wait_physics_frames(3)


func _mine() -> Array[HorseRecord]:
	return _horses.records_of(_state.account_id)


func _buy_with_tack() -> HorseRecord:
	assert_true(_horses.request_buy(ME, "lindwil/sale/0").ok)
	var record: HorseRecord = _mine()[0]
	for tack_id: String in ["sattel_schule", "trense_schule"]:
		_horses.request_buy_tack(ME, tack_id)
		_horses.request_equip(ME, record.id, tack_id)
	return record


# Stellt die Uhr auf den nächsten Tag mit diesem Wochentag.
func _go_to_weekday(weekday: int) -> void:
	for ahead: int in range(1, 9):
		_clock.set_time(_clock.day() + 1, 10.0)
		if _clock.weekday() == weekday:
			return


func test_buying_costs_batzen_and_needs_the_stable() -> void:
	var offer: Dictionary = HorseStock.find("lindwil/sale/0")
	assert_true(_horses.request_buy(ME, "lindwil/sale/0").ok)
	assert_eq(_state.progression.batzen, 2000 - int(offer["price"]))
	assert_eq(_mine()[0].kind, HorseRecord.OWNED)
	assert_false(_horses.request_buy(ME, "lindwil/rent/0").ok, "Mietpferde kann man nicht kaufen")
	assert_false(_horses.request_buy(ME, "anderswo/sale/0").ok, "nur im Stall, bei dem man steht")
	_state.progression.batzen = 1
	assert_false(_horses.request_buy(ME, "lindwil/sale/1").ok, "zu teuer")
	_player.global_position.z -= 200.0
	assert_false(_horses.request_sell(ME, _mine()[0].id).ok, "verkaufen nur im Stall")
	await _stand_at_stable()
	var price: int = HorseService.sell_price(_mine()[0])
	assert_lt(price, int(offer["price"]), "kein Gewinn durch Hin- und Herverkaufen")
	assert_true(_horses.request_sell(ME, _mine()[0].id).ok)
	assert_eq(_state.progression.batzen, 1 + price)
	assert_true(_mine().is_empty())


func test_rental_comes_saddled_and_ends() -> void:
	assert_true(_horses.request_rent(ME, "lindwil/rent/0").ok)
	assert_false(_horses.request_rent(ME, "lindwil/rent/1").ok, "nur eines aufs Mal")
	assert_eq(_mine()[0].max_gait(), HorseRecord.RENNGALOPP, "fertig gesattelt")
	assert_false(_horses.request_sell(ME, _mine()[0].id).ok, "gehört mir nicht")
	_clock.set_time(_clock.day() + 2, 12.0)
	_horses.tick(1.0)
	assert_true(_mine().is_empty(), "Miete vorbei")


func test_care_fills_up_and_only_riding_uses_it() -> void:
	var record: HorseRecord = _buy_with_tack()
	_clock.set_time(_clock.day() + 20, 8.0)
	_horses.tick(1.0)
	assert_eq(record.food, 1.0, "Zeit allein macht nicht hungrig")
	assert_false(_horses.request_care(ME, record.id, "food").ok, "satt")
	record.food = 0.1
	assert_eq(record.max_gait(), HorseRecord.TRAB, "hungrig wird nicht galoppiert")
	var batzen: int = _state.progression.batzen
	assert_true(_horses.request_care(ME, record.id, "food").ok)
	assert_gt(record.food, 0.4)
	assert_eq(_state.progression.batzen, batzen - GameData.riding.feed_price)
	assert_gt(record.bond, 0.0, "Pflege schafft Vertrauen")
	record.clean = 0.0
	assert_false(_horses.request_care(ME, record.id, "clean").ok, "nicht alles gleichzeitig")
	assert_false(_horses.request_care(ME, record.id, "holder").ok, "nur bekannte Handgriffe")


func test_tack_is_bought_once_and_changes_the_ride() -> void:
	assert_gte(GameData.get_all_tack().size(), 40, "mindestens 40 Stücke")
	var record: HorseRecord = _buy_with_tack()
	assert_false(_horses.request_buy_tack(ME, "sattel_schule").ok, "schon gekauft")
	var before: float = record.gait_speed(HorseRecord.RENNGALOPP)
	_horses.request_buy_tack(ME, "sattel_distanz")
	assert_true(_horses.request_equip(ME, record.id, "sattel_distanz").ok)
	assert_eq(record.tack["saddle"], "sattel_distanz", "nur ein Sattel aufs Mal")
	assert_true(record.gait_speed(HorseRecord.RENNGALOPP) != before or record.stamina_seconds() > GameData.riding.stamina_seconds * record.get_breed().stamina)
	assert_false(_horses.request_equip(ME, record.id, "sattel_western").ok, "nicht gekauft")
	assert_true(_horses.request_unequip(ME, record.id, "sattel_distanz").ok)
	assert_false(record.has_saddle())


func test_every_piece_can_be_bought_and_worn() -> void:
	_state.progression.batzen = 100000
	var record: HorseRecord = _buy_with_tack()
	for piece: TackData in GameData.get_all_tack():
		if not piece.id in _state.tack:
			assert_true(_horses.request_buy_tack(ME, piece.id).ok, piece.id)
		assert_not_null(piece.icon, piece.id)
		assert_false(piece.effects.is_empty() and piece.description.is_empty(), piece.id)
		if piece.is_worn():
			assert_true(_horses.request_equip(ME, record.id, piece.id).ok, piece.id)
			assert_true(piece in record.worn(), piece.id)
	var visual: HorseVisual = autofree(HorseVisual.create(record.look()))
	assert_not_null(visual)


func test_share_only_on_agreed_days_and_cheaper_with_care() -> void:
	var offer: Dictionary = HorseStock.find("lindwil/share/0")
	assert_true(_horses.request_take_share(ME, "lindwil/share/0").ok)
	assert_false(_horses.request_take_share(ME, "lindwil/share/0").ok, "schon beteiligt")
	var record: HorseRecord = _mine()[0]
	var free_day: int = range(7).filter(func(day: int) -> bool: return not day in offer["days"])[0]
	_go_to_weekday(free_day)
	assert_false(_horses.request_mount(ME, record.id).ok, "nicht mein Reittag")
	_go_to_weekday(offer["days"][0])
	var batzen: int = _state.progression.batzen
	assert_true(_horses.request_mount(ME, record.id).ok)
	assert_eq(_state.progression.batzen, batzen - int(offer["fee"]), "Beitrag bezahlt")
	_horses.request_dismount(ME)
	assert_true(_horses.request_mount(ME, record.id).ok)
	assert_eq(_state.progression.batzen, batzen - int(offer["fee"]), "nur einmal am Tag")
	_horses.request_dismount(ME)
	_go_to_weekday(offer["days"][1])
	record.clean = 0.7
	assert_true(_horses.request_care(ME, record.id, "clean").ok)
	assert_eq(HorseService.share_fee_today(record, _clock.day()), ceili(int(offer["fee"]) * GameData.riding.care_discount), "gepflegt = günstiger")
	assert_true(_horses.request_end(ME, record.id).ok)
	assert_true(_mine().is_empty())


func test_villager_answers_an_offer_and_pays() -> void:
	var record: HorseRecord = _buy_with_tack()
	assert_false(_horses.request_offer(ME, record.id, [1], 5).ok, "zu wenige Tage")
	assert_false(_horses.request_offer(ME, record.id, [1, 3], 500).ok, "zu teuer")
	assert_true(_horses.request_offer(ME, record.id, [1, 3], 5).ok)
	_horses.tick(1.0)
	assert_true(record.share.is_empty(), "noch meldet sich niemand")
	_go_to_weekday(1)
	record.food = 0.2
	var batzen: int = _state.progression.batzen
	for second: int in 3:
		_horses.tick(1.0)
	assert_false(record.share.is_empty(), "jemand aus dem Dorf macht mit")
	assert_eq(_state.progression.batzen, batzen + 5, "ein Beitrag pro Reittag")
	assert_gt(record.food, 0.8, "und versorgt das Pferd")


func test_saddlebags_bring_the_chest_along() -> void:
	var record: HorseRecord = _buy_with_tack()
	_horses.request_buy_tack(ME, "satteltaschen")
	_horses.request_equip(ME, record.id, "satteltaschen")
	assert_true(_horses.request_mount(ME, record.id).ok)
	_player.global_position = (_main.get_node("World") as GameWorld).ground_position(Vector3(5, 0, 50), 0.1)
	await wait_physics_frames(3)
	_horses.request_dismount(ME)
	await wait_physics_frames(3)
	assert_true(_horses.has_chest_near(ME))


func test_horse_survives_a_restart() -> void:
	var record: HorseRecord = _buy_with_tack()
	record.food = 0.4
	assert_true(_horses.request_rename(ME, record.id, "Sternli").ok)
	assert_true(_horses.request_offer(ME, record.id, [0, 4], 4).ok)
	var horse_id: String = record.id
	await wait_physics_frames(3)
	_stop()
	await _start()
	assert_eq(_mine().size(), 1, "noch da")
	var again: HorseRecord = _horses.get_record(horse_id)
	assert_eq([again.horse_name, again.offer["days"], again.offer["fee"], again.tack.size()], ["Sternli", [0, 4], 4, record.tack.size()])
	assert_almost_eq(again.food, 0.4, 0.01)
	assert_true("sattel_schule" in _state.tack, "Zubehör bleibt")
	assert_true(_horses.request_sell(ME, horse_id).ok)
	_stop()
	await _start()
	assert_true(_mine().is_empty(), "verkauft bleibt verkauft")
