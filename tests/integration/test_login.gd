# Anmeldung beim Server (LoginDesk), ohne echtes Netzwerk: Der Test ist das Spiel und schickt dem Schalter dieselben Nachrichten.
# Mit echtem Netzwerk prüft es tests/network/two_instances.ps1.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/login"
const GUEST: int = 77
const OTHER: int = 78
const HOME: String = "192.168.1.30"

var _main: Node
var _sync: PlayerSync
var _save: SaveSession
var _desk: LoginDesk
var _challenges: Dictionary[int, PackedByteArray] = {}


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_sync = _main.get_node("PlayerSync")
	_save = _main.get_node("SaveSession")
	_save.open_access(["--open"])
	_desk = Network.desk
	_desk.clear()
	_desk._limiter = LoginLimiter.new(Network.config)
	_desk.save_session = _save
	await wait_physics_frames(2)
	for peer_id: int in [GUEST, OTHER]:
		_hello(peer_id)


func after_each() -> void:
	_desk.clear()
	remove_child(_main)
	_main.free()
	Server.reset()


func after_all() -> void:
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _hello(peer_id: int) -> void:
	_desk.arrive(peer_id, 0.0)
	_challenges[peer_id] = _ask(peer_id, {"do": "hello", "question": ServerIdentity.new_question()})["challenge"]


func _ask(peer_id: int, request: Dictionary, now: float = 1.0) -> Dictionary:
	return _desk.handle(peer_id, request, HOME, now)


# Verschlüsselt wie LoginClient. word steht für das Passwort, device für den Zugangsschlüssel des Geräts.
func _seal(peer_id: int, word: String, device: String = "") -> PackedByteArray:
	return ServerIdentity.seal(_save.get_identity().public_key(),
		_challenges[peer_id] + (word.sha256_buffer() if not word.is_empty() else PackedByteArray()) + _key(device))


func _key(device: String) -> PackedByteArray:
	return device.md5_buffer() if not device.is_empty() else PackedByteArray()


func _register(peer_id: int, player_name: String, word: String = "geheim", invite: String = "", device: String = "") -> Dictionary:
	return _ask(peer_id, {"do": "register", "name": player_name, "sealed": _seal(peer_id, word, device), "invite": invite})


func _sign_in(peer_id: int, player_name: String, word: String, device: String = "", now: float = 1.0) -> Dictionary:
	return _ask(peer_id, {"do": "sign_in", "name": player_name, "sealed": _seal(peer_id, word, device)}, now)


# So kommt jemand herein, nachdem beide Seiten bereit sind.
func _enter(peer_id: int) -> bool:
	if not _ask(peer_id, {"do": "enter"})["ok"]:
		return false
	var guest: Dictionary = _desk._guests[peer_id]
	guest["state"] = LoginDesk.State.INSIDE
	return _sync.server_add_player(peer_id, guest["name"], guest["account_id"])


func test_new_account_then_sign_in_on_another_device() -> void:
	var answer: Dictionary = _register(GUEST, "Dachs", "geheim", "", "pc")
	assert_true(answer["ok"], str(answer))
	assert_eq(answer["name"], "Dachs")
	assert_true(_enter(GUEST))
	assert_eq(_sync.name_of(GUEST), "Dachs")
	Server.get_state(GUEST).inventory.add("holz", 7)

	assert_true(_sign_in(OTHER, "dachs", "geheim", "handy")["ok"])
	watch_signals(_desk)
	_desk.taken_over.connect(_sync.server_remove_player, CONNECT_ONE_SHOT)
	assert_true(_enter(OTHER))
	assert_signal_emitted_with_parameters(_desk, "taken_over", [GUEST])
	assert_null(Server.get_state(GUEST), "das erste Gerät ist draussen")
	assert_eq(Server.get_state(OTHER).inventory.count("holz"), 7, "es geht genau dort weiter")


func test_nobody_plays_without_signing_in() -> void:
	assert_false(_ask(GUEST, {"do": "enter"})["ok"])
	assert_false(_ask(GUEST, {"do": "look", "look": {}})["ok"])
	assert_eq(_ask(99, {"do": "enter"}), {}, "wer nie angeklopft hat, bekommt keine Antwort")
	assert_eq(_ask(GUEST, {"do": "hello", "question": ServerIdentity.new_question()}), {}, "nur einmal")


## Bei verschiedenem Stand sagen sich beide, was sie kennen (E-176), noch vor Name und Passwort.
func test_compares_what_both_programs_know_only_once() -> void:
	var question: Dictionary = {"do": "details", "details": GameVersion.to_bytes(GameVersion.details())}
	var answer: Dictionary = _ask(GUEST, question)
	assert_true(answer["ok"])
	assert_eq(GameVersion.details_from_bytes(answer["details"])["ids"].size(), GameVersion.details()["ids"].size())
	assert_false(_ask(GUEST, question)["ok"], "einmal pro Verbindung genügt, sonst liesse sich das Protokoll füllen")
	assert_true(_ask(OTHER, {"do": "details", "details": "Unsinn"})["ok"], "Unsinn stört den Server nicht")
	assert_true(_register(GUEST, "Dachs")["ok"], "danach geht die Anmeldung normal weiter")


func test_wrong_password_and_unknown_name_sound_the_same() -> void:
	_register(GUEST, "Dachs")
	var wrong: Dictionary = _sign_in(OTHER, "Dachs", "falsch")
	var unknown: Dictionary = _sign_in(OTHER, "Hase", "geheim")
	assert_false(wrong["ok"])
	assert_eq(wrong, unknown)
	assert_false(_enter(OTHER))


func test_guessing_is_slowed_down() -> void:
	_register(GUEST, "Dachs")
	for i: int in Network.config.failed_logins_per_name:
		assert_eq(_sign_in(OTHER, "Dachs", "falsch %d" % i)["reason"], "wrong")
	assert_eq(_sign_in(OTHER, "Dachs", "geheim")["reason"], "pause", "auch das richtige Passwort wartet jetzt")
	assert_true(_sign_in(OTHER, "Dachs", "geheim", "", 2.0 + Network.config.login_pause_seconds)["ok"])


func test_nobody_takes_a_name_that_exists() -> void:
	_register(GUEST, "Dachs")
	assert_eq(_register(OTHER, "DACHS", "anderes")["reason"], "name")
	assert_eq(_register(OTHER, "a@b.ch")["reason"], "name")
	Network.player_name = "Fuchs"
	assert_eq(_register(OTHER, "fuchs")["reason"], "name", "so heisst schon, wer den Server mit eigener Figur betreibt")
	Network.player_name = ""


func test_new_accounts_need_the_invite_code_only_if_the_server_wants_it() -> void:
	assert_true(_register(GUEST, "Dachs")["ok"], "offener Server: keine Frage")
	_save.open_access([])
	var access: ServerAccess = _save.get_access()
	assert_true(access.invite_required, "«--open» galt nur für das letzte Mal")
	assert_eq(_register(OTHER, "Igel")["reason"], "invite", "ohne Code")
	assert_eq(_register(OTHER, "Igel", "geheim", "falsch22")["reason"], "invite", "falscher Code")
	assert_false(_save.accounts.has_name("Igel"))
	assert_true(_register(OTHER, "Igel", "geheim", access.shown_code())["ok"])
	access.renew()
	_hello(GUEST)
	assert_true(_sign_in(GUEST, "Dachs", "geheim")["ok"], "wer ein Konto hat, braucht nie mehr einen Code")
	assert_true(FileAccess.file_exists(ROOT + "/" + ServerAccess.FILE), "der Code übersteht einen Neustart")


func test_device_stays_signed_in_until_it_signs_out() -> void:
	_register(GUEST, "Dachs", "geheim", "", "pc")
	_hello(GUEST)  # Programm neu gestartet
	var resume: Dictionary = {"do": "resume", "sealed": _seal(GUEST, "", "pc")}
	assert_eq(_ask(GUEST, resume)["name"], "Dachs")
	assert_true(_ask(GUEST, {"do": "sign_out", "sealed": _seal(GUEST, "", "pc")})["ok"])
	assert_false(_ask(GUEST, {"do": "enter"})["ok"])
	_hello(GUEST)
	assert_eq(_ask(GUEST, {"do": "resume", "sealed": _seal(GUEST, "", "pc")})["reason"], "unknown_device")


func test_recorded_messages_are_useless() -> void:
	_register(GUEST, "Dachs", "geheim", "", "pc")
	var recorded: PackedByteArray = _seal(GUEST, "", "pc")
	_hello(OTHER)
	assert_eq(_ask(OTHER, {"do": "resume", "sealed": recorded})["reason"], "unknown_device", "das Prüfwort gehört zu einer anderen Verbindung")
	for nonsense: Variant in [null, 7, "text", PackedByteArray([1, 2, 3])]:
		assert_eq(_ask(OTHER, {"do": "resume", "sealed": nonsense})["reason"], "unknown_device")
		assert_false(_ask(OTHER, {"do": "register", "name": "Hase", "sealed": nonsense})["ok"])
		assert_false(_ask(OTHER, {"do": nonsense}).get("ok", false))


func test_new_password_signs_out_all_other_devices() -> void:
	_register(GUEST, "Dachs", "geheim", "", "pc")
	var wrong: PackedByteArray = ServerIdentity.seal(_save.get_identity().public_key(),
		_challenges[GUEST] + "falsch".sha256_buffer() + "neu".sha256_buffer() + _key("pc2"))
	assert_eq(_ask(GUEST, {"do": "password", "sealed": wrong})["reason"], "wrong")
	var right: PackedByteArray = ServerIdentity.seal(_save.get_identity().public_key(),
		_challenges[GUEST] + "geheim".sha256_buffer() + "neu".sha256_buffer() + _key("pc2"))
	assert_true(_ask(GUEST, {"do": "password", "sealed": right})["ok"])
	assert_false(_ask(OTHER, {"do": "resume", "sealed": _seal(OTHER, "", "pc")})["ok"])
	assert_true(_ask(OTHER, {"do": "resume", "sealed": _seal(OTHER, "", "pc2")})["ok"])


func test_look_belongs_to_the_account() -> void:
	var answer: Dictionary = _register(GUEST, "Dachs")
	assert_eq(answer["state"], {}, "noch nichts: Das Spiel lässt zuerst die Figur gestalten")
	answer = _ask(GUEST, {"do": "look", "look": {"hair": "bob", "uniform": "rover", "garments": {"oberteil": "ruestung"}}})
	var person := PlayerState.new(0, GameData.rules.backpack_slots)
	person.load_from_dict(answer["state"])
	assert_eq(person.look.hair, "bob")
	assert_eq(person.worn_look().uniform, "wolf", "alle beginnen in der Wolfstufe")
	assert_true(_enter(GUEST))
	assert_eq(Server.get_state(GUEST).look.hair, "bob")
	var figure := _sync.get_avatar(GUEST).get_node("Visual") as PlayerVisual
	assert_eq([figure.look.hair, figure.look.uniform], ["bob", "wolf"])
	var arrival := get_tree().get_first_node_in_group(GameWorld.ARRIVAL_GROUP) as Node3D
	assert_lt(Server.get_player_node(GUEST).global_position.distance_to(arrival.global_position), 4.0, "beginnt trotzdem am Bahnhof")
	assert_lt(Server.get_state(GUEST).explored.to_dict().size(), 3, "und mit leerer Karte")
	assert_gt(Server.get_state(GUEST).quest_log.to_dict().size(), 0)

	# Während man am PC spielt, am Handy die Frisur ändern: Das gilt sofort in der Welt.
	_sign_in(OTHER, "Dachs", "geheim")
	_ask(OTHER, {"do": "look", "look": {"hair": "dutt"}})
	assert_eq(Server.get_state(GUEST).look.hair, "dutt")


## Spielstände von vor E-175 hängen an einem Gerät und haben keinen Namen.
func test_older_account_keeps_everything_and_gets_a_name() -> void:
	_save.accounts.add_device(_key("pc").hex_encode(), "konto_alt")
	assert_true(_sync.server_add_player(GUEST, "Dachs", "konto_alt"))
	Server.get_state(GUEST).inventory.add("holz", 4)
	_sync.server_remove_player(GUEST)
	_save.open_access([])
	var answer: Dictionary = _ask(GUEST, {"do": "resume", "sealed": _seal(GUEST, "", "pc")})
	assert_eq([answer["ok"], answer["name"]], [true, ""])
	assert_eq(_ask(GUEST, {"do": "enter"})["reason"], "name", "zuerst Name und Passwort")
	assert_true(_register(GUEST, "Dachs", "geheim", "", "pc")["ok"], "dafür braucht es keinen Einladungscode")
	assert_true(_enter(GUEST))
	assert_eq(Server.get_state(GUEST).inventory.count("holz"), 4)


func test_full_server() -> void:
	_register(GUEST, "Dachs")
	for i: int in Network.config.max_clients:
		_desk._guests[200 + i] = {"account_id": "konto_%d" % i, "state": LoginDesk.State.INSIDE}
	assert_eq(_ask(GUEST, {"do": "enter"})["reason"], "full")
	_desk._guests[200]["account_id"] = _desk._guests[GUEST]["account_id"]
	assert_true(_ask(GUEST, {"do": "enter"})["ok"], "das eigene andere Gerät macht Platz")


## Beim Laden darf ein Programm lange stillstehen. Erst seine erste Position beendet das, und zwar einmal.
func test_loading_ends_with_the_first_position() -> void:
	_register(GUEST, "Dachs")
	assert_false(_desk.finish_loading(GUEST), "steht noch am Schalter")
	assert_true(_enter(GUEST))
	assert_true(_desk.finish_loading(GUEST))
	assert_false(_desk.finish_loading(GUEST), "danach ändert sich nichts mehr")
	assert_false(_desk.finish_loading(99), "wer nie da war, zählt nicht")


func test_accounts_survive_a_restart() -> void:
	_register(GUEST, "Dachs", "geheim", "", "pc")
	var saved: String = FileAccess.get_file_as_string(ROOT + "/accounts.json")
	assert_false(_key("pc").hex_encode() in saved, "der Server speichert nur den Abdruck")
	assert_false("geheim".sha256_text() in saved)
	var book := AccountBook.new()
	book.load_from_dict(JSON.parse_string(saved))
	assert_eq(book.find_login("Dachs", "geheim".sha256_buffer()), _save.accounts.account_of("Dachs"))


func test_operator_can_reset_a_password() -> void:
	_register(GUEST, "Dachs", "geheim", "", "pc")
	assert_eq(SaveCommands.run(["--reset-password=Dachs"]), 1, "nicht, solange der Server läuft")
	_save.simulate_crash()  # das Konto steht auch noch im Journal
	SaveStore.new(ROOT).clear_running()
	assert_eq(SaveCommands.run(["--list-accounts"]), 0)
	assert_eq(SaveCommands.run(["--reset-password=Hase"]), 1)
	assert_eq(SaveCommands.run(["--reset-password=dachs"]), 0)
	var book: AccountBook = SaveCommands._read_accounts(SaveStore.new(ROOT))
	assert_true(book.has_name("Dachs"))
	assert_eq(book.find_login("Dachs", "geheim".sha256_buffer()), "", "das alte Passwort gilt nicht mehr")
	assert_eq(book.find_device(_key("pc").hex_encode()), "")
