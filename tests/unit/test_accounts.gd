# Kontenbuch des Servers, Bremse gegen Durchprobieren und Namensregeln (AccountBook, LoginLimiter, NameFilter).
extends GutTest

var _book: AccountBook
var _changes: Array[Dictionary] = []


func before_each() -> void:
	_book = AccountBook.new()
	_changes.clear()
	_book.changed.connect(func(entry: Dictionary) -> void: _changes.append(entry.duplicate(true)))


# So gross wie ein echter abgeleiteter Wert, nur schneller.
func _secret(word: String) -> PackedByteArray:
	return word.sha256_buffer()


func test_login_needs_name_and_password() -> void:
	var dachs: String = _book.add_login(" Dachs ", _secret("eins"))
	assert_ne(dachs, "")
	assert_eq(_book.find_login("dachs", _secret("eins")), dachs, "Gross- und Kleinschreibung ist egal")
	assert_eq(_book.find_login("Dachs", _secret("zwei")), "", "falsches Passwort")
	assert_eq(_book.find_login("Igel", _secret("eins")), "", "unbekannter Name")
	assert_eq(_book.find_login("Dachs", PackedByteArray()), "", "ohne Passwort")
	assert_eq(_book.name_of(dachs), "Dachs")
	assert_eq(_book.add_login("DACHS", _secret("drei")), "", "den Namen gibt es schon")
	assert_eq(_book.add_login("Igel", _secret("drei"), dachs), "", "ein Konto hat nur einen Namen")
	assert_eq(_changes.size(), 1)


func test_same_password_looks_different_for_everyone() -> void:
	_book.add_login("Dachs", _secret("eins"))
	_book.add_login("Igel", _secret("eins"))
	var logins: Dictionary = _book.to_dict()["logins"]
	assert_ne(logins["dachs"]["hash"], logins["igel"]["hash"])
	assert_false(_secret("eins").hex_encode() in JSON.stringify(_book.to_dict()), "gespeichert wird nur ein Abdruck")


func test_every_device_has_its_own_key() -> void:
	var dachs: String = _book.add_login("Dachs", _secret("eins"))
	var igel: String = _book.add_login("Igel", _secret("eins"))
	_book.add_device("pc", dachs)
	_book.add_device("handy", dachs)
	_book.add_device("igel", igel)
	assert_eq([_book.find_device("pc"), _book.find_device("handy"), _book.find_device("igel")], [dachs, dachs, igel])
	assert_eq(_book.find_device(""), "")
	assert_false("handy" in JSON.stringify(_book.to_dict()), "auch davon steht nur der Abdruck da")
	_book.remove_device("pc")
	assert_eq([_book.find_device("pc"), _book.find_device("handy")], ["", dachs])
	assert_true(_book.change_secret(dachs, _secret("neu")))
	assert_eq(_book.find_device("handy"), "", "neues Passwort: alle Geräte abgemeldet")
	assert_eq(_book.find_device("igel"), igel)
	assert_eq(_book.find_login("Dachs", _secret("eins")), "")
	assert_eq(_book.find_login("Dachs", _secret("neu")), dachs)


func test_only_the_newest_devices_stay() -> void:
	var dachs: String = _book.add_login("Dachs", _secret("eins"))
	for i: int in AccountBook.MAX_DEVICES + 3:
		_book.add_device("gerät %d" % i, dachs)
	assert_eq(_book.to_dict()["accounts"].size(), AccountBook.MAX_DEVICES)
	assert_eq(_book.find_device("gerät %d" % (AccountBook.MAX_DEVICES + 2)), dachs)


## Aus dem Journal entsteht genau dasselbe Buch, auch was gelöscht wurde.
func test_journal_rebuilds_the_book() -> void:
	var dachs: String = _book.add_login("Dachs", _secret("eins"))
	_book.add_device("pc", dachs)
	_book.add_device("handy", dachs)
	_book.remove_device("pc")
	_book.change_secret(dachs, _secret("neu"))
	_book.add_device("handy2", dachs)
	var copy := AccountBook.new()
	for entry: Dictionary in _changes:
		assert_true(copy.apply(JSON.parse_string(JSON.stringify(entry))))
	assert_eq(copy.to_dict(), _book.to_dict())
	assert_false(copy.apply({"players": {}}), "andere Buchungen gehen es nichts an")


## Konten von vor E-175: ein Gerät, kein Name.
func test_older_accounts_get_their_name_later() -> void:
	_book.load_from_dict({"accounts": {"altes gerät".sha256_text(): {"account_id": "konto_1", "created": "2026-12-01T10:00:00"}}})
	assert_eq(_book.find_device("altes gerät"), "konto_1")
	assert_eq(_book.name_of("konto_1"), "")
	assert_eq(_book.add_login("Dachs", _secret("eins"), "konto_1"), "konto_1", "derselbe Spielstand")
	assert_eq(_book.find_login("Dachs", _secret("eins")), "konto_1")


## Vergleichswert aus Python: hashlib.pbkdf2_hmac("sha256", Passwort, b"scoutgame-login:server_a:dachs", 200000)
func test_derived_secret_follows_the_standard() -> void:
	var secret: PackedByteArray = AccountBook.derive("Füchse mögen Käse", "server_a", "Dachs")
	assert_eq(secret.hex_encode(), "9fd80917c25a5c96f475f6ab13cf97d77e1955ff3c404bca990e457403317765")
	assert_eq(AccountBook.derive("", "server_a", "Dachs").size(), 0)


func test_limiter_slows_down_guessing() -> void:
	var config := NetworkConfig.new()
	config.failed_logins_per_name = 3
	config.failed_logins_per_address = 5
	config.login_pause_seconds = 60.0
	var limiter := LoginLimiter.new(config)
	for i: int in 3:
		assert_true(limiter.may_try("1.2.3.4", "dachs", i))
		limiter.add_failure("1.2.3.4", "dachs", i)
	assert_false(limiter.may_try("1.2.3.4", "dachs", 3.0))
	assert_true(limiter.may_try("1.2.3.4", "igel", 3.0), "ein anderer Name im selben WLAN geht noch")
	assert_true(limiter.may_try("5.6.7.8", "dachs", 3.0), "die echte Person ist nicht ausgesperrt")
	limiter.add_failure("1.2.3.4", "igel", 4.0)
	limiter.add_failure("1.2.3.4", "fuchs", 5.0)
	assert_false(limiter.may_try("1.2.3.4", "hase", 6.0), "viele Namen durchprobieren hilft auch nicht")
	assert_true(limiter.may_try("1.2.3.4", "dachs", 66.0), "nach der Pause wieder")


func test_names_are_explained() -> void:
	for good: String in ["Fuchs", "Flinke Öhrli", "Igel_7", "A-Z"]:
		assert_eq(NameFilter.problem(good), "", good)
	for bad: String in ["", "ab", "   a   ", "viel zu langer Name", "0791234567", "a@b.ch", "Zwei  Lücken"]:
		assert_ne(NameFilter.problem(bad), "", bad)


func test_servers_are_remembered() -> void:
	ClientProfile.path_override = "user://profile_server_list_test.json"
	ClientProfile.delete()
	assert_eq(ClientProfile.get_servers().size(), 0)
	var list: Array[Dictionary] = [{"label": "Abteilung", "address": "10.0.0.5", "port": 24680, "id": "a", "player": "Dachs"}]
	ClientProfile.set_servers(list)
	assert_eq(ClientProfile.get_servers(), list)
	ClientProfile.set_access_key("a", "10.0.0.5:24680", "schlüssel")
	ClientProfile.forget_access_key("a", "10.0.0.5:24680")
	assert_eq(ClientProfile.get_access_key("a", "10.0.0.5:24680"), "")
	ClientProfile.delete()
	ClientProfile.path_override = ""
