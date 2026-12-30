# Schenken und Tauschen zwischen zwei Personen auf dem Server (Konzept 4.5, Regeln: Persistenzmodell 4). Zugriff: Server.trades.
#
# Schenken: Die andere Person sagt Ja oder Nein (AskService). Erst bei «Ja» wechselt das Geschenk die Hand.
# Tauschen: Beide legen etwas hin und bestätigen. Jede Änderung löscht beide Bestätigungen, und bestätigt wird immer eine
#   bestimmte Fassung (revision): So kann niemand im letzten Moment etwas wegnehmen.
#
# Es gibt keinen Handel mit Batzen (Konzept 8.6). Was hingelegt ist, bleibt bis zum Schluss im eigenen Rucksack; geprüft wird
# erst beim Abschluss, in einem Schritt für beide. SaveSession schreibt beide Rucksäcke in dieselbe Buchung des Journals.
# Werte: data/balancing/trade.tres. Was man nicht weggeben kann: ItemData.is_personal.
class_name TradeService
extends RefCounted

## Der Tausch dieser Person hat begonnen, sich geändert oder ist zu Ende (view_for).
signal changed(player_id: int)

const CONFIG: TradeConfig = preload("res://data/balancing/trade.tres")

var _server: Node
# Person → ihr Tausch. Beide zeigen auf dasselbe Dictionary:
#   {players: [a, b], offers: {a: {Gegenstand: Menge}, b: …}, confirmed: {a: bool, b: bool}, revision: Nummer der Fassung}
var _trades: Dictionary[int, Dictionary] = {}


func _init(server: Node) -> void:
	_server = server


## Was diese Person sieht: {partner, partner_name, mine, theirs, i_confirmed, they_confirmed, revision}, leer = kein Tausch.
func view_for(player_id: int) -> Dictionary:
	if not _trades.has(player_id):
		return {}
	var trade: Dictionary = _trades[player_id]
	var partner: int = _partner_of(player_id)
	return {"partner": partner, "partner_name": _server.display_name_of(partner),
		"mine": (trade["offers"][player_id] as Dictionary).duplicate(), "theirs": (trade["offers"][partner] as Dictionary).duplicate(),
		"i_confirmed": trade["confirmed"][player_id], "they_confirmed": trade["confirmed"][partner], "revision": trade["revision"]}


# --- Schenken ---------------------------------------------------------------------------------------

func request_gift(player_id: int, target_id: int, item_id: String, amount: int) -> RequestResult:
	var refused: RequestResult = _check_pair(player_id, target_id)
	if refused == null:
		refused = _check_item(player_id, item_id, amount)
	if refused != null:
		return refused
	var gift: String = _describe({item_id: amount})
	return _server.asks.open(player_id, target_id, _tr("%s möchte dir %s schenken.") % [_server.display_name_of(player_id), gift],
		_hand_over.bind(player_id, target_id, item_id, amount))


# Die andere Person hat Ja gesagt. Seither kann sich alles geändert haben, darum nochmals prüfen.
func _hand_over(player_id: int, target_id: int, item_id: String, amount: int) -> void:
	if _check_pair(player_id, target_id) != null or _check_item(player_id, item_id, amount) != null:
		_server._notify(target_id, _tr("Das Geschenk ist nicht mehr da."))
		return
	if not _swap(player_id, {item_id: amount}, target_id, {}):
		_server._notify(player_id, _tr("%s hat keinen Platz im Rucksack.") % _server.display_name_of(target_id))
		_server._notify(target_id, _tr("Dein Rucksack ist voll."))
		return
	var gift: String = _describe({item_id: amount})
	_server._notify(player_id, _tr("Du hast %s verschenkt: %s.") % [_server.display_name_of(target_id), gift])
	_server._notify(target_id, _tr("%s hat dir etwas geschenkt: %s.") % [_server.display_name_of(player_id), gift])
	_reward_first_gift(player_id, _server.get_state(target_id).account_id)


# Erfahrung gibt es nur beim ersten Geschenk an jede Person.
func _reward_first_gift(player_id: int, target_account: String) -> void:
	var key: String = "gift_to:" + target_account
	if target_account.is_empty() or _server.get_state(player_id).progression.get_stat(key) > 0:
		return
	_server.count_first(player_id, key, "people_gifted")
	_server.grant_xp(player_id, CONFIG.first_gift_xp, CONFIG.first_gift_skills)


# --- Tauschen ---------------------------------------------------------------------------------------

func request_invite(player_id: int, target_id: int) -> RequestResult:
	var refused: RequestResult = _check_pair(player_id, target_id)
	if refused != null:
		return refused
	return _server.asks.open(player_id, target_id, _tr("%s möchte mit dir tauschen.") % _server.display_name_of(player_id),
		_begin.bind(player_id, target_id))


func _begin(player_id: int, target_id: int) -> void:
	if _check_pair(player_id, target_id) != null:
		_server._notify(target_id, _tr("Der Tausch gilt nicht mehr."))
		return
	var trade: Dictionary = {"players": [player_id, target_id], "offers": {player_id: {}, target_id: {}},
		"confirmed": {player_id: false, target_id: false}, "revision": 1}
	_trades[player_id] = trade
	_trades[target_id] = trade
	_tell(trade)


## So viel von diesem Gegenstand liegt neu von mir auf dem Tisch (0 = wieder wegnehmen).
func request_offer(player_id: int, item_id: String, amount: int) -> RequestResult:
	if not _trades.has(player_id):
		return RequestResult.failure(_tr("Der Tausch gilt nicht mehr."))
	var trade: Dictionary = _trades[player_id]
	var offer: Dictionary = trade["offers"][player_id]
	if amount == 0:
		offer.erase(item_id)
	else:
		var refused: RequestResult = _check_item(player_id, item_id, amount)
		if refused != null:
			return refused
		if not offer.has(item_id) and offer.size() >= CONFIG.max_kinds:
			return _server._fail(player_id, _tr("Mehr passt nicht auf den Tisch."))
		offer[item_id] = amount
	_reset_confirmations(trade)
	_tell(trade)
	return RequestResult.success()


## Einverstanden mit dieser Fassung. Haben beide bestätigt, wird getauscht.
func request_confirm(player_id: int, revision: int) -> RequestResult:
	if not _trades.has(player_id):
		return RequestResult.failure(_tr("Der Tausch gilt nicht mehr."))
	var trade: Dictionary = _trades[player_id]
	if revision != trade["revision"]:
		return _server._fail(player_id, _tr("Das Angebot hat sich geändert. Schau es dir nochmals an."))
	if (trade["offers"] as Dictionary).values().all(func(offer: Dictionary) -> bool: return offer.is_empty()):
		return _server._fail(player_id, _tr("Es liegt noch nichts auf dem Tisch."))
	trade["confirmed"][player_id] = true
	if trade["confirmed"][_partner_of(player_id)]:
		return _finish(trade)
	_tell(trade)
	return RequestResult.success()


func request_cancel(player_id: int) -> RequestResult:
	if not _trades.has(player_id):
		return RequestResult.failure(_tr("Der Tausch gilt nicht mehr."))
	var partner: int = _partner_of(player_id)
	_server._notify(partner, _tr("%s hat den Tausch beendet.") % _server.display_name_of(player_id))
	_end(_trades[player_id])
	return RequestResult.success()


func _finish(trade: Dictionary) -> RequestResult:
	var a: int = trade["players"][0]
	var b: int = trade["players"][1]
	var from_a: Dictionary = trade["offers"][a]
	var from_b: Dictionary = trade["offers"][b]
	for player_id: int in [a, b]:
		for item_id: String in trade["offers"][player_id]:
			if not _server.get_state(player_id).inventory.has(item_id, trade["offers"][player_id][item_id]):
				return _fail_both(trade, _tr("%s hat nicht mehr alles dabei.") % _server.display_name_of(player_id))
	if not _swap(a, from_a, b, from_b):
		return _fail_both(trade, _tr("Es hat nicht alles Platz im Rucksack."))
	for player_id: int in [a, b]:
		var got: Dictionary = from_b if player_id == a else from_a
		_server._notify(player_id, _tr("Getauscht! Du hast bekommen: %s.") % (_describe(got) if not got.is_empty() else _tr("nichts")))
	_end(trade)
	return RequestResult.success()


# Klappt es nicht, bleibt alles, wie es war: Beide dürfen das Angebot ändern.
func _fail_both(trade: Dictionary, text: String) -> RequestResult:
	_reset_confirmations(trade)
	for player_id: int in trade["players"]:
		_server._notify(player_id, text)
	_tell(trade)
	return RequestResult.failure(text)


# --- Gemeinsames ------------------------------------------------------------------------------------

# Beide Seiten in einem Schritt, ganz oder gar nicht: zuerst mit Kopien der Rucksäcke ausprobieren.
func _swap(a: int, from_a: Dictionary, b: int, from_b: Dictionary) -> bool:
	var bag_a: Inventory = _server.get_state(a).inventory
	var bag_b: Inventory = _server.get_state(b).inventory
	if not _exchange(_copy_of(bag_a), from_a, from_b) or not _exchange(_copy_of(bag_b), from_b, from_a):
		return false
	_exchange(bag_a, from_a, from_b)
	_exchange(bag_b, from_b, from_a)
	for player_id: int in [a, b]:
		_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return true


func _exchange(bag: Inventory, gives: Dictionary, gets: Dictionary) -> bool:
	for item_id: String in gives:
		if not bag.remove(item_id, gives[item_id]):
			return false
	for item_id: String in gets:
		if not bag.add(item_id, gets[item_id]):
			return false
	return true


func _copy_of(bag: Inventory) -> Inventory:
	var copy := Inventory.new(bag.get_slot_count())
	copy.load_from_dict(bag.to_dict())
	return copy


# Dürfen diese zwei jetzt miteinander schenken oder tauschen? null = ja.
func _check_pair(player_id: int, target_id: int) -> RequestResult:
	if player_id == target_id or _server.get_state(player_id) == null or _server.get_state(target_id) == null:
		return RequestResult.failure(_tr("Diese Person ist nicht da."))
	if _trades.has(player_id) or _trades.has(target_id):
		return _server._fail(player_id, _tr("Gerade läuft schon ein Tausch."))
	if _server.chat.is_blocked_between(player_id, target_id):
		return _server._fail(player_id, _tr("Das geht nicht."))
	if not _are_close(player_id, target_id):
		return _server._fail(player_id, _tr("Dafür müsst ihr nahe beieinander stehen."))
	return null


# Kann diese Person so viel davon weggeben? null = ja.
func _check_item(player_id: int, item_id: String, amount: int) -> RequestResult:
	var item: ItemData = GameData.get_item(item_id)
	if item == null or amount <= 0:
		return RequestResult.failure(_tr("Das geht nicht."))
	if item.is_personal:
		return _server._fail(player_id, _tr("%s gehört zu dir. Das kannst du nicht weggeben.") % _tr(item.display_name))
	if not _server.get_state(player_id).inventory.has(item_id, amount):
		return _server._fail(player_id, _tr("So viel hast du nicht dabei."))
	return null


func _are_close(player_id: int, target_id: int) -> bool:
	var node: Node3D = _server.get_player_node(player_id)
	return node != null and _server._is_near(target_id, node.global_position, CONFIG.max_distance)


## Wer weggeht, beendet den Tausch (Server, jede Sekunde).
func tick() -> void:
	for player_id: int in _trades.keys():
		if _trades.has(player_id) and not _are_close(player_id, _partner_of(player_id)):
			for person: int in _trades[player_id]["players"]:
				_server._notify(person, _tr("Ihr steht zu weit auseinander. Der Tausch ist beendet."))
			_end(_trades[player_id])


## Spieler ist gegangen: Sein Tausch gilt nicht mehr.
func forget(player_id: int) -> void:
	if _trades.has(player_id):
		request_cancel(player_id)


func clear() -> void:
	for player_id: int in _trades.keys():
		if _trades.has(player_id):
			_end(_trades[player_id])


func _partner_of(player_id: int) -> int:
	var players: Array = _trades[player_id]["players"]
	return players[1] if players[0] == player_id else players[0]


func _reset_confirmations(trade: Dictionary) -> void:
	trade["revision"] += 1
	for player_id: int in trade["players"]:
		trade["confirmed"][player_id] = false


func _end(trade: Dictionary) -> void:
	for player_id: int in trade["players"]:
		_trades.erase(player_id)
	_tell(trade)


func _tell(trade: Dictionary) -> void:
	for player_id: int in trade["players"]:
		changed.emit(player_id)


# «3 × Holz, 1 × Seil»
func _describe(items: Dictionary) -> String:
	var parts: PackedStringArray = []
	for item_id: String in items:
		parts.append(_tr("%d × %s") % [items[item_id], _tr(GameData.get_item(item_id).display_name)])
	return ", ".join(parts)


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
