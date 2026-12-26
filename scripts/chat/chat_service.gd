# Chat auf dem Server (Konzept 3: Kommunikation und Sicherheit). Jede Nachricht läuft hier durch:
#   prüfen (Einstieg, Sperre, Länge, Spam) → persönliche Daten blockieren → Wörter ausblenden →
#   an die richtigen Leute verteilen (ohne Stummgeschaltete und Blockierte) → protokollieren.
# Kanäle: «local» (Umgebung, 30 m), «group» (Spielgruppe), «department» (Abteilung), «subgroup» (Kleingruppe). Kein Welt-Chat.
# Dazu Schnellchat, Emotes, Stummschalten, Blockieren und Melden. Werte: data/balancing/chat.tres.
class_name ChatService
extends RefCounted

const CHANNELS: Array[String] = ["local", "group", "department", "subgroup"]
const KIND_TEXT: String = "text"
const KIND_QUICK: String = "quick"
const KIND_EMOTE: String = "emote"
const KIND_SYSTEM: String = "system"

## Eine Nachricht an diese Spieler verteilen. entry: {channel, kind, from, name, text, repeat, time}
signal delivered(recipients: Array[int], entry: Dictionary)
## Für das Chatprotokoll (SaveSession schreibt es, 30 Tage).
signal logged(entry: Dictionary)
## Eine Meldung ist eingegangen (SaveSession speichert sie für die Moderation).
signal reported(report: Dictionary)
## Sperren oder Verwarnungen haben sich geändert (SaveSession speichert moderation.json).
signal moderation_changed
## Stummschalten/Blockieren eines Spielers hat sich geändert.
signal safety_changed(player_id: int)

## Für Tests: feste Zeit in Millisekunden (−1 = echte Zeit).
var now_override: int = -1

var _server: Node
# Spieler-ID → Zeiten (ms) der letzten Nachrichten (Spam-Schutz)
var _sent_times: Dictionary = {}
# Spieler-ID → {channel, text, time} der letzten eigenen Nachricht (Wiederholungen zusammenfassen)
var _last_sent: Dictionary = {}
# Spieler-ID → die letzten Nachrichten, die er gesehen hat (Zusammenhang für Meldungen)
var _seen: Dictionary = {}
# Konto-ID → {chat_banned_until: Unix-Sekunden, warnings: Anzahl}
var _moderation: Dictionary = {}


func _init(server: Node) -> void:
	_server = server


func config() -> ChatConfig:
	return GameData.chat


func now_msec() -> int:
	return now_override if now_override >= 0 else Time.get_ticks_msec()


func clear() -> void:
	_sent_times.clear()
	_last_sent.clear()
	_seen.clear()


## Ein Spieler ist gegangen.
func forget(player_id: int) -> void:
	_sent_times.erase(player_id)
	_last_sent.erase(player_id)
	_seen.erase(player_id)


# --- Senden -----------------------------------------------------------------------------------

## Freier Text in einen Kanal.
func request_send(player_id: int, channel: String, text: String) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or not channel in CHANNELS:
		return RequestResult.failure("")
	var message: String = text.strip_edges().replace("\n", " ")
	if message.is_empty():
		return RequestResult.failure("")
	if is_chat_banned(state.account_id):
		return _server._fail(player_id, TranslationServer.translate("Dein Chat ist im Moment gesperrt. Schnellchat und Emotes gehen weiter."))
	if not can_free_chat(state):
		return _server._fail(player_id, TranslationServer.translate("Freier Chat geht nach dem Einstieg – bis dahin gibt es den Schnellchat."))
	if message.length() > config().max_length:
		return _server._fail(player_id, TranslationServer.translate("Höchstens %d Zeichen pro Nachricht.") % config().max_length)
	if TextFilter.contains_personal_data(message):
		return _server._fail(player_id, TranslationServer.translate("Teile keine persönlichen Daten (Telefonnummer, E-Mail, Adresse, Links)."))
	return _send(player_id, channel, KIND_TEXT, TextFilter.censor(message))


## Ein Satz aus dem Schnellchat (geht immer, auch vor dem Einstieg und bei gesperrtem Chat).
func request_quick(player_id: int, channel: String, index: int) -> RequestResult:
	if _server.get_state(player_id) == null or not channel in CHANNELS \
			or index < 0 or index >= config().quick_phrases.size():
		return RequestResult.failure("")
	return _send(player_id, channel, KIND_QUICK, config().quick_phrases[index])


## Emote: alle in der Umgebung sehen es (z. B. «Fuchs winkt»).
func request_emote(player_id: int, emote_id: String) -> RequestResult:
	if _server.get_state(player_id) == null or not config().emotes.has(emote_id):
		return RequestResult.failure("")
	var result: RequestResult = _send(player_id, "local", KIND_EMOTE, emote_id)
	if result.ok:
		_server.count_stat(player_id, "emotes_sent")
		_server.count_first(player_id, "emote:" + emote_id, "emotes_used")
	return result


func can_free_chat(state: PlayerState) -> bool:
	var quest_id: String = config().free_chat_after_quest
	return quest_id.is_empty() or state.quest_log.is_completed(quest_id)


func _send(player_id: int, channel: String, kind: String, text: String) -> RequestResult:
	var now: int = now_msec()
	var times: Array = _sent_times.get(player_id, [])
	times = times.filter(func(time: int) -> bool: return now - time < int(config().burst_seconds * 1000.0))
	if times.size() >= config().burst_count:
		return _server._fail(player_id, TranslationServer.translate("Nicht so schnell – warte einen Moment."))
	times.append(now)
	_sent_times[player_id] = times
	var recipients: Array[int] = recipients_for(player_id, channel)
	if recipients.size() <= 1 and channel != "local":
		return _server._fail(player_id, TranslationServer.translate("In diesem Kanal liest gerade niemand mit."))
	var last: Dictionary = _last_sent.get(player_id, {})
	var repeat: int = 1
	if last.get("channel") == channel and last.get("text") == text \
			and now - int(last.get("time", 0)) < int(config().repeat_seconds * 1000.0):
		repeat = int(last.get("repeat", 1)) + 1
	_last_sent[player_id] = {"channel": channel, "text": text, "time": now, "repeat": repeat}
	var entry: Dictionary = {
		"channel": channel, "kind": kind, "from": player_id, "name": _server.display_name_of(player_id),
		"text": text, "repeat": repeat, "time": int(Time.get_unix_time_from_system()),
	}
	for recipient: int in recipients:
		var seen: Array = _seen.get(recipient, [])
		seen.append(entry)
		if seen.size() > config().report_context:
			seen.pop_front()
		_seen[recipient] = seen
	delivered.emit(recipients, entry)
	var log_entry: Dictionary = entry.duplicate()
	log_entry["account"] = _server.get_state(player_id).account_id
	logged.emit(log_entry)
	return RequestResult.success()


## Wer liest eine Nachricht dieses Spielers in diesem Kanal? (mit ihm selbst)
func recipients_for(player_id: int, channel: String) -> Array[int]:
	var candidates: Array[int] = []
	match channel:
		"local":
			var node: Node3D = _server.get_player_node(player_id)
			for other: int in _server.get_player_ids():
				if other == player_id or node != null and _server._is_near(other, node.global_position, config().local_radius):
					candidates.append(other)
		"group":
			candidates = _server.groups.members_of(player_id)
		"department":
			var department: Department = _server.departments.of_account(_server.get_state(player_id).account_id)
			if department == null:
				candidates.append(player_id)
			else:
				for other: int in _server.get_player_ids():
					if department.members.has(_server.get_state(other).account_id):
						candidates.append(other)
		"subgroup":
			candidates = _server.departments.life.online_subgroup(player_id)
	var sender: PlayerState = _server.get_state(player_id)
	var result: Array[int] = []
	for other: int in candidates:
		if other == player_id or not hides(_server.get_state(other), sender):
			result.append(other)
	return result


## Sieht «viewer» nichts von «sender»? (stummgeschaltet, blockiert – Blockieren in beide Richtungen)
static func hides(viewer: PlayerState, sender: PlayerState) -> bool:
	if viewer == null or sender == null:
		return false
	return sender.account_id in viewer.muted or sender.account_id in viewer.blocked \
		or viewer.account_id in sender.blocked


## Ist einer der beiden vom anderen blockiert? (Dann keine Einladungen, kein Tauschen.)
func is_blocked_between(player_a: int, player_b: int) -> bool:
	var a: PlayerState = _server.get_state(player_a)
	var b: PlayerState = _server.get_state(player_b)
	return a != null and b != null and (b.account_id in a.blocked or a.account_id in b.blocked)


# --- Stummschalten, Blockieren, Melden ---------------------------------------------------------

func request_mute(player_id: int, target_id: int, on: bool) -> RequestResult:
	return _set_listed(player_id, target_id, on, "muted")


func request_block(player_id: int, target_id: int, on: bool) -> RequestResult:
	var result: RequestResult = _set_listed(player_id, target_id, on, "blocked")
	if result.ok and on and _server.groups.is_grouped(player_id) and target_id in _server.groups.members_of(player_id):
		_server.groups.request_leave(player_id)  # mit Blockierten nicht in derselben Gruppe
	return result


func _set_listed(player_id: int, target_id: int, on: bool, list_name: String) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var target: PlayerState = _server.get_state(target_id)
	if state == null or target == null or target_id == player_id:
		return RequestResult.failure(TranslationServer.translate("Diese Person ist nicht da."))
	var list: Array[String] = state.muted if list_name == "muted" else state.blocked
	if on and not target.account_id in list:
		list.append(target.account_id)
	elif not on:
		list.erase(target.account_id)
	safety_changed.emit(player_id)
	return RequestResult.success()


## Was ein Spieler über seine Listen wissen darf: Spieler-IDs der Anwesenden, die er stumm/blockiert hat.
func safety_view(player_id: int) -> Dictionary:
	var state: PlayerState = _server.get_state(player_id)
	var view: Dictionary = {"muted": [], "blocked": []}
	if state == null:
		return view
	for other: int in _server.get_player_ids():
		var account: String = _server.get_state(other).account_id
		if account in state.muted:
			view["muted"].append(other)
		if account in state.blocked:
			view["blocked"].append(other)
	return view


## Melden: Grund und die letzten Nachrichten, die der Meldende gesehen hat, gehen an die Moderation.
func request_report(player_id: int, target_id: int, reason: String) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var target: PlayerState = _server.get_state(target_id)
	if state == null or target == null or target_id == player_id:
		return RequestResult.failure(TranslationServer.translate("Diese Person ist nicht da."))
	if not reason in config().report_reasons:
		return RequestResult.failure("")
	var report: Dictionary = {
		"time": Time.get_datetime_string_from_system(true),
		"reporter": state.account_id, "reported": target.account_id,
		"reported_name": _server.display_name_of(target_id), "reason": reason,
		"context": (_seen.get(player_id, []) as Array).duplicate(true),
	}
	reported.emit(report)
	_server._notify(player_id, TranslationServer.translate("Danke! Die Meldung ist bei der Moderation. Du kannst die Person auch blockieren."))
	return RequestResult.success()


# --- Moderation (Alpha: der Projektinhaber, z. B. über die Server-Konsole) ----------------------

func is_chat_banned(account_id: String) -> bool:
	var until: int = int((_moderation.get(account_id, {}) as Dictionary).get("chat_banned_until", 0))
	return until > int(Time.get_unix_time_from_system())


## Chat einer Person für einige Stunden sperren (0 = Sperre aufheben).
func ban_chat(account_id: String, hours: float) -> void:
	var entry: Dictionary = _moderation.get(account_id, {})
	entry["chat_banned_until"] = int(Time.get_unix_time_from_system() + hours * 3600.0) if hours > 0.0 else 0
	_moderation[account_id] = entry
	moderation_changed.emit()


func warn(account_id: String) -> void:
	var entry: Dictionary = _moderation.get(account_id, {})
	entry["warnings"] = int(entry.get("warnings", 0)) + 1
	_moderation[account_id] = entry
	for player_id: int in _server.get_player_ids():
		if _server.get_state(player_id).account_id == account_id:
			_server._notify(player_id, TranslationServer.translate("Verwarnung der Moderation: Bitte halte dich an die Chatregeln."))
	moderation_changed.emit()


func moderation_to_dict() -> Dictionary:
	return _moderation.duplicate(true)


func restore_moderation(data: Dictionary) -> void:
	_moderation = data.duplicate(true)
