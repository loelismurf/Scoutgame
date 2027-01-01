# Sichere Spielstände auf dem Server: Absturz mit Mitspielern und beschädigte Dateien, mit der echten Hauptszene.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/save_safety"
const GUEST: int = 77

var _main: Node


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()


func after_each() -> void:
	if _main != null:
		_stop()


func after_all() -> void:
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await wait_physics_frames(3)


func _stop() -> void:
	remove_child(_main)
	_main.free()
	_main = null
	Server.reset()


func _crash() -> void:
	await wait_process_frames(2)  # die Buchung wird am Ende des Bildes geschrieben
	_session().simulate_crash()
	_stop()


func _session() -> SaveSession:
	return _main.get_node("SaveSession")


func _join(account_id: String) -> bool:
	return (_main.get_node("PlayerSync") as PlayerSync).server_add_player(GUEST, "Dachs", account_id)


# Ein Konto wie nach «Neues Konto»: mit Namen und einem Gerät, das angemeldet bleibt. Der Zugangsschlüssel ist hier einfach der Name.
func _new_account(player_name: String) -> String:
	var account_id: String = _session().accounts.add_login(player_name, player_name.sha256_buffer())
	_session().accounts.add_device(player_name, account_id)
	return account_id


func _guest_wood() -> int:
	return Server.get_state(GUEST).inventory.count("holz")


func _give_wood(player_id: int, amount: int) -> void:
	Server.get_state(player_id).inventory.add("holz", amount)
	Server.inventory_changed.emit(player_id)
	await wait_process_frames(2)


func _damage(relative: String) -> void:
	var text: String = FileAccess.get_file_as_string(ROOT.path_join(relative))
	var file := FileAccess.open(ROOT.path_join(relative), FileAccess.WRITE)
	file.store_string(text.left(text.length() / 2))
	file.close()


func test_guest_loses_nothing_when_the_server_crashes() -> void:
	await _start()
	var key: String = _new_account("Dachs")
	assert_true(_join(key))
	await _give_wood(GUEST, 7)
	await _crash()

	await _start()  # der Gast ist beim Neustart nicht da
	assert_true(_join(key))
	assert_eq(_guest_wood(), 7, "Holz des Gasts aus dem Journal")


## Alle 60 Sekunden schreibt ein eigener Thread. Was währenddessen passiert, darf nicht mit dem alten Journal im Archiv verschwinden.
func test_saving_in_the_background_loses_nothing() -> void:
	await _start()
	var key: String = _new_account("Dachs")
	_join(key)
	Server.get_state(GUEST).inventory.add("holz", 5)
	Server.inventory_changed.emit(GUEST)
	_session().save_in_background()
	Server.get_state(GUEST).inventory.add("holz", 2)  # während der Thread schreibt
	Server.inventory_changed.emit(GUEST)
	assert_true(_session().finish_saving())
	var saved: Dictionary = SaveStore.new(ROOT).read_json("players/%s.json" % Server.get_state(GUEST).account_id)
	assert_eq(JSON.stringify(saved).count('"holz"'), 1, "der Stand von vorher ist geschrieben")
	await _crash()

	await _start()
	_join(key)
	assert_eq(_guest_wood(), 7, "die späteren zwei stehen im Journal")
	assert_true(_session().finish_saving(), "läuft nichts, ist nichts zu tun")


## Ein Bau ändert sich und verschwindet, während der Thread schreibt: Das Journal läuft danach weiter.
func test_building_that_vanishes_while_saving_does_not_stop_the_journal() -> void:
	await _start()
	var key: String = _new_account("Dachs")
	_join(key)
	var building := Node3D.new()
	building.set_meta(&"object_id", "bau_weg")
	add_child(building)
	_session().save_in_background()
	Server.building_changed.emit(building)
	building.free()
	assert_true(_session().finish_saving())
	await _give_wood(GUEST, 4)
	await _crash()

	await _start()
	_join(key)
	assert_eq(_guest_wood(), 4, "steht im Journal")


## E-172: Eine gelöschte Abteilung kommt weder nach einem Absturz noch nach einem normalen Neustart zurück. Andere bleiben.
func test_deleted_department_stays_deleted() -> void:
	await _start()
	for id: String in ["leer", "bleibt"]:
		Server.departments.restore({"id": id, "name": id, "members": {"gast": {"name": "Dachs", "role": "mitglied"}} if id == "bleibt" else {}})
	assert_true(_session().save_game())
	assert_true(FileAccess.file_exists(ROOT.path_join("departments/leer.json")))
	Server.departments.get_department("leer").empty_since = 1
	Server.departments.tick()
	assert_null(Server.departments.get_department("leer"))
	await _crash()
	assert_true(FileAccess.file_exists(ROOT.path_join("departments/leer.json")), "die Löschung steht erst im Journal")

	await _start()
	assert_null(Server.departments.get_department("leer"), "nach dem Absturz")
	assert_not_null(Server.departments.get_department("bleibt"))
	_stop()
	for suffix: String in ["", SaveStore.PREVIOUS_SUFFIX, SaveStore.TMP_SUFFIX]:
		assert_false(FileAccess.file_exists(ROOT.path_join("departments/leer.json" + suffix)), "Datei weg: " + suffix)

	await _start()
	assert_null(Server.departments.get_department("leer"), "nach dem Neustart")
	assert_not_null(Server.departments.get_department("bleibt"))


## Kommt oder geht jemand, während der Thread schreibt, wartet das Spiel kurz, und beide Stände stimmen.
func test_joining_and_leaving_while_saving() -> void:
	await _start()
	var key: String = _new_account("Dachs")
	_join(key)
	await _give_wood(GUEST, 3)
	_session().save_in_background()
	var other: String = _new_account("Igel")
	_session().save_in_background()
	await _give_wood(GUEST, 1)
	assert_true(_session().save_player(GUEST))
	await _crash()
	await _start()
	assert_eq(_session().accounts.find_device("Igel"), other)
	_join(key)
	assert_eq(_guest_wood(), 4)


func test_damaged_files_are_rebuilt_without_loss() -> void:
	await _start()
	var account: String = _new_account("Dachs")
	_join(account)
	await _give_wood(GUEST, 3)
	await _give_wood(Server.LOCAL_PLAYER_ID, 4)
	assert_true(_session().save_game())
	await _give_wood(GUEST, 2)
	await _give_wood(Server.LOCAL_PLAYER_ID, 1)
	assert_true(_session().save_game(), "die Buchungen liegen jetzt im Archiv")
	var local_id: String = _session().get_local_account_id()
	await _crash()
	for relative: String in ["world.json", "accounts.json", "players/%s.json" % account,
			"players/%s.json" % local_id]:
		_damage(relative)

	await _start()
	assert_eq(_session().get_local_account_id(), local_id)
	assert_eq(Server.get_state(Server.LOCAL_PLAYER_ID).inventory.count("holz"), 5, "ältere Kopie und Archiv zusammen")
	assert_eq(_session().accounts.find_device("Dachs"), account, "Konto ist noch bekannt")
	_join(account)
	assert_eq(_guest_wood(), 5)
	assert_push_error_count(4, "je Datei eine Meldung")


func test_newest_account_survives_a_damaged_account_file() -> void:
	await _start()
	_new_account("Dachs")
	var newest: String = _new_account("Igel")  # steht nicht in der .bak-Kopie
	await _crash()
	_damage("accounts.json")
	await _start()
	assert_eq(_session().accounts.find_device("Igel"), newest)
	assert_eq(_session().accounts.find_login("igel", "Igel".sha256_buffer()), newest)
	assert_push_error("beschädigt")
	_stop()
	await _start()  # die gerettete Datei ist gleich wieder heil geschrieben
	assert_eq(_session().accounts.find_device("Igel"), newest)
	assert_eq(_session().accounts.find_login("igel", "Igel".sha256_buffer()), newest)
	assert_push_error_count(1)


func test_server_keeps_its_identity_even_from_a_damaged_file() -> void:
	await _start()
	assert_false(FileAccess.file_exists(ROOT.path_join(ServerIdentity.FILE)), "allein spielen braucht keinen Ausweis")
	var before: String = _session().get_identity().public_key()
	await _crash()
	_damage(ServerIdentity.FILE)
	await _start()
	assert_eq(_session().get_identity().public_key(), before)
	assert_push_error("beschädigt")


func test_nothing_is_overwritten_when_no_copy_is_left() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	var file := FileAccess.open(ROOT.path_join("world.json"), FileAccess.WRITE)
	file.store_string('{"kaputt')
	file.close()
	await _start()
	assert_push_error("world.json ist beschädigt")
	assert_push_error("es wird nicht gespeichert")
	assert_false(_join(""), "niemand bekommt ein Konto, das nicht gespeichert wird")
	assert_false(_session().save_game())
	_stop()
	assert_eq(FileAccess.get_file_as_string(ROOT.path_join("world.json")), '{"kaputt', "Datei unverändert")


func test_restore_command_refuses_a_running_game() -> void:
	await _start()
	_session().save_game()
	var day: String = Time.get_datetime_string_from_system(true).substr(0, 10)
	assert_eq(SaveCommands.run(["--restore=" + day]), 1, "das Spiel läuft noch")
	_stop()
	assert_eq(SaveCommands.run(["--restore=" + day]), 0)
	assert_eq(SaveCommands.run(["--server"]), SaveCommands.NOTHING)
