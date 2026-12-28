# Server-Teil der Pferde (Server.horses): kaufen, mieten, pflegen, reiten, Zubehör und Reitbeteiligung.
#
# Drei Wege zum Pferd:
#   Kaufen           Es gehört dir für immer. Du fütterst und putzt es und kannst es für eine Reitbeteiligung ausschreiben.
#   Mieten           Für einen Spieltag, fertig gesattelt.
#   Reitbeteiligung  Du reitest ein fremdes Pferd an festen Wochentagen und zahlst an jedem Tag, an dem du reitest, einen
#                    Beitrag. Wer das Pferd vor dem Reiten ganz pflegt, zahlt weniger.
# Pflege braucht ein Pferd nur vom Geritten-Werden, nie von der Zeit: Wer eine Woche nicht spielt, findet es wie verlassen (E-099).
#
# Pferde stehen im Stall («zu Hause») oder draussen (_out). Draussen gilt nur für das laufende Spiel: Nach dem Beenden oder
# wenn die Person geht, sind sie wieder im Stall. Ein eigenes Pferd kann man in jedem Stall abholen.
# Alle Zahlen: data/balancing/riding.tres.
class_name HorseService
extends RefCounted

## Pferde einer Person haben sich verändert (Pflege, Besitz, Zubehör, Beteiligung).
signal changed(player_ids: Array[int])
## Ein Pferd muss gespeichert werden (oder ist weg).
signal record_changed(horse_id: String)
## Was draussen steht oder geritten wird, hat sich verändert – für alle.
signal world_changed

## Beim Reiten höchstens so oft speichern und melden (Sekunden).
const RIDE_REPORT_SECONDS: float = 10.0
const MINUTES_PER_HOUR: float = 60.0
const HELMET_MESH: String = "rider_helmet"
const NOT_AT_STABLE: String = "Dafür musst du bei einem Stall sein."
const NOT_YOURS: String = "Mit diesem Pferd hast du nichts zu tun."

var _server: Node
var _records: Dictionary[String, HorseRecord] = {}
# Pferde draussen: horse_id → {rider: Spieler oder 0, by: wer es geholt hat, position (WorldPosition), yaw}
var _out: Dictionary[String, Dictionary] = {}
# Spieler → zuletzt gerittenes Pferd (für den Pfiff)
var _last_ridden: Dictionary[int, String] = {}
# Spieler → {place: WorldPosition, report: Sekunden seit der letzten Meldung}
var _rides: Dictionary[int, Dictionary] = {}
# Spieler → Zeitpunkt des letzten Handgriffs (ms)
var _last_care: Dictionary[int, int] = {}


func _init(server: Node) -> void:
	_server = server


# --------------------------------------------------------------------------------------------
# Abfragen
# --------------------------------------------------------------------------------------------

func get_record(horse_id: String) -> HorseRecord:
	return _records.get(horse_id)


func get_all_data() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for record: HorseRecord in _records.values():
		result.append(record.to_dict())
	return result


## Alle Pferde, mit denen dieses Konto etwas zu tun hat: eigene, gemietete und Beteiligungen.
func records_of(account_id: String) -> Array[HorseRecord]:
	var result: Array[HorseRecord] = []
	for record: HorseRecord in _records.values():
		if not account_id.is_empty() and (record.holder == account_id or record.share.get("account", "") == account_id):
			result.append(record)
	return result


## Was ein Client über Pferde wissen darf (ohne fremde Konto-IDs):
## {mine: [Pferd + role, out, is_ridden, rides_today], offers: [Inserate anderer], riding: Pferde-ID}
func view_for(player_id: int) -> Dictionary:
	var account_id: String = _account(player_id)
	var mine: Array[Dictionary] = []
	for record: HorseRecord in records_of(account_id):
		var data: Dictionary = record.to_dict()
		data.erase("holder")
		data["role"] = role_of(record, account_id)
		if data["share"].has("account"):
			data["share"]["villager"] = String(data["share"]["account"]).is_empty()
			data["share"].erase("account")
		data["out"] = _out.has(record.id)
		data["is_ridden"] = int(_out.get(record.id, {}).get("rider", 0)) != 0
		mine.append(data)
	var offers: Array[Dictionary] = []
	for record: HorseRecord in _records.values():
		if not record.offer.is_empty() and record.share.is_empty() and record.holder != account_id:
			offers.append({"id": record.id, "breed": record.breed, "name": record.horse_name, "days": record.offer["days"],
				"fee": record.offer["fee"], "owner": record.offer.get("owner", ""), "tack": record.tack.duplicate()})
	return {"mine": mine, "offers": offers, "riding": horse_of(player_id)}


## Was diese Person bei diesem Pferd ist: owned, rental, share – oder leer.
func role_of(record: HorseRecord, account_id: String) -> String:
	if account_id.is_empty():
		return ""
	if record.holder == account_id:
		return record.kind
	return HorseRecord.SHARED if record.share.get("account", "") == account_id else ""


## Alles, was draussen steht oder geritten wird: [{id, name, look, rider, position, yaw}].
func world_view() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for horse_id: String in _out:
		var record: HorseRecord = _records[horse_id]
		var place: Dictionary = _out[horse_id]
		result.append({"id": horse_id, "name": record.horse_name, "look": record.look(), "rider": place["rider"],
			"position": (place["position"] as WorldPosition).to_list(), "yaw": place["yaw"], "helmet": _helmet_of(place["rider"])})
	return result


# Helm der reitenden Person: der eigene, sonst ein geliehener vom Stall. Ohne Helm reitet niemand.
func _helmet_of(player_id: int) -> String:
	for tack_id: String in _tack_of(player_id):
		if HELMET_MESH in GameData.get_tack(tack_id).meshes:
			return tack_id
	return GameData.riding.loan_helmet


## Pferd, auf dem diese Person sitzt (leer = zu Fuss).
func horse_of(player_id: int) -> String:
	for horse_id: String in _out:
		if _out[horse_id]["rider"] == player_id:
			return horse_id
	return ""


func is_riding(player_id: int) -> bool:
	return not horse_of(player_id).is_empty()


## So schnell darf die Figur gerade sein (m/s). 0 = zu Fuss, dann gilt das normale Tempo.
func speed_limit(player_id: int) -> float:
	var record: HorseRecord = get_record(horse_of(player_id))
	return record.gait_speed(HorseRecord.RENNGALOPP, _tack_of(player_id)) if record != null else 0.0


## Steht die Person bei einem Pferd, das ihre Truhe dabei hat (Satteltaschen)?
func has_chest_near(player_id: int) -> bool:
	for horse_id: String in _out:
		var record: HorseRecord = _records[horse_id]
		if record.effect(&"chest") > 0.0 and record.holder == _account(player_id) and _is_at_horse(player_id, horse_id):
			return true
	return false


## Kennung des Stalls, bei dem die Person steht (leer = keiner).
func stable_near(player_id: int) -> String:
	for stable: Node in _server.get_tree().get_nodes_in_group(HorseStable.GROUP):
		if _server._is_near(player_id, (stable as Node3D).global_position, GameData.riding.stable_reach):
			return (stable as HorseStable).stable_id
	return ""


# --------------------------------------------------------------------------------------------
# Kaufen, mieten, zurückgeben
# --------------------------------------------------------------------------------------------

func request_buy(player_id: int, stock_key: String) -> RequestResult:
	var offer: Dictionary = _stock_here(player_id, stock_key, HorseStock.SALE)
	if offer.is_empty():
		return _fail(player_id, NOT_AT_STABLE)
	var mine: Array[HorseRecord] = _with_role(player_id, HorseRecord.OWNED)
	if mine.size() >= GameData.riding.max_owned:
		return _fail(player_id, _tr("Mehr als %d Pferde kannst du nicht versorgen.") % GameData.riding.max_owned)
	if not _pay(player_id, offer["price"]):
		return _too_poor(player_id, offer["price"])
	var record: HorseRecord = _new_record(offer, HorseRecord.OWNED, _account(player_id))
	var state: PlayerState = _server.get_state(player_id)
	for tack_id: String in GameData.riding.starter_tack:
		if not tack_id in state.tack:
			state.tack.append(tack_id)
		_put_on(record, GameData.get_tack(tack_id))
	_server.count_stat(player_id, "horses_bought")
	_changed(record)
	return _done(player_id, _tr("%s gehört jetzt dir! Ein Halfter ist dabei. Sattel und Trense gibt es in der Sattelkammer.") % record.horse_name)


func request_rent(player_id: int, stock_key: String) -> RequestResult:
	var offer: Dictionary = _stock_here(player_id, stock_key, HorseStock.RENT)
	if offer.is_empty():
		return _fail(player_id, NOT_AT_STABLE)
	if not _with_role(player_id, HorseRecord.RENTAL).is_empty():
		return _fail(player_id, "Du hast schon ein Pferd gemietet.")
	if not _pay(player_id, offer["price"]):
		return _too_poor(player_id, offer["price"])
	var record: HorseRecord = _new_record(offer, HorseRecord.RENTAL, _account(player_id))
	record.until = _now() + GameData.riding.rent_hours * MINUTES_PER_HOUR
	_saddle_up(record)
	_changed(record)
	return _done(player_id, _tr("%s ist für %d Stunden gemietet und schon gesattelt.") % [record.horse_name, roundi(GameData.riding.rent_hours)])


## Eigenes Pferd dem Stall verkaufen. Das Zubehör bleibt bei der Person.
func request_sell(player_id: int, horse_id: String) -> RequestResult:
	var record: HorseRecord = _own(player_id, horse_id)
	if record == null:
		return _fail(player_id, NOT_YOURS)
	if stable_near(player_id).is_empty():
		return _fail(player_id, NOT_AT_STABLE)
	if _is_ridden(horse_id):
		return _fail(player_id, "Das Pferd wird gerade geritten.")
	_tell_share_ended(record, player_id)
	var price: int = sell_price(record)
	_remove(record)
	_server.get_state(player_id).progression.add_batzen(price + record.earnings)
	return _done(player_id, _tr("%s hat im Stall ein neues Zuhause. Du bekommst %d Batzen.") % [record.horse_name, price])


static func sell_price(record: HorseRecord) -> int:
	return roundi(record.get_breed().price * GameData.riding.sell_share)


func request_rename(player_id: int, horse_id: String, new_name: String) -> RequestResult:
	var record: HorseRecord = _own(player_id, horse_id)
	if record == null:
		return _fail(player_id, NOT_YOURS)
	var clean_name: String = new_name.strip_edges()
	var problem: String = TextFilter.name_problem(clean_name, GameData.riding.name_min_length, GameData.riding.name_max_length)
	if not problem.is_empty():
		return _fail(player_id, problem)
	record.horse_name = clean_name
	_changed(record)
	world_changed.emit()
	return RequestResult.success()


# --------------------------------------------------------------------------------------------
# Reitbeteiligung
# --------------------------------------------------------------------------------------------

## Beteiligung an einem Pferd des Stalls (stock_key) übernehmen.
func request_take_share(player_id: int, stock_key: String) -> RequestResult:
	var offer: Dictionary = _stock_here(player_id, stock_key, HorseStock.SHARE)
	if offer.is_empty():
		return _fail(player_id, NOT_AT_STABLE)
	var account_id: String = _account(player_id)
	for record: HorseRecord in records_of(account_id):
		if record.stock_key == stock_key:
			return _fail(player_id, "An diesem Pferd bist du schon beteiligt.")
	if _has_enough_shares(player_id):
		return _too_many_shares(player_id)
	var record: HorseRecord = _new_record(offer, HorseRecord.SHARED, account_id)
	_saddle_up(record)
	record.share = _new_share(account_id, _server.display_name_of(player_id), offer["days"], offer["fee"])
	_changed(record)
	return _welcome_share(player_id, record)


## Beim Pferd einer anderen Person mitmachen (Inserat).
func request_join_share(player_id: int, horse_id: String) -> RequestResult:
	var record: HorseRecord = get_record(horse_id)
	if record == null or record.offer.is_empty() or not record.share.is_empty() or record.holder == _account(player_id):
		return _fail(player_id, "Dieses Inserat gibt es nicht mehr.")
	if stable_near(player_id).is_empty():
		return _fail(player_id, NOT_AT_STABLE)
	if _has_enough_shares(player_id):
		return _too_many_shares(player_id)
	record.share = _new_share(_account(player_id), _server.display_name_of(player_id), record.offer["days"], record.offer["fee"])
	record.offer = {}
	_changed(record)
	_tell(record.holder, _tr("%s ist jetzt Reitbeteiligung bei %s.") % [record.share["name"], record.horse_name])
	return _welcome_share(player_id, record)


## Eigenes Pferd ausschreiben: an diesen Wochentagen (0 = Montag), für diesen Beitrag pro Reittag.
func request_offer(player_id: int, horse_id: String, days: Array, fee: int) -> RequestResult:
	var config: RidingConfig = GameData.riding
	var record: HorseRecord = _own(player_id, horse_id)
	if record == null:
		return _fail(player_id, NOT_YOURS)
	if stable_near(player_id).is_empty():
		return _fail(player_id, NOT_AT_STABLE)
	if not record.share.is_empty():
		return _fail(player_id, "Dieses Pferd hat schon eine Reitbeteiligung.")
	if not record.has_saddle() or not record.has_reins():
		return _fail(player_id, "Dafür braucht dein Pferd einen Sattel und eine Trense.")
	var chosen: Array[int] = []
	for day: Variant in days:
		if day is int and day >= 0 and day <= 6 and not day in chosen:
			chosen.append(day)
	if chosen.size() < config.share_days_range.x or chosen.size() > config.share_days_range.y:
		return _fail(player_id, _tr("Wähle %d bis %d Reittage.") % [config.share_days_range.x, config.share_days_range.y])
	if fee < config.share_fee_range.x or fee > config.share_fee_range.y:
		return _fail(player_id, _tr("Der Beitrag liegt zwischen %d und %d Batzen.") % [config.share_fee_range.x, config.share_fee_range.y])
	chosen.sort()
	record.offer = {"days": chosen, "fee": fee, "since": _now(), "owner": _server.display_name_of(player_id)}
	_changed(record)
	return _done(player_id, _tr("Das Inserat für %s hängt jetzt in allen Ställen.") % record.horse_name)


func request_withdraw_offer(player_id: int, horse_id: String) -> RequestResult:
	var record: HorseRecord = _own(player_id, horse_id)
	if record == null or record.offer.is_empty():
		return _fail(player_id, NOT_YOURS)
	record.offer = {}
	_changed(record)
	return RequestResult.success()


## Beteiligung oder Miete beenden. Beide Seiten dürfen jederzeit, nur nicht mitten im Reiten.
func request_end(player_id: int, horse_id: String) -> RequestResult:
	var record: HorseRecord = get_record(horse_id)
	var role: String = role_of(record, _account(player_id)) if record != null else ""
	if role.is_empty() or (role == HorseRecord.OWNED and record.share.is_empty()):
		return _fail(player_id, NOT_YOURS)
	if _is_ridden(horse_id):
		return _fail(player_id, "Das Pferd wird gerade geritten.")
	if record.kind == HorseRecord.OWNED:
		_tell_share_ended(record, player_id)
		record.share = {}
		_changed(record)
	else:
		_remove(record)
	return _done(player_id, _tr("Die Miete von %s ist beendet.") % record.horse_name if role == HorseRecord.RENTAL
		else _tr("Die Reitbeteiligung bei %s ist beendet.") % record.horse_name)


# --------------------------------------------------------------------------------------------
# Pflege und Zubehör
# --------------------------------------------------------------------------------------------

## what: «food» füttern, «clean» putzen, «hooves» Hufe auskratzen.
func request_care(player_id: int, horse_id: String, what: String) -> RequestResult:
	var config: RidingConfig = GameData.riding
	var record: HorseRecord = get_record(horse_id)
	if record == null or role_of(record, _account(player_id)).is_empty() or not what in HorseRecord.CARE_KEYS:
		return _fail(player_id, NOT_YOURS)
	if not _is_reachable(player_id, horse_id):
		return _fail(player_id, "Dafür musst du beim Pferd sein.")
	if Time.get_ticks_msec() - _last_care.get(player_id, -100000) < config.care_pause_seconds * 1000.0 * 0.8:
		return RequestResult.failure("Zu schnell.")
	if float(record.get(what)) >= 0.995:
		return _fail(player_id, {&"food": "Es ist satt.", &"clean": "Das Fell glänzt schon.", &"hooves": "Die Hufe sind sauber."}[StringName(what)])
	if what == "food" and not _pay(player_id, config.feed_price):
		return _too_poor(player_id, config.feed_price)
	_last_care[player_id] = Time.get_ticks_msec()
	var own_tack: Array[String] = _tack_of(player_id)
	var helper: StringName = {"food": &"feed", "clean": &"groom", "hooves": &"hoof_care"}[what]
	record.set(what, minf(float(record.get(what)) + config.care_step * (1.0 + HorseRecord.personal_effect(helper, own_tack)), 1.0))
	record.bond = minf(record.bond + config.bond_per_care * (1.0 + record.effect(&"bond", own_tack)), 1.0)
	if record.share.get("account", "") == _account(player_id) and record.is_well_kept():
		record.share["cared_day"] = _day()
	_server.count_stat(player_id, "horse_care")
	_changed(record)
	if _out.has(horse_id):
		world_changed.emit()
	return RequestResult.success()


func request_buy_tack(player_id: int, tack_id: String) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var piece: TackData = GameData.get_tack(tack_id)
	if state == null or piece == null:
		return RequestResult.failure("Das gibt es hier nicht.")
	if stable_near(player_id).is_empty():
		return _fail(player_id, NOT_AT_STABLE)
	if tack_id in state.tack:
		return _fail(player_id, "Das hast du schon.")
	if state.progression.batzen < piece.price:
		return _too_poor(player_id, piece.price)
	state.tack.append(tack_id)
	state.progression.spend_batzen(piece.price)  # meldet auch das neue Zubehör
	_server.count_stat(player_id, "tack_bought")
	return _done(player_id, _tr("Gekauft: %s für %d Batzen") % [_tr(piece.display_name), piece.price])


## Dem eigenen Pferd etwas anlegen. Was vorher an diesen Plätzen war, kommt weg.
func request_equip(player_id: int, horse_id: String, tack_id: String) -> RequestResult:
	var record: HorseRecord = _own(player_id, horse_id)
	var piece: TackData = GameData.get_tack(tack_id)
	if record == null or piece == null or not piece.is_worn() or not tack_id in _tack_of(player_id):
		return _fail(player_id, NOT_YOURS)
	if not _is_reachable(player_id, horse_id):
		return _fail(player_id, "Dafür musst du beim Pferd sein.")
	_put_on(record, piece)
	_changed(record)
	world_changed.emit()
	return RequestResult.success()


func request_unequip(player_id: int, horse_id: String, tack_id: String) -> RequestResult:
	var record: HorseRecord = _own(player_id, horse_id)
	if record == null:
		return _fail(player_id, NOT_YOURS)
	if not _is_reachable(player_id, horse_id):
		return _fail(player_id, "Dafür musst du beim Pferd sein.")
	_take_off(record, tack_id)
	_changed(record)
	world_changed.emit()
	return RequestResult.success()


# --------------------------------------------------------------------------------------------
# Reiten
# --------------------------------------------------------------------------------------------

## Aufsteigen: auf ein Pferd, das draussen in der Nähe steht, oder im Stall auf eines, das dort zu Hause ist.
func request_mount(player_id: int, horse_id: String) -> RequestResult:
	var record: HorseRecord = get_record(horse_id)
	var account_id: String = _account(player_id)
	if record == null or role_of(record, account_id).is_empty():
		return _fail(player_id, NOT_YOURS)
	if is_riding(player_id):
		return RequestResult.failure("Du sitzt schon auf einem Pferd.")
	if not _server.boats.boat_of(player_id).is_empty():
		return RequestResult.failure("Steig zuerst aus dem Kanu.")
	if _is_ridden(horse_id):
		return _fail(player_id, _tr("%s ist gerade unterwegs.") % record.horse_name)
	if not _is_reachable(player_id, horse_id):
		return _fail(player_id, "Das ist zu weit weg.")
	var node: Node3D = _server.get_player_node(player_id)
	if _is_indoors(node):
		return _fail(player_id, "Hier kannst du nicht reiten.")
	var refused: RequestResult = _check_riding_day(player_id, record, account_id)
	if refused != null:
		return refused
	var place: Dictionary = _out.get(horse_id, {"position": WorldPosition.of(node.global_position), "yaw": float(node.call("get_yaw"))})
	_out[horse_id] = {"rider": player_id, "by": player_id, "position": place["position"], "yaw": place["yaw"]}
	_last_ridden[player_id] = horse_id
	_rides[player_id] = {"place": place["position"], "report": 0.0}
	_server.teleport_player(player_id, place["position"], place["yaw"])
	_changed(record)
	world_changed.emit()
	return RequestResult.success()


## Absteigen. Das Pferd wartet dort, wo man abgestiegen ist.
func request_dismount(player_id: int) -> RequestResult:
	var horse_id: String = horse_of(player_id)
	if horse_id.is_empty():
		return RequestResult.failure("Du sitzt auf keinem Pferd.")
	var node: Node3D = _server.get_player_node(player_id)
	if node != null and is_instance_valid(node) and node.is_inside_tree():
		_out[horse_id]["position"] = WorldPosition.of(node.global_position)
		_out[horse_id]["yaw"] = float(node.call("get_yaw"))
	_out[horse_id]["rider"] = 0
	_rides.erase(player_id)
	var record: HorseRecord = _records[horse_id]
	if record.kind == HorseRecord.RENTAL and record.until <= _now():
		_end_rental(record)
	else:
		_changed(record)
	world_changed.emit()
	return RequestResult.success()


## Pferd in den Stall schicken. Es findet den Weg allein.
func request_stable(player_id: int, horse_id: String) -> RequestResult:
	var record: HorseRecord = get_record(horse_id)
	if record == null or role_of(record, _account(player_id)).is_empty() or not _out.has(horse_id):
		return _fail(player_id, NOT_YOURS)
	if _is_ridden(horse_id):
		return _fail(player_id, "Das Pferd wird gerade geritten.")
	_out.erase(horse_id)
	_changed(record)
	world_changed.emit()
	return RequestResult.success()


## Pfeifen: Das zuletzt gerittene Pferd kommt, wenn es (oder ein Stall) nah genug ist. place = Platz neben der Figur.
func request_call(player_id: int, place: Vector3) -> RequestResult:
	var config: RidingConfig = GameData.riding
	var node: Node3D = _server.get_player_node(player_id)
	if node == null or is_riding(player_id) or _is_indoors(node):
		return RequestResult.failure("Hier kannst du nicht reiten.")
	if not place.is_finite() or place.distance_to(node.global_position) > config.call_distance * 2.0:
		return RequestResult.failure("Ungültige Anfrage.")
	var record: HorseRecord = _horse_to_call(player_id)
	if record == null:
		return _fail(player_id, "Du hast kein Pferd. Im Stall kannst du eines kaufen oder mieten.")
	if _is_ridden(record.id):
		return _fail(player_id, _tr("%s ist gerade unterwegs.") % record.horse_name)
	var from: Vector3 = Vector3.INF
	if _out.has(record.id):
		from = (_out[record.id]["position"] as WorldPosition).scene()
	else:
		for stable: Node in _server.get_tree().get_nodes_in_group(HorseStable.GROUP):
			var at: Vector3 = (stable as Node3D).global_position
			if at.distance_to(node.global_position) < from.distance_to(node.global_position):
				from = at
	if not from.is_finite() or from.distance_to(node.global_position) > config.call_reach:
		return _fail(player_id, _tr("%s hört dich hier nicht. Hol es beim nächsten Stall ab.") % record.horse_name)
	var to_player: Vector3 = node.global_position - place
	_out[record.id] = {"rider": 0, "by": player_id, "position": WorldPosition.of(place), "yaw": atan2(-to_player.x, -to_player.z)}
	_changed(record)
	world_changed.emit()
	return _done(player_id, _tr("%s kommt zu dir.") % record.horse_name)


## Vom Server aus absteigen, z. B. vor dem Versetzen in ein Haus.
func force_dismount(player_id: int) -> void:
	if is_riding(player_id):
		request_dismount(player_id)


# --------------------------------------------------------------------------------------------
# Zeit
# --------------------------------------------------------------------------------------------

## Jede Sekunde vom Server aufgerufen.
func tick(seconds: float) -> void:
	for player_id: int in _rides.keys():
		_observe_ride(player_id, seconds)
	for record: HorseRecord in _records.values():
		if record.kind == HorseRecord.RENTAL and record.until <= _now() and not _is_ridden(record.id):
			_end_rental(record)
		elif record.kind == HorseRecord.OWNED:
			_tick_owned(record)


# Pflege und Vertrauen verändern sich nur mit den gerittenen Metern.
func _observe_ride(player_id: int, seconds: float) -> void:
	var config: RidingConfig = GameData.riding
	var node: Node3D = _server.get_player_node(player_id)
	var record: HorseRecord = get_record(horse_of(player_id))
	if record == null or node == null or not is_instance_valid(node):
		_rides.erase(player_id)
		return
	var ride: Dictionary = _rides[player_id]
	var here: WorldPosition = WorldPosition.of(node.global_position)
	var meters: float = here.flat_distance_to(ride["place"])
	ride["place"] = here
	ride["report"] += seconds
	_out[record.id]["position"] = here
	_out[record.id]["yaw"] = float(node.call("get_yaw"))
	if meters <= speed_limit(player_id) * seconds * 1.5 + 1.0:
		var own_tack: Array[String] = _tack_of(player_id)
		record.food = maxf(record.food - meters / config.food_meters, 0.0)
		record.clean = maxf(record.clean - meters / config.clean_meters / (1.0 + record.effect(&"clean")), 0.0)
		record.hooves = maxf(record.hooves - meters / config.hooves_meters / (1.0 + record.effect(&"hooves")), 0.0)
		record.bond = minf(record.bond + meters / 100.0 * config.bond_per_100_meters * (1.0 + record.effect(&"bond", own_tack)), 1.0)
	if ride["report"] >= RIDE_REPORT_SECONDS:
		ride["report"] = 0.0
		_changed(record)


func _tick_owned(record: HorseRecord) -> void:
	var owner: int = _player_of(record.holder)
	if owner == 0:
		return  # Ohne die Eigentümerin passiert nichts, was sie verpassen könnte.
	if record.earnings > 0:
		_server.get_state(owner).progression.add_batzen(record.earnings)
		_notify(owner, _tr("Reitbeteiligung bei %s: +%d Batzen") % [record.horse_name, record.earnings])
		record.earnings = 0
		_changed(record)
	if not record.offer.is_empty() and _now() - float(record.offer["since"]) >= GameData.riding.villager_answer_hours * MINUTES_PER_HOUR \
			and int(record.offer["fee"]) <= GameData.riding.villager_max_fee:
		var names: Array[String] = GameData.riding.villager_names
		record.share = _new_share("", names[absi(hash(record.id)) % names.size()], record.offer["days"], record.offer["fee"])
		record.offer = {}
		_changed(record)
		_notify(owner, _tr("%s aus dem Dorf möchte Reitbeteiligung bei %s sein.") % [record.share["name"], record.horse_name])
	elif record.share.get("account", "-") == "" and _is_share_day(record) and int(record.share["paid_day"]) != _day() and not _out.has(record.id):
		# Jemand aus dem Dorf reitet, pflegt das Pferd danach und zahlt den Beitrag.
		record.share["paid_day"] = _day()
		for key: String in HorseRecord.CARE_KEYS:
			record.set(key, maxf(float(record.get(key)), GameData.riding.villager_care))
		record.earnings += int(record.share["fee"])
		_changed(record)


## Spieler geht: Seine Pferde sind wieder im Stall.
func forget(player_id: int) -> void:
	force_dismount(player_id)
	for horse_id: String in _out.keys():
		if _out[horse_id]["by"] == player_id and not _is_ridden(horse_id):
			_out.erase(horse_id)
	_last_ridden.erase(player_id)
	_last_care.erase(player_id)
	_rides.erase(player_id)
	world_changed.emit()


func clear() -> void:
	_records.clear()
	_out.clear()
	_last_ridden.clear()
	_last_care.clear()
	_rides.clear()


## Ein gespeichertes Pferd übernehmen.
func restore(data: Dictionary) -> void:
	var record: HorseRecord = HorseRecord.from_dict(data)
	if record != null:
		_records[record.id] = record


# --------------------------------------------------------------------------------------------
# Hilfsfunktionen
# --------------------------------------------------------------------------------------------

# null = darf reiten. Eine Beteiligung gilt nur an den abgemachten Tagen; der Beitrag wird beim ersten Aufsteigen des Tages fällig.
func _check_riding_day(player_id: int, record: HorseRecord, account_id: String) -> RequestResult:
	if role_of(record, account_id) != HorseRecord.SHARED:
		return null
	if not _is_share_day(record):
		var names: Array = _clock().config.weekday_names if _clock() != null else []
		var next: int = HorseRecord.next_day(record.share["days"], _weekday())
		return _fail(player_id, _tr("Heute ist nicht dein Reittag bei %s. Der nächste ist am %s.") % [record.horse_name,
			_tr(names[next]) if next >= 0 and next < names.size() else "?"])
	if int(record.share["paid_day"]) == _day():
		return null
	var fee: int = share_fee_today(record, _day())
	if not _pay(player_id, fee):
		return _too_poor(player_id, fee)
	record.share["paid_day"] = _day()
	if record.kind == HorseRecord.OWNED:
		record.earnings += fee
	_notify(player_id, _tr("Beitrag für heute: %d Batzen") % fee)
	return null


## Beitrag an diesem Tag: weniger, wenn die Beteiligung das Pferd heute schon ganz gepflegt hat.
static func share_fee_today(record: HorseRecord, day: int) -> int:
	var fee: int = int(record.share["fee"])
	return ceili(fee * GameData.riding.care_discount) if int(record.share.get("cared_day", -1)) == day else fee


func _is_share_day(record: HorseRecord) -> bool:
	return _weekday() in record.share["days"]


func _new_record(offer: Dictionary, kind: String, account_id: String) -> HorseRecord:
	var record := HorseRecord.new()
	record.id = Uuid.v4()
	record.breed = offer["breed"]
	record.horse_name = offer["name"]
	record.kind = kind
	record.holder = account_id
	record.stock_key = offer["key"] if kind != HorseRecord.OWNED else ""
	_records[record.id] = record
	return record


func _new_share(account_id: String, person: String, days: Array, fee: int) -> Dictionary:
	return {"account": account_id, "name": person, "days": days.duplicate(), "fee": fee, "paid_day": -1, "cared_day": -1}


func _welcome_share(player_id: int, record: HorseRecord) -> RequestResult:
	_server.count_stat(player_id, "horse_shares")
	return _done(player_id, _tr("Du bist jetzt Reitbeteiligung bei %s. Deine Reittage stehen im Stall.") % record.horse_name)


func _tell_share_ended(record: HorseRecord, by_player: int) -> void:
	if record.share.is_empty():
		return
	var text: String = _tr("Die Reitbeteiligung bei %s ist beendet.") % record.horse_name
	for account_id: String in [record.holder, String(record.share.get("account", ""))]:
		if account_id != _account(by_player):
			_tell(account_id, text)


func _end_rental(record: HorseRecord) -> void:
	_tell(record.holder, _tr("Die Miete von %s ist vorbei. Danke fürs Zurückbringen!") % record.horse_name)
	_remove(record)


func _remove(record: HorseRecord) -> void:
	var people: Array[int] = _people_of(record)
	_records.erase(record.id)
	if _out.erase(record.id):
		world_changed.emit()
	record_changed.emit(record.id)
	changed.emit(people)


# Speichern und allen melden, die mit dem Pferd zu tun haben. Inserate sehen alle.
func _changed(record: HorseRecord) -> void:
	record_changed.emit(record.id)
	changed.emit(_people_of(record))


# Betroffene Spieler. Eigene Pferde können ein Inserat haben oder gehabt haben, das alle sehen; beim Reiten ändert es sich nicht.
func _people_of(record: HorseRecord) -> Array[int]:
	var is_public: bool = record.kind == HorseRecord.OWNED and not _is_ridden(record.id)
	var result: Array[int] = []
	for player_id: int in _server.get_player_ids():
		if is_public or not role_of(record, _account(player_id)).is_empty():
			result.append(player_id)
	return result


func _saddle_up(record: HorseRecord) -> void:
	for tack_id: String in GameData.riding.stable_tack:
		_put_on(record, GameData.get_tack(tack_id))


func _put_on(record: HorseRecord, piece: TackData) -> void:
	for slot: StringName in piece.slots:
		_take_off(record, String(record.tack.get(String(slot), "")))
	for slot: StringName in piece.slots:
		record.tack[String(slot)] = piece.id


func _take_off(record: HorseRecord, tack_id: String) -> void:
	for slot: String in record.tack.keys():
		if record.tack[slot] == tack_id:
			record.tack.erase(slot)


func _horse_to_call(player_id: int) -> HorseRecord:
	var last: HorseRecord = get_record(_last_ridden.get(player_id, ""))
	var account_id: String = _account(player_id)
	if last != null and not role_of(last, account_id).is_empty():
		return last
	var mine: Array[HorseRecord] = records_of(account_id)
	for record: HorseRecord in mine:
		if role_of(record, account_id) != HorseRecord.SHARED or _is_share_day(record):
			return record
	return mine[0] if not mine.is_empty() else null


func _stock_here(player_id: int, stock_key: String, kind: String) -> Dictionary:
	var offer: Dictionary = HorseStock.find(stock_key)
	if offer.is_empty() or offer["kind"] != kind or offer["stable"] != stable_near(player_id):
		return {}
	return offer


func _own(player_id: int, horse_id: String) -> HorseRecord:
	var record: HorseRecord = get_record(horse_id)
	return record if record != null and role_of(record, _account(player_id)) == HorseRecord.OWNED else null


func _with_role(player_id: int, role: String) -> Array[HorseRecord]:
	var account_id: String = _account(player_id)
	return records_of(account_id).filter(func(record: HorseRecord) -> bool: return role_of(record, account_id) == role)


func _has_enough_shares(player_id: int) -> bool:
	return _with_role(player_id, HorseRecord.SHARED).size() >= GameData.riding.max_shares


func _too_many_shares(player_id: int) -> RequestResult:
	return _fail(player_id, _tr("Mehr als %d Reitbeteiligungen schaffst du nicht.") % GameData.riding.max_shares)


func _is_ridden(horse_id: String) -> bool:
	return int(_out.get(horse_id, {}).get("rider", 0)) != 0


func _is_at_horse(player_id: int, horse_id: String) -> bool:
	return _out.has(horse_id) and _server._is_near(player_id, (_out[horse_id]["position"] as WorldPosition).scene(), GameData.riding.mount_reach)


# Beim Pferd: draussen neben ihm oder, wenn es zu Hause ist, in irgendeinem Stall.
func _is_reachable(player_id: int, horse_id: String) -> bool:
	return _is_at_horse(player_id, horse_id) if _out.has(horse_id) else not stable_near(player_id).is_empty()


func _is_indoors(node: Node3D) -> bool:
	return node == null or StoryInstances.is_instance_position(node.global_position)


func _tack_of(player_id: int) -> Array[String]:
	var state: PlayerState = _server.get_state(player_id)
	return state.tack if state != null else [] as Array[String]


func _account(player_id: int) -> String:
	var state: PlayerState = _server.get_state(player_id)
	return state.account_id if state != null else ""


func _player_of(account_id: String) -> int:
	for player_id: int in _server.get_player_ids():
		if not account_id.is_empty() and _account(player_id) == account_id:
			return player_id
	return 0


func _pay(player_id: int, price: int) -> bool:
	return _server.get_state(player_id).progression.spend_batzen(price)


func _too_poor(player_id: int, price: int) -> RequestResult:
	return _fail(player_id, _tr("Dafür reichen deine Batzen nicht (%d nötig).") % price)


func _tell(account_id: String, text: String) -> void:
	var player_id: int = _player_of(account_id)
	if player_id != 0:
		_notify(player_id, text)


func _notify(player_id: int, text: String) -> void:
	_server._notify(player_id, text)


func _fail(player_id: int, text: String) -> RequestResult:
	return _server._fail(player_id, text)


func _done(player_id: int, text: String) -> RequestResult:
	_notify(player_id, text)
	return RequestResult.success()


func _clock() -> WorldClock:
	return _server.get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock


func _now() -> float:
	return _clock().total_minutes if _clock() != null else 0.0


func _day() -> int:
	return _clock().day() if _clock() != null else 0


func _weekday() -> int:
	return _clock().weekday() if _clock() != null else 0


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
