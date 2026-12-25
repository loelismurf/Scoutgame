# Was dieser Rechner sich als Spieler merkt (Konzept 9.7 «Accounts in der Alpha»):
# den Spielernamen, das Aussehen der Figur und pro Server den Zugangsschlüssel, den der Server beim ersten
# Beitreten vergibt.
# Keine E-Mail, kein Passwort, kein echter Name. Datei: user://profile.json
class_name ClientProfile
extends RefCounted

const PATH: String = "user://profile.json"

## Für Tests: andere Datei (leer = Standard), damit das echte Profil unberührt bleibt.
static var path_override: String = ""


static func load_profile() -> Dictionary:
	if not FileAccess.file_exists(_path()):
		return {}
	var parsed: Variant = SaveStore.parse_dictionary(FileAccess.get_file_as_string(_path()))
	return parsed if parsed is Dictionary else {}


static func get_player_name() -> String:
	return String(load_profile().get("name", ""))


static func set_player_name(player_name: String) -> void:
	var profile: Dictionary = load_profile()
	profile["name"] = player_name
	_write(profile)


## Aussehen der eigenen Figur (geprüft; ohne Eintrag das Standard-Aussehen).
static func get_look() -> CharacterLook:
	var saved: Variant = load_profile().get("look")
	return CharacterLook.from_dict(saved if saved is Dictionary else {})


static func set_look(look: CharacterLook) -> void:
	var profile: Dictionary = load_profile()
	profile["look"] = look.to_dict()
	_write(profile)


## Gekaufte Kleider, damit das Startmenü sie zeigen kann. Was wirklich gilt, weiss der Server (Wardrobe).
static func get_known_garments() -> Array[String]:
	var result: Array[String] = []
	for garment_id: Variant in load_profile().get("garments", []):
		if garment_id is String:
			result.append(garment_id)
	return result


static func remember_garments(garment_ids: Array[String]) -> void:
	if garment_ids == get_known_garments():
		return
	var profile: Dictionary = load_profile()
	profile["garments"] = garment_ids
	_write(profile)


## Tastenhinweise, die man schon gesehen oder befolgt hat (KeyHints).
static func get_known_hints() -> Array[String]:
	var result: Array[String] = []
	for hint_id: Variant in load_profile().get("known_hints", []):
		if hint_id is String:
			result.append(hint_id)
	return result


static func remember_hint(hint_id: String) -> void:
	var known: Array[String] = get_known_hints()
	if hint_id in known:
		return
	known.append(hint_id)
	var profile: Dictionary = load_profile()
	profile["known_hints"] = known
	_write(profile)


static func get_access_key(server: String) -> String:
	return String(load_profile().get("server_keys", {}).get(server, ""))


static func set_access_key(server: String, key: String) -> void:
	var profile: Dictionary = load_profile()
	var keys: Dictionary = profile.get("server_keys", {})
	keys[server] = key
	profile["server_keys"] = keys
	_write(profile)


static func _write(profile: Dictionary) -> void:
	var file := FileAccess.open(_path(), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(profile, "\t"))


static func _path() -> String:
	return path_override if not path_override.is_empty() else PATH
