# Anmeldung beim Server (Gegenstück: LoginClient). Hängt an Network, damit sie schon arbeitet, wenn jemand noch im Startmenü steht.
#
# Wer sich verbindet, steht zuerst nur am Schalter (Anmeldephase von Godot, SceneMultiplayer.auth_callback). Bis er hineingeht,
# nimmt der Server von ihm nichts anderes an als diese Nachrichten, und er bekommt auch nichts vom Spiel zu sehen:
#   hello      Frage → Version, Ausweis (ServerIdentity), Prüfwort
#   details    nur bei verschiedenem Stand: was das Spiel alles kennt → was der Server alles kennt (GameVersion). Ob es passt, entscheidet
#              das Spiel; beide schreiben ins Protokoll, was verschieden ist.
#   sign_in    Name + Passwort → Profil
#   resume     Zugangsschlüssel dieses Geräts → Profil
#   register   Name + Passwort (+ Einladungscode) → neues Konto. Wer schon mit einem Konto ohne Namen angemeldet ist, benennt es damit.
#   look       neues Aussehen → Profil
#   password   altes und neues Passwort
#   sign_out   dieses Gerät vergessen
#   enter      hinein in die Welt. Spielt das Konto schon auf einem anderen Gerät, übernimmt dieses hier.
#
# Geheimes ist mit dem öffentlichen Schlüssel des Servers verschlüsselt und enthält das Prüfwort dieser Verbindung. So nützt es
# niemandem, der mithört, und es lässt sich nicht später noch einmal abspielen.
class_name LoginDesk
extends Node

## Diese Person ist drin: Jetzt legt PlayerSync ihre Figur an.
signal entered(peer_id: int, account_id: String, player_name: String)
## Das Konto spielt auf einem anderen Gerät weiter: PlayerSync speichert und verabschiedet dieses hier.
signal taken_over(peer_id: int)

const CHALLENGE_BYTES: int = 32
## So lange wartet der Server, bis er jemanden trennt (damit der Grund ankommt).
const GOODBYE_SECONDS: float = 0.5
## Grösser ist keine echte Nachricht (ausser «details», das geht nur einmal pro Verbindung).
const MAX_BYTES: int = 8192
const CHECK_SECONDS: float = 5.0
const WRONG_LOGIN: String = "Name oder Passwort stimmt nicht."
const TAKEN_OVER: String = "Du spielst jetzt auf einem anderen Gerät weiter."

## Konten und Spielstände. null, solange die Welt noch lädt: Dann warten die Nachrichten.
var save_session: SaveSession = null:
	set(value):
		save_session = value
		if value != null:
			_answer_waiting()

# Verbindung → {"challenge", "has_compared", "account_id", "name", "state": State, "until": Sekunden, "has_loaded"}
var _guests: Dictionary[int, Dictionary] = {}
var _waiting: Array[Dictionary] = []
var _limiter: LoginLimiter

enum State { WAITING, SIGNED_IN, ENTERING, INSIDE }


func _ready() -> void:
	_limiter = LoginLimiter.new(Network.config)
	(multiplayer as SceneMultiplayer).peer_authenticating.connect(_on_arrived)
	(multiplayer as SceneMultiplayer).peer_authentication_failed.connect(forget)
	Network.peer_connected.connect(_on_entered)
	Network.peer_disconnected.connect(forget)
	var timer := Timer.new()
	timer.wait_time = CHECK_SECONDS
	timer.timeout.connect(_send_idle_away)
	timer.autostart = true
	add_child(timer)


## Bei jedem neuen Start eines Servers und beim Verlassen: niemand steht mehr am Schalter.
func clear() -> void:
	_guests.clear()
	_waiting.clear()


func forget(peer_id: int) -> void:
	_guests.erase(peer_id)


## Die erste Position dieser Person ist da (PlayerSync): Ihr Ladebild ist weg. Bis dahin darf ihr Programm lange stillstehen, denn beim
## allerersten Mal übersetzt es Shader. Gibt true zurück, wenn sich damit etwas geändert hat.
func finish_loading(peer_id: int) -> bool:
	var guest: Dictionary = _guests.get(peer_id, {})
	if guest.is_empty() or guest["state"] != State.INSIDE or guest["has_loaded"]:
		return false
	guest["has_loaded"] = true
	_set_patience(peer_id, 0)
	return true


## Eine Nachricht aus dem Netz (Network).
func receive(peer_id: int, bytes: PackedByteArray) -> void:
	if not _guests.has(peer_id):
		return
	var limit: int = MAX_BYTES + (0 if _guests[peer_id]["has_compared"] else GameVersion.MAX_DETAILS_BYTES)
	var request: Variant = bytes_to_var(bytes) if bytes.size() <= limit else null
	if not request is Dictionary:
		return
	if save_session == null:
		_waiting.append({"peer": peer_id, "request": request})
		return
	var answer: Dictionary = handle(peer_id, request, _address_of(peer_id), Time.get_ticks_msec() / 1000.0)
	if answer.is_empty():
		return
	_send(peer_id, answer)
	if answer["ok"] and answer["to"] == "enter":
		(multiplayer as SceneMultiplayer).complete_auth(peer_id)  # fehlt nur noch, dass drüben die Welt geladen ist


## Jemand ist an den Schalter getreten (öffentlich für Tests).
func arrive(peer_id: int, now: float) -> void:
	_guests[peer_id] = {"challenge": PackedByteArray(), "has_compared": false, "account_id": "", "name": "", "state": State.WAITING,
		"until": now + Network.config.login_wait_minutes * 60.0, "has_loaded": false}


## Prüft eine Nachricht und gibt die Antwort zurück: {"to", "ok", …}, bei Nein mit "reason" und "text". Ohne Netz, damit Tests
## sie direkt aufrufen können.
func handle(peer_id: int, request: Dictionary, address: String, now: float) -> Dictionary:
	var what: String = str(request.get("do", ""))
	var guest: Dictionary = _guests.get(peer_id, {})
	if guest.is_empty() or guest["state"] == State.INSIDE or guest["state"] == State.ENTERING:
		return {}
	if (guest["challenge"] as PackedByteArray).is_empty() != (what == "hello"):
		return {}  # zuerst genau einmal «hello»
	var is_signed_in: bool = guest["state"] == State.SIGNED_IN
	var answer: Dictionary = _no("unknown", "Das versteht der Server nicht.")
	match what:
		"hello":
			answer = _hello(guest, request)
		"details" when not guest["has_compared"]:
			answer = _compare_versions(guest, request)
		"sign_in":
			answer = _sign_in(guest, request, address, now)
		"resume":
			answer = _resume(guest, request)
		"register":
			answer = _register(guest, request, address, now)
		"look" when is_signed_in:
			answer = _change_look(guest, request)
		"password" when is_signed_in:
			answer = _change_password(guest, request, address, now)
		"sign_out" when is_signed_in:
			answer = _sign_out(guest, request)
		"enter" when is_signed_in:
			answer = _enter(peer_id, guest, now)
	if answer["ok"] and guest["state"] == State.SIGNED_IN:
		guest["until"] = now + Network.config.profile_wait_minutes * 60.0
	answer["to"] = what
	return answer


# --------------------------------------------------------------------------------------------
# Die einzelnen Nachrichten
# --------------------------------------------------------------------------------------------

func _hello(guest: Dictionary, request: Dictionary) -> Dictionary:
	guest["challenge"] = Crypto.new().generate_random_bytes(CHALLENGE_BYTES)
	var identity: ServerIdentity = save_session.get_identity()
	var question: Variant = request.get("question")
	if identity == null or not question is PackedByteArray:
		return _no("closed", "Der Server kann gerade nicht speichern. Bitte später noch einmal versuchen.")
	return {"ok": true, "version": GameVersion.to_bytes(GameVersion.own()), "key": identity.public_key(), "signature": identity.sign_question(question),
		"challenge": guest["challenge"]}


func _compare_versions(guest: Dictionary, request: Dictionary) -> Dictionary:
	guest["has_compared"] = true
	var theirs: Variant = request.get("details")
	var details: Dictionary = GameVersion.details_from_bytes(theirs) if theirs is PackedByteArray else {}
	if not details.is_empty():
		print("LoginDesk: Jemand mit einem anderen Stand möchte beitreten.")
		Network.log_differences(details, "beim Gast")
	return {"ok": true, "details": GameVersion.to_bytes(GameVersion.details())}


func _sign_in(guest: Dictionary, request: Dictionary, address: String, now: float) -> Dictionary:
	var player_name: String = _text(request, "name")
	if not _limiter.may_try(address, AccountBook.key_of(player_name), now):
		return _too_many()
	var secrets: PackedByteArray = _open(guest, request)
	var account_id: String = save_session.accounts.find_login(player_name, secrets.slice(0, AccountBook.SECRET_BYTES))
	if account_id.is_empty():
		_limiter.add_failure(address, AccountBook.key_of(player_name), now)
		return _no("wrong", WRONG_LOGIN)
	_remember_device(account_id, secrets.slice(AccountBook.SECRET_BYTES))
	return _welcome(guest, account_id)


func _resume(guest: Dictionary, request: Dictionary) -> Dictionary:
	var account_id: String = save_session.accounts.find_device(_open(guest, request).hex_encode())
	return _welcome(guest, account_id) if not account_id.is_empty() else _no("unknown_device", "Bitte melde dich neu an.")


func _register(guest: Dictionary, request: Dictionary, address: String, now: float) -> Dictionary:
	var player_name: String = _text(request, "name").strip_edges()
	var has_account: bool = not String(guest["account_id"]).is_empty()
	if has_account and not String(guest["name"]).is_empty():
		return _no("unknown", "Du bist schon angemeldet.")
	if not save_session.accepts_players():
		return _no("closed", "Der Server kann gerade nicht speichern. Bitte später noch einmal versuchen.")
	var problem: String = NameFilter.problem(player_name)
	if not problem.is_empty():
		return _no("name", problem)
	if save_session.accounts.has_name(player_name) or _is_host(player_name):
		return _no("name", "Diesen Namen gibt es hier schon. Gehört er dir, dann melde dich an. Sonst wähle einen anderen.")
	if not has_account and _needs_invite():
		var code: String = _text(request, "invite")
		if code.is_empty():
			return _no("invite", "Für diesen Server brauchst du einen Einladungscode. Frag die Person, die ihn betreibt.")
		if not _limiter.may_try(address, "", now):
			return _too_many()
		if not save_session.get_access().admits(code):
			_limiter.add_failure(address, "", now)
			return _no("invite", "Dieser Einladungscode stimmt nicht. Frag die Person, die den Server betreibt.")
	var secrets: PackedByteArray = _open(guest, request)
	var account_id: String = save_session.accounts.add_login(player_name, secrets.slice(0, AccountBook.SECRET_BYTES), guest["account_id"])
	if account_id.is_empty():
		return _no("unknown", "Das hat nicht geklappt. Versuch es noch einmal.")
	_remember_device(account_id, secrets.slice(AccountBook.SECRET_BYTES))
	print("LoginDesk: Neues Konto «%s»." % player_name)
	return _welcome(guest, account_id)


func _change_look(guest: Dictionary, request: Dictionary) -> Dictionary:
	if not request.get("look") is Dictionary:
		return _no("unknown", "Das Aussehen ist nicht angekommen.")
	save_session.choose_look(guest["account_id"], CharacterLook.from_dict(request["look"]))
	return _welcome(guest, guest["account_id"])


func _change_password(guest: Dictionary, request: Dictionary, address: String, now: float) -> Dictionary:
	var name_key: String = AccountBook.key_of(guest["name"])
	if not _limiter.may_try(address, name_key, now):
		return _too_many()
	var secrets: PackedByteArray = _open(guest, request)
	var size: int = AccountBook.SECRET_BYTES
	if save_session.accounts.find_login(guest["name"], secrets.slice(0, size)) != guest["account_id"]:
		_limiter.add_failure(address, name_key, now)
		return _no("wrong", "Das bisherige Passwort stimmt nicht.")
	if not save_session.accounts.change_secret(guest["account_id"], secrets.slice(size, size * 2)):
		return _no("unknown", "Das hat nicht geklappt. Versuch es noch einmal.")
	_remember_device(guest["account_id"], secrets.slice(size * 2))
	return {"ok": true}


func _sign_out(guest: Dictionary, request: Dictionary) -> Dictionary:
	var device_key: PackedByteArray = _open(guest, request)
	if save_session.accounts.find_device(device_key.hex_encode()) == guest["account_id"]:
		save_session.accounts.remove_device(device_key.hex_encode())
	guest.merge({"account_id": "", "name": "", "state": State.WAITING}, true)
	return {"ok": true}


func _enter(peer_id: int, guest: Dictionary, now: float) -> Dictionary:
	if String(guest["name"]).is_empty():
		return _no("name", "Wähle zuerst einen Namen und ein Passwort.")
	if not save_session.accepts_players():
		return _no("closed", "Der Server kann gerade nicht speichern. Bitte später noch einmal versuchen.")
	var others: Array[int] = []
	var old_device: int = 0
	for other: int in _guests:
		if other == peer_id or not _guests[other]["state"] in [State.ENTERING, State.INSIDE]:
			continue
		if _guests[other]["account_id"] == guest["account_id"]:
			old_device = other
		else:
			others.append(other)
	if others.size() >= Network.config.max_clients + (0 if Network.has_local_player() else 1):
		return _no("full", "Der Server ist voll. Versuch es später noch einmal.")
	if old_device != 0:
		if _guests[old_device]["state"] == State.INSIDE:
			forget(old_device)
			taken_over.emit(old_device)
		else:
			say_goodbye(old_device, TAKEN_OVER)
	guest["state"] = State.ENTERING
	guest["until"] = now + Network.config.loading_timeout_seconds
	return {"ok": true}


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

func _welcome(guest: Dictionary, account_id: String) -> Dictionary:
	guest["account_id"] = account_id
	guest["name"] = save_session.accounts.name_of(account_id)
	guest["state"] = State.SIGNED_IN
	return {"ok": true, "name": guest["name"], "state": save_session.read_profile(account_id)}


func _remember_device(account_id: String, device_key: PackedByteArray) -> void:
	if device_key.size() == AccountBook.DEVICE_KEY_BYTES:  # leer = nicht angemeldet bleiben
		save_session.accounts.add_device(device_key.hex_encode(), account_id)


# Geheimes entschlüsseln. Leer, wenn etwas nicht stimmt oder das Prüfwort zu einer anderen Verbindung gehört.
func _open(guest: Dictionary, request: Dictionary) -> PackedByteArray:
	var identity: ServerIdentity = save_session.get_identity()
	if identity == null or not request.get("sealed") is PackedByteArray:
		return PackedByteArray()
	var content: PackedByteArray = identity.open_sealed(request["sealed"])
	return content.slice(CHALLENGE_BYTES) if content.slice(0, CHALLENGE_BYTES) == guest["challenge"] else PackedByteArray()


func _needs_invite() -> bool:
	return save_session.get_access() != null and save_session.get_access().invite_required


func _is_host(player_name: String) -> bool:
	return Network.has_local_player() and AccountBook.key_of(NameFilter.clean(Network.player_name, 1)) == AccountBook.key_of(player_name)


func _no(reason: String, text: String) -> Dictionary:
	return {"ok": false, "reason": reason, "text": text}


func _too_many() -> Dictionary:
	return _no("pause", "Zu viele Versuche. Warte eine Minute und versuch es dann noch einmal.")


static func _text(request: Dictionary, key: String) -> String:
	return String(request[key]).left(40) if request.get(key) is String else ""


# --------------------------------------------------------------------------------------------
# Netz
# --------------------------------------------------------------------------------------------

func _on_arrived(peer_id: int) -> void:
	if Network.mode == Network.Mode.CLIENT:
		return
	arrive(peer_id, Time.get_ticks_msec() / 1000.0)
	_set_patience(peer_id, int(Network.config.loading_timeout_seconds * 1000.0))


# Die Hauptszene steht drüben: Ab jetzt ist es ein Mitspieler. Geladen hat er noch nicht fertig (finish_loading).
func _on_entered(peer_id: int) -> void:
	if Network.mode == Network.Mode.CLIENT or not _guests.has(peer_id):
		return
	var guest: Dictionary = _guests[peer_id]
	guest["state"] = State.INSIDE
	entered.emit(peer_id, guest["account_id"], guest["name"])


# So lange darf ein Gerät stumm sein. Beim Laden der Welt steht das Programm drüben eine Weile still, im Spiel gilt wieder der
# übliche Wert von ENet (0). Ohne Netz (Tests) gibt es nichts einzustellen.
func _set_patience(peer_id: int, milliseconds: int) -> void:
	var host := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var peer: ENetPacketPeer = host.get_peer(peer_id) if host != null else null
	if peer != null:
		peer.set_timeout(0, milliseconds, milliseconds)


func _answer_waiting() -> void:
	var waiting: Array[Dictionary] = _waiting.duplicate()
	_waiting.clear()
	for entry: Dictionary in waiting:
		receive(entry["peer"], var_to_bytes(entry["request"]))


func _send(peer_id: int, answer: Dictionary) -> void:
	(multiplayer as SceneMultiplayer).send_auth(peer_id, var_to_bytes(answer))


## Jemanden am Schalter verabschieden, mit Grund.
func say_goodbye(peer_id: int, text: String) -> void:
	var can_hear: bool = _guests.has(peer_id) and _guests[peer_id]["state"] != State.ENTERING
	forget(peer_id)
	if not peer_id in (multiplayer as SceneMultiplayer).get_authenticating_peers():
		return
	if can_hear:  # wer schon hineingeht, hört am Schalter nichts mehr
		_send(peer_id, {"to": "goodbye", "ok": false, "reason": "goodbye", "text": text})
	await get_tree().create_timer(GOODBYE_SECONDS).timeout
	if peer_id in (multiplayer as SceneMultiplayer).get_authenticating_peers():
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)


# Wer nur dasteht, belegt einen Platz. Das Spiel verbindet sich von selbst wieder, sobald dort jemand weitermacht.
func _send_idle_away() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	for peer_id: int in _guests.keys():
		if _guests[peer_id]["state"] != State.INSIDE and now > float(_guests[peer_id]["until"]):
			say_goodbye(peer_id, "Du warst lange nicht da. Verbinde dich einfach neu.")


func _address_of(peer_id: int) -> String:
	var peer: ENetPacketPeer = (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer_id)
	return peer.get_remote_address() if peer != null else ""
