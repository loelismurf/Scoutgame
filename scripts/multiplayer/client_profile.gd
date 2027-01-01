# Was dieses Gerät sich merkt: Name und Aussehen für das Sologame, ob man das gedruckte Rondo besitzt, die Liste der Server und
# pro Server den Zugangsschlüssel dieses Geräts, wenn man angemeldet bleibt («server_keys»: Kennung des Servers → Schlüssel;
# ältere Einträge: Adresse → Schlüssel). Auf einem Server gehören Name und Aussehen zum Konto dort (LoginDesk).
# Keine E-Mail, kein Passwort, kein echter Name. Datei: user://profile.json
class_name ClientProfile
extends RefCounted

const PATH: String = "user://profile.json"

## Für Tests: andere Datei (leer = Standard), damit das echte Profil unberührt bleibt.
static var path_override: String = ""


static func load_profile() -> Dictionary:
	return SaveStore.new(_path().get_base_dir()).read_json(_path().get_file())


static func get_player_name() -> String:
	return String(load_profile().get("name", ""))


static func set_player_name(player_name: String) -> void:
	var profile: Dictionary = load_profile()
	profile["name"] = player_name
	_write(profile)


## Figur für das Sologame, wie das Startmenü sie hat gestalten lassen (geprüft; ohne Eintrag das Standard-Aussehen). Der Spielstand
## übernimmt sie beim ersten Start (Client.wearable_look), danach steht sie dort. Auf einem Server gehört sie zum Konto.
static func get_look() -> CharacterLook:
	var saved: Variant = load_profile().get("look")
	return CharacterLook.from_dict(saved if saved is Dictionary else {})


## Wort für die Pfadikrawatte (TieWords.WORDS), leer = noch nicht gewählt.
static func get_tie_word() -> String:
	return String(load_profile().get("tie_word", ""))


static func set_tie_word(word: String) -> void:
	var profile: Dictionary = load_profile()
	profile["tie_word"] = word
	_write(profile)


## Hat diese Person ihre Figur schon einmal gestaltet? Sonst zeigt das Startmenü den CharacterCreator.
static func has_look() -> bool:
	return load_profile().get("look") is Dictionary


static func set_look(look: CharacterLook) -> void:
	var profile: Dictionary = load_profile()
	profile["look"] = look.to_dict()
	profile["look"].erase("step_badge")  # verdient, nicht gewählt
	_write(profile)


## Hat diese Person schon gesagt, ob sie das Liederbuch «Rondo» als gedrucktes Buch besitzt (E-161)?
static func has_rondo_answer() -> bool:
	return load_profile().get("owns_rondo") is bool


## Gehört dieser Person das gedruckte Rondo? Ohne Antwort: nein.
static func owns_rondo() -> bool:
	return has_rondo_answer() and bool(load_profile()["owns_rondo"])


static func set_owns_rondo(owns_book: bool) -> void:
	var profile: Dictionary = load_profile()
	profile["owns_rondo"] = owns_book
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


## Zugangsschlüssel für einen Server. Die Adresse zählt nur, wenn es zur Kennung noch keinen Eintrag gibt
## (Profile von früher).
static func get_access_key(server_id: String, address: String) -> String:
	var keys: Dictionary = load_profile().get("server_keys", {})
	if not server_id.is_empty() and keys.has(server_id):
		return String(keys[server_id])
	return String(keys.get(address, ""))


static func set_access_key(server_id: String, address: String, key: String) -> void:
	var profile: Dictionary = load_profile()
	var keys: Dictionary = profile.get("server_keys", {})
	keys[server_id if not server_id.is_empty() else address] = key
	# Alter Eintrag ist übernommen. Ein ANDERER Schlüssel unter dieser Adresse gehört zu einem anderen Server und bleibt.
	if not server_id.is_empty() and keys.get(address, "") == key:
		keys.erase(address)
	profile["server_keys"] = keys
	_write(profile)


## Dieses Gerät meldet sich dort nicht mehr von selbst an.
static func forget_access_key(server_id: String, address: String) -> void:
	var profile: Dictionary = load_profile()
	var keys: Dictionary = profile.get("server_keys", {})
	var key: String = get_access_key(server_id, address)
	for entry: String in [server_id, address]:
		if keys.get(entry, "") == key:
			keys.erase(entry)
	profile["server_keys"] = keys
	_write(profile)


## Gemerkte Server, der zuletzt benutzte zuerst: {"label", "address", "port", "id", "player"}. id und player stehen erst nach dem
## ersten Anmelden da.
static func get_servers() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Variant in load_profile().get("servers", []):
		if entry is Dictionary and entry.get("address") is String and not String(entry["address"]).is_empty():
			result.append({"label": str(entry.get("label", "")), "address": entry["address"], "port": int(entry.get("port", 0)),
				"id": str(entry.get("id", "")), "player": str(entry.get("player", ""))})
	return result


static func set_servers(servers: Array[Dictionary]) -> void:
	var profile: Dictionary = load_profile()
	profile["servers"] = servers
	_write(profile)


static func _write(profile: Dictionary) -> void:
	# Sicher schreiben: Im Profil stehen die Zugangsschlüssel. Ohne sie findet kein Server den Spielstand wieder.
	SaveStore.new(_path().get_base_dir()).write_json(_path().get_file(), profile)


## Für Tests: Profil samt Sicherheitskopie löschen.
static func delete() -> void:
	for suffix: String in ["", SaveStore.TMP_SUFFIX, SaveStore.PREVIOUS_SUFFIX]:
		if FileAccess.file_exists(_path() + suffix):
			DirAccess.remove_absolute(_path() + suffix)


static func _path() -> String:
	return path_override if not path_override.is_empty() else PATH
