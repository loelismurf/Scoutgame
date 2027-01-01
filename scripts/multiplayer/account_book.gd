# Kontenbuch eines Servers: wer hier einen Spielstand hat und womit man sich anmeldet. Datei accounts.json (SaveSession schreibt sie).
#
#   logins    Name → Konto. Name und Passwort gelten nur auf diesem Server; es gibt keinen zentralen Dienst.
#   devices   Geräte, die angemeldet bleiben. Jedes hat seinen eigenen Zugangsschlüssel, so spielt man am PC und am Handy
#             mit derselben Figur weiter. Konten von vor E-175 haben nur ein Gerät und noch keinen Namen.
#
# Was geheim ist, kennt der Server nicht: Das Spiel schickt statt des Passworts einen daraus berechneten Wert (derive), und
# gespeichert wird davon nur ein gesalzener Abdruck. Vom Zugangsschlüssel steht ebenfalls nur der Abdruck in der Datei.
class_name AccountBook
extends RefCounted

## So oft wird beim Ableiten gerechnet (PBKDF2). Das macht das Ausprobieren von Passwörtern langsam, am PC dauert es etwa 0,4 s.
## Nie ändern: Kein bisheriges Passwort würde mehr stimmen.
const ROUNDS: int = 200_000
const SECRET_BYTES: int = 32
const DEVICE_KEY_BYTES: int = 16
const SALT_BYTES: int = 16
## Mehr Geräte pro Person merkt sich der Server nicht, das älteste fällt weg.
const MAX_DEVICES: int = 10

## Etwas hat sich geändert: {"accounts": {…}, "logins": {…}}, null = gelöscht (fürs Journal).
signal changed(entry: Dictionary)

# SHA-256(Zugangsschlüssel) → {"account_id", "created"}
var _devices: Dictionary = {}
# Name in Kleinbuchstaben → {"account_id", "name", "salt", "hash", "created"}
var _logins: Dictionary = {}


func load_from_dict(data: Dictionary) -> void:
	_devices = data.get("accounts", {})
	_logins = data.get("logins", {})


func to_dict() -> Dictionary:
	return {"accounts": _devices, "logins": _logins}


## Eine Buchung aus dem Journal anwenden. Gibt true zurück, wenn sie Konten betrifft.
func apply(entry: Dictionary) -> bool:
	_merge(_devices, entry.get("accounts", {}))
	_merge(_logins, entry.get("logins", {}))
	return entry.has("accounts") or entry.has("logins")


static func _merge(target: Dictionary, changes: Dictionary) -> void:
	for key: String in changes:
		if changes[key] == null:
			target.erase(key)
		else:
			target[key] = changes[key]


# --------------------------------------------------------------------------------------------
# Name und Passwort
# --------------------------------------------------------------------------------------------

## Gross- und Kleinschreibung ist beim Namen egal: «Dachs» und «dachs» sind dieselbe Person.
static func key_of(player_name: String) -> String:
	return player_name.strip_edges().to_lower()


func has_name(player_name: String) -> bool:
	return _logins.has(key_of(player_name))


## Konto mit diesem Namen, "" = gibt es nicht.
func account_of(player_name: String) -> String:
	return String(_logins.get(key_of(player_name), {}).get("account_id", ""))


## Name eines Kontos, "" = es hat noch keinen (Konten von vor E-175).
func name_of(account_id: String) -> String:
	return String(_login_of(account_id).get("name", ""))


## Alle Namen, alphabetisch (für die Betreiber: --list-accounts).
func get_names() -> Array[String]:
	var names: Array[String] = []
	for login: Dictionary in _logins.values():
		names.append(String(login["name"]))
	names.sort()
	return names


## Neuer Name mit Passwort. account_id leer = neues Konto. Gibt die Kennung des Kontos zurück, "" = der Name ist vergeben.
func add_login(player_name: String, secret: PackedByteArray, account_id: String = "") -> String:
	if has_name(player_name) or secret.size() != SECRET_BYTES or not name_of(account_id).is_empty():
		return ""
	var login: Dictionary = {"account_id": account_id if not account_id.is_empty() else Uuid.v4(), "name": player_name.strip_edges(),
		"created": Time.get_datetime_string_from_system(true)}
	_set_secret(login, secret)
	_logins[key_of(player_name)] = login
	changed.emit({"logins": {key_of(player_name): login}})
	return login["account_id"]


## Konto zu Name und Passwort, "" = eines von beiden stimmt nicht. Was von beidem, verrät der Server nicht.
func find_login(player_name: String, secret: PackedByteArray) -> String:
	var login: Dictionary = _logins.get(key_of(player_name), {})
	if login.is_empty() or secret.size() != SECRET_BYTES:
		return ""
	var expected: PackedByteArray = String(login["hash"]).hex_decode()
	var is_right: bool = Crypto.new().constant_time_compare(expected, _print_of(String(login["salt"]), secret))
	return String(login["account_id"]) if is_right else ""


## Neues Passwort. Alle Geräte müssen sich danach neu anmelden.
func change_secret(account_id: String, secret: PackedByteArray) -> bool:
	var login: Dictionary = _login_of(account_id)
	if login.is_empty() or secret.size() != SECRET_BYTES:
		return false
	_set_secret(login, secret)
	var entry: Dictionary = {"logins": {key_of(login["name"]): login}, "accounts": {}}
	for device: String in _devices.keys():
		if _devices[device]["account_id"] == account_id:
			_devices.erase(device)
			entry["accounts"][device] = null
	changed.emit(entry)
	return true


func _login_of(account_id: String) -> Dictionary:
	for login: Dictionary in _logins.values():
		if login["account_id"] == account_id:
			return login
	return {}


static func _set_secret(login: Dictionary, secret: PackedByteArray) -> void:
	login["salt"] = Crypto.new().generate_random_bytes(SALT_BYTES).hex_encode()
	login["hash"] = _print_of(login["salt"], secret).hex_encode()


static func _print_of(salt: String, secret: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(salt.hex_decode() + secret)
	return context.finish()


# --------------------------------------------------------------------------------------------
# Geräte, die angemeldet bleiben
# --------------------------------------------------------------------------------------------

static func new_device_key() -> String:
	return Crypto.new().generate_random_bytes(DEVICE_KEY_BYTES).hex_encode()


## Konto zu einem Zugangsschlüssel, "" = unbekannt.
func find_device(device_key: String) -> String:
	return String(_devices.get(device_key.sha256_text(), {}).get("account_id", "")) if not device_key.is_empty() else ""


func add_device(device_key: String, account_id: String) -> void:
	var entry: Dictionary = {}
	var own: Array = _devices.keys().filter(func(device: String) -> bool: return _devices[device]["account_id"] == account_id)
	own.sort_custom(func(a: String, b: String) -> bool: return _devices[a]["created"] < _devices[b]["created"])
	while own.size() >= MAX_DEVICES:
		entry[own[0]] = null
		_devices.erase(own.pop_front())
	entry[device_key.sha256_text()] = {"account_id": account_id, "created": Time.get_datetime_string_from_system(true)}
	_devices[device_key.sha256_text()] = entry[device_key.sha256_text()]
	changed.emit({"accounts": entry})


func remove_device(device_key: String) -> void:
	if _devices.erase(device_key.sha256_text()):
		changed.emit({"accounts": {device_key.sha256_text(): null}})


# --------------------------------------------------------------------------------------------
# Im Spiel der Person
# --------------------------------------------------------------------------------------------

## Berechnet aus dem Passwort den Wert, den der Server prüft (PBKDF2 mit HMAC-SHA-256). Dauert absichtlich lange, darum in einem
## eigenen Thread aufrufen. Der Wert hängt am Server und am Namen: Auf einem anderen Server nützt er niemandem etwas.
static func derive(password: String, server_id: String, player_name: String) -> PackedByteArray:
	var secret: PackedByteArray = password.to_utf8_buffer()
	if secret.is_empty():
		return PackedByteArray()
	var context := HMACContext.new()
	context.start(HashingContext.HASH_SHA256, secret)
	context.update(("scoutgame-login:%s:%s" % [server_id, key_of(player_name)]).to_utf8_buffer() + PackedByteArray([0, 0, 0, 1]))
	var step: PackedByteArray = context.finish()
	# Die 32 Bytes als vier Zahlen: So geht das Verknüpfen in GDScript schnell genug.
	var sums: Array[int] = [step.decode_s64(0), step.decode_s64(8), step.decode_s64(16), step.decode_s64(24)]
	for i: int in ROUNDS - 1:
		context.start(HashingContext.HASH_SHA256, secret)
		context.update(step)
		step = context.finish()
		sums[0] ^= step.decode_s64(0)
		sums[1] ^= step.decode_s64(8)
		sums[2] ^= step.decode_s64(16)
		sums[3] ^= step.decode_s64(24)
	var result := PackedByteArray()
	result.resize(SECRET_BYTES)
	for i: int in sums.size():
		result.encode_s64(i * 8, sums[i])
	return result
