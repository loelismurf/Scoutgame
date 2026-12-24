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
