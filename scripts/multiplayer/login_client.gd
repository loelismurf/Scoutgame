# Anmeldung bei einem Server, von der Seite des Spiels aus (Gegenstück: LoginDesk, dort stehen die Nachrichten). Hängt an Network.
#
# Jede Funktion wartet auf die Antwort des Servers und gibt sie zurück: {"ok": bool, "reason": String, "text": String}. Beispiel:
#     var answer: Dictionary = await Network.login.open("192.168.1.20", 24680)
#     if answer["ok"]:
#         answer = await Network.login.sign_in("Dachs", "geheimes Wort", true)
# Das Passwort bleibt auf diesem Gerät: Hinaus geht nur ein daraus berechneter Wert (AccountBook.derive), und auch der verschlüsselt.
# Bleibt man angemeldet, liegt hier ein Zugangsschlüssel für genau dieses Gerät (ClientProfile).
class_name LoginClient
extends Node

signal _answered(answer: Dictionary)

## Kennung des Servers (ServerIdentity), leer = nicht verbunden.
var server_id: String = ""
## Version und Stand des Servers (GameVersion), leer = noch nie verbunden.
var server_version: Dictionary = {}
## So heisst man auf diesem Server. Leer, obwohl angemeldet: ein Konto von früher, das noch keinen Namen hat.
var player_name: String = ""
## Der eigene Stand auf dem Server (Stufe, Kleider, Aussehen). null = nicht angemeldet. Bleibt da, wenn die Verbindung abreisst.
var person: PlayerState = null

var _public_key: String = ""
var _challenge: PackedByteArray = PackedByteArray()
var _question: PackedByteArray = PackedByteArray()
var _expected: String = ""
var _device_key: String = ""
# Nur wenn man nicht angemeldet bleiben will: damit man nach einer Unterbrechung nicht neu tippen muss.
var _secret: PackedByteArray = PackedByteArray()
var _is_signed_in: bool = false
var _is_entering: bool = false
var _wait_timer: Timer


func _ready() -> void:
	(multiplayer as SceneMultiplayer).peer_authenticating.connect(_on_connected)
	Network.connection_lost.connect(_on_connection_lost)
	_wait_timer = Timer.new()
	_wait_timer.one_shot = true
	_wait_timer.timeout.connect(func() -> void: Network.drop(GameVersion.problem({})))
	add_child(_wait_timer)


func is_open() -> bool:
	return not server_id.is_empty() and Network.mode == Network.Mode.CLIENT


func is_signed_in() -> bool:
	return is_open() and _is_signed_in


## Hat man «Spielen» gedrückt, und der Server hat ja gesagt?
func is_entering() -> bool:
	return _is_entering


## Mit einem Server verbinden und prüfen, ob beide Programme zusammenpassen. Ist dieses Gerät dort bekannt, ist man danach gleich
## angemeldet.
func open(address: String, port: int) -> Dictionary:
	_forget_person()
	return await _connect_to(address, port)


func _connect_to(address: String, port: int) -> Dictionary:
	_answered.emit(_failure("cancelled", ""))  # wer noch auf den letzten Server wartet
	_forget_connection()
	var error_text: String = Network.start_client(address, port)
	if not error_text.is_empty():
		return _failure("connection", error_text)
	var answer: Dictionary = await _wait_for("hello")
	if not answer["ok"]:
		close()
		return answer
	server_version = GameVersion.from_bytes(_bytes(answer, "version"))
	var details: Dictionary = {}
	if GameVersion.needs_details(server_version):
		var comparison: Dictionary = await _compare_versions()
		if not comparison["ok"] and comparison["reason"] in ["connection", "cancelled"]:
			close()
			return comparison
		details = GameVersion.details_from_bytes(_bytes(comparison, "details"))
		print("LoginClient: Mein Spiel: %s. Server: %s." % [GameVersion.describe(GameVersion.own()), GameVersion.describe(server_version)])
		if not details.is_empty():
			Network.log_differences(details, "beim Server")
	var problem: String = GameVersion.problem(server_version, details)
	if problem.is_empty():
		server_id = ServerIdentity.verified_id(str(answer.get("key", "")), _question, _bytes(answer, "signature"))
		if server_id.is_empty():
			problem = "Der Server konnte sich nicht ausweisen. Es wurde nichts gesendet."
	if not problem.is_empty():
		print("LoginClient: %s" % problem)
		close()
		return _failure("version", problem)
	_public_key = answer["key"]
	_challenge = _bytes(answer, "challenge")
	_device_key = ClientProfile.get_access_key(server_id, Network.server_address)
	if not _device_key.is_empty():
		answer = await _ask({"do": "resume", "sealed": _seal(_device_key.hex_decode())})
		if not answer["ok"] and answer["reason"] == "unknown_device":  # Gerät abgemeldet oder Passwort geändert
			ClientProfile.forget_access_key(server_id, Network.server_address)
			_device_key = ""
			_secret = PackedByteArray()
			return {"ok": true}
		return answer
	return {"ok": true}


# Der Server hat einen anderen Stand: sich gegenseitig sagen, was man alles kennt.
func _compare_versions() -> Dictionary:
	(multiplayer as SceneMultiplayer).send_auth(1, var_to_bytes({"do": "details", "details": GameVersion.to_bytes(GameVersion.details())}))
	return await _wait_for("details")


## Ist die Verbindung inzwischen abgerissen (Handy weggelegt, Server neu gestartet), stellt das sie wieder her, samt Anmeldung.
func reopen() -> Dictionary:
	if is_open():
		return {"ok": true}
	var was_signed_in: bool = person != null
	var answer: Dictionary = await _connect_to(Network.server_address.get_slice(":", 0), int(Network.server_address.get_slice(":", 1)))
	if answer["ok"] and was_signed_in and not is_signed_in():
		if not _secret.is_empty():
			answer = await _ask({"do": "sign_in", "name": player_name, "sealed": _seal(_secret)})
		if not is_signed_in():
			_forget_person()
			return _failure("signed_out", "Bitte melde dich neu an.")
	return answer


func sign_in(wanted_name: String, password: String, stays: bool) -> Dictionary:
	return await _send_login("sign_in", wanted_name, password, stays, "")


## Neues Konto. Mit einem Konto von früher (ohne Namen) gibt das ihm Namen und Passwort.
func register(wanted_name: String, password: String, stays: bool, invite_code: String = "") -> Dictionary:
	return await _send_login("register", wanted_name, password, stays, invite_code)


func send_look(look: CharacterLook) -> Dictionary:
	return await _ask({"do": "look", "look": look.to_dict()})


## Danach sind alle anderen Geräte abgemeldet.
func change_password(old_password: String, new_password: String) -> Dictionary:
	var old_secret: PackedByteArray = await _derive(old_password, player_name)
	var new_secret: PackedByteArray = await _derive(new_password, player_name)
	var new_key: String = AccountBook.new_device_key() if not _device_key.is_empty() else ""
	var answer: Dictionary = await _ask({"do": "password", "sealed": _seal(old_secret + new_secret + new_key.hex_decode())})
	if answer["ok"]:
		_remember(new_key, new_secret)
	return answer


func sign_out() -> void:
	if is_signed_in():
		await _ask({"do": "sign_out", "sealed": _seal(_device_key.hex_decode())})
	ClientProfile.forget_access_key(server_id, Network.server_address)
	_forget_person()


## Hinein in die Welt. Danach lädt das Ladebild die Hauptszene, und PlayerSync meldet mit finish_entering, dass sie bereit ist.
func enter() -> Dictionary:
	var answer: Dictionary = await _ask({"do": "enter"})
	_is_entering = answer["ok"]
	if _is_entering:
		Network.player_name = player_name
	return answer


func finish_entering() -> void:
	_is_entering = false
	(multiplayer as SceneMultiplayer).complete_auth(1)


## Das Ladebild ist weg (PlayerSync). Bis dahin stand das Programm manchmal lange still, ab jetzt gilt wieder die übliche Geduld.
func finish_loading() -> void:
	_set_patience(0)


## Ohne Menü (Kommandozeile und Tests): angemeldet geblieben, sonst anmelden, sonst ein neues Konto.
func sign_in_or_register(wanted_name: String, password: String, invite_code: String) -> Dictionary:
	var answer: Dictionary = {"ok": true}
	if not is_signed_in():
		answer = await sign_in(wanted_name, password, true)
	if not is_signed_in() or player_name.is_empty():
		answer = await register(wanted_name, password, true, invite_code)
	return answer


## Verbindung schliessen. Wer gerade auf eine Antwort wartet, bekommt «abgebrochen».
func close() -> void:
	Network.close()
	_forget_connection()
	_answered.emit(_failure("cancelled", ""))


## Eine Nachricht aus dem Netz (Network).
func receive(bytes: PackedByteArray) -> void:
	var answer: Variant = bytes_to_var(bytes)
	if not answer is Dictionary or not answer.get("ok") is bool:
		return
	if answer.get("to") == "goodbye":
		Network.disconnect_reason = str(answer.get("text", ""))
	elif answer.get("to") == _expected:
		_wait_timer.stop()
		_answered.emit(answer)


# --------------------------------------------------------------------------------------------

func _send_login(what: String, wanted_name: String, password: String, stays: bool, invite_code: String) -> Dictionary:
	var secret: PackedByteArray = await _derive(password, wanted_name)
	var new_key: String = AccountBook.new_device_key() if stays else ""
	var answer: Dictionary = await _ask({"do": what, "name": wanted_name, "invite": invite_code,
		"sealed": _seal(secret + new_key.hex_decode())})
	if answer["ok"]:
		_remember(new_key, secret)
	return answer


func _remember(new_key: String, secret: PackedByteArray) -> void:
	_device_key = new_key
	_secret = PackedByteArray() if not new_key.is_empty() else secret
	if new_key.is_empty():
		ClientProfile.forget_access_key(server_id, Network.server_address)
	else:
		ClientProfile.set_access_key(server_id, Network.server_address, new_key)


func _ask(request: Dictionary) -> Dictionary:
	if not is_open():
		return _failure("connection", "Die Verbindung zum Server wurde getrennt.")
	(multiplayer as SceneMultiplayer).send_auth(1, var_to_bytes(request))
	var answer: Dictionary = await _wait_for(request["do"])
	if answer["ok"] and answer.get("state") is Dictionary:
		_is_signed_in = true
		player_name = str(answer.get("name", ""))
		person = PlayerState.new(0, GameData.rules.backpack_slots)
		person.load_from_dict(answer["state"])
	return answer


func _wait_for(what: String) -> Dictionary:
	_expected = what
	var answer: Dictionary = await _answered
	_expected = ""
	return answer


func _seal(content: PackedByteArray) -> PackedByteArray:
	return ServerIdentity.seal(_public_key, _challenge + content)


# Das Rechnen dauert absichtlich eine Weile, darum läuft es neben dem Spiel her.
func _derive(password: String, wanted_name: String) -> PackedByteArray:
	var results: Array[PackedByteArray] = []
	var id: String = server_id
	var task: int = WorkerThreadPool.add_task(func() -> void: results.append(AccountBook.derive(password, id, wanted_name)))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return results[0]


func _failure(reason: String, text: String) -> Dictionary:
	return {"ok": false, "reason": reason, "text": text}


static func _bytes(answer: Dictionary, key: String) -> PackedByteArray:
	return answer[key] if answer.get(key) is PackedByteArray else PackedByteArray()


func _forget_connection() -> void:
	server_id = ""
	_is_entering = false
	_is_signed_in = false
	_wait_timer.stop()


func _forget_person() -> void:
	_is_signed_in = false
	person = null
	player_name = ""
	_device_key = ""
	_secret = PackedByteArray()


func _on_connected(peer_id: int) -> void:
	if Network.mode != Network.Mode.CLIENT:
		return
	_set_patience(int(Network.config.loading_timeout_seconds * 1000.0))
	_question = ServerIdentity.new_question()
	_wait_timer.start(Network.config.version_wait_seconds)
	(multiplayer as SceneMultiplayer).send_auth(peer_id, var_to_bytes({"do": "hello", "question": _question}))


# So lange darf der Server stumm sein, siehe LoginDesk. 0 = der übliche Wert von ENet.
func _set_patience(milliseconds: int) -> void:
	(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(1).set_timeout(0, milliseconds, milliseconds)


func _on_connection_lost(reason: String) -> void:
	_forget_connection()
	_answered.emit(_failure("connection", reason))
