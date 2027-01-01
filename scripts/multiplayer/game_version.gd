# Passen zwei Programme zusammen? Vergleicht Spielversion und Stand des Spiels beim Beitreten.
#
# Version: application/config/version in project.godot – von Hand erhöhen, wenn es etwas Neues zum Verteilen gibt.
# Stand (content): Prüfsumme über die Netzwerk-Funktionen und die Kennungen der Spieldaten. Sie ändert sich von selbst, wenn
# jemand eine Netzwerk-Funktion, einen Gegenstand oder eine Aufgabe hinzufügt. So fällt auch auf, wenn zwei Leute dieselbe
# Version haben, aber nur einer davon den neusten Stand geholt hat. Reine Zahlen (Preise, Tempo) zählen nicht: Es gilt
# ohnehin, was der Server sagt.
#
# Ist der Stand verschieden, fragt der Client nach den Einzelheiten (details) und entscheidet:
#   Kennt mein Spiel alles, was der Server kennt?  → mitspielen. So kommt ein neueres Spiel auf einen älteren Server.
#   Kennt der Server etwas, das mir fehlt?         → Meldung, wer den neusten Stand braucht.
#   Andere Netzwerk-Funktionen oder anderer Boden? → ebenso, denn dann verstehen sich die Programme nicht oder Figuren stehen in der Luft.
#     Godot nummeriert die Funktionen je Skript durch. Ein ganz neues Skript stört den älteren Server darum nicht, eine neue Funktion in
#     einem bestehenden Skript schon. Neue @rpc-Funktionen also wenn möglich in ein eigenes Skript.
# Was genau verschieden ist, schreiben beide Seiten in ihr Protokoll (differences).
# Neue Farben, Kleider, Texte und Preise zählen gar nicht: Damit kommt man in beide Richtungen zusammen.
#
# Anders beim Tannental: Boden, Wege und Bäume rechnet jeder Rechner selbst. Darum zählt dort jeder Wert, sonst stünden Figuren in der
# Luft. Die Werte des offenen Landes zählen nicht, die schickt der Server beim Beitreten mit (LandBook).
class_name GameVersion
extends RefCounted

## Alle Skripte mit @rpc-Funktionen (tests/unit/test_game_version.gd prüft, dass keines fehlt).
const NETWORK_SCRIPTS: Array[String] = [
	"res://scripts/coop/companion_manager.gd", "res://scripts/coop/rope_bridge.gd", "res://scripts/multiplayer/client.gd",
	"res://scripts/multiplayer/player_sync.gd", "res://scripts/multiplayer/world_sync.gd", "res://scripts/pranks/prank_world.gd",
	"res://scripts/story/story_instances.gd",
	"res://scripts/world/world_clock.gd",
]
const WORLD: String = "res://data/world/tannental.tres"
## Länger ist keine echte Versionsangabe.
const MAX_BYTES: int = 512
## Damit fragt der Client nach den Einzelheiten, und so lang darf die Antwort höchstens sein.
const DETAILS_QUESTION: String = "details?"
const MAX_DETAILS_BYTES: int = 262144
## So viele Namen nennt eine Zeile im Protokoll höchstens.
const MAX_LOGGED_NAMES: int = 20

static var _own: Dictionary = {}
static var _own_details: Dictionary = {}
## Nur für Tests: tut so, als wäre dieses Programm ein anderer Stand (gleiche Felder wie own und details).
static var test_own: Dictionary = {}
static var test_details: Dictionary = {}


## Angaben dieses Programms: {version, content}.
static func own() -> Dictionary:
	if not test_own.is_empty():
		return test_own
	if _own.is_empty():
		_own = {"version": String(ProjectSettings.get_setting("application/config/version", "?")), "content": _fingerprint()}
	return _own


## Woraus der Stand besteht: {network, land, functions, ids}. functions sind die Netzwerk-Funktionen (network ihre Prüfsumme), ids die
## Kennungen aller Gegenstände, Aufgaben, Bauten, Figuren …
static func details() -> Dictionary:
	if not test_details.is_empty():
		return test_details
	if _own_details.is_empty():
		var network: PackedStringArray = _network_parts()
		network.sort()
		_own_details = {
			"network": "\n".join(network).sha256_text().left(16), "land": land_print(load(WORLD)),
			"functions": Array(network), "ids": Array(_content_ids()),
		}
	return _own_details


static func to_bytes(info: Dictionary) -> PackedByteArray:
	return JSON.stringify(info).to_utf8_buffer()


## Leer, wenn die Bytes keine Versionsangabe sind.
static func from_bytes(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() > MAX_BYTES:
		return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	var info: Dictionary = json.data
	if not info.get("version") is String or not info.get("content") is String:
		return {}
	return {"version": info["version"], "content": info["content"]}


## Die Antwort auf DETAILS_QUESTION. Leer, wenn die Bytes keine Einzelheiten sind.
static func details_from_bytes(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() > MAX_DETAILS_BYTES:
		return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	var info: Dictionary = json.data
	if not info.get("network") is String or not info.get("land") is String or not info.get("ids") is Array:
		return {}
	# Server vom 1. Januar 2027 nennen ihre Funktionen noch nicht einzeln.
	var functions: Variant = info.get("functions", [])
	if not functions is Array or (functions + info["ids"] as Array).any(func(part: Variant) -> bool: return not part is String):
		return {}
	return {"network": info["network"], "land": info["land"], "functions": functions, "ids": info["ids"]}


## Muss der Client nach den Einzelheiten fragen? Nicht bei gleichem Stand, und nicht, wenn der Server gar nichts gemeldet hat.
static func needs_details(server: Dictionary) -> bool:
	return not server.is_empty() and server["content"] != own()["content"]


## Was der Server kennt und dieses Spiel nicht.
static func unknown_ids(server_details: Dictionary) -> Array[String]:
	return _only_in(server_details.get("ids", []), details()["ids"])


static func _only_in(names: Array, others: Array) -> Array[String]:
	var known: Dictionary = {}
	for other: String in others:
		known[other] = true
	var result: Array[String] = []
	for entry: String in names:
		if not known.has(entry):
			result.append(entry)
	return result


# Verstehen sich die beiden trotz verschiedenem Stand?
static func _fits(server_details: Dictionary) -> bool:
	if server_details.is_empty():
		return false
	return _network_fits(server_details) and server_details["land"] == details()["land"] and unknown_ids(server_details).is_empty()


# In jedem Skript, das der Server kennt, müssen die Funktionen genau gleich sein. Weitere Skripte darf dieses Spiel haben.
static func _network_fits(server_details: Dictionary) -> bool:
	if server_details["network"] == details()["network"]:
		return true
	var theirs: Dictionary[String, Array] = _by_script(server_details["functions"])
	var mine: Dictionary[String, Array] = _by_script(details()["functions"])
	return not theirs.is_empty() and theirs.keys().all(func(path: String) -> bool: return mine.get(path, []) == theirs[path])


# «res://…/client.gd:_receive_state[27]» → {"res://…/client.gd": ["_receive_state[27]", …]}
static func _by_script(functions: Array) -> Dictionary[String, Array]:
	var result: Dictionary[String, Array] = {}
	var sorted: Array = functions.duplicate()
	sorted.sort()
	for function: String in sorted:
		var end: int = function.rfind(":")
		result.get_or_add(function.left(end), []).append(function.substr(end + 1))
	return result


## Worin sich ein anderes Programm von diesem unterscheidet, als Zeilen fürs Protokoll. there sagt, wer das andere ist.
static func differences(other: Dictionary, there: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	var mine: Dictionary = details()
	if other["network"] != mine["network"]:
		if (other["functions"] as Array).is_empty():
			lines.append("Netzwerk-Funktionen: verschieden (%s nennt sie nicht einzeln)" % there)
		_add_names(lines, "Netzwerk-Funktionen", other["functions"], mine["functions"], there)
	if other["land"] != mine["land"]:
		lines.append("Boden, Wege oder Bäume im Tannental: verschieden")
	_add_names(lines, "Spieldaten", other["ids"], mine["ids"], there)
	return lines


static func _add_names(lines: PackedStringArray, what: String, theirs: Array, mine: Array, there: String) -> void:
	if theirs.is_empty():
		return
	for side: Array in [["nur hier", _only_in(mine, theirs)], ["nur %s" % there, _only_in(theirs, mine)]]:
		var names: Array[String] = side[1]
		if names.is_empty():
			continue
		var shown: PackedStringArray = []
		for entry: String in names.slice(0, MAX_LOGGED_NAMES):
			shown.append(_for_log(entry.get_file()))
		var more: String = " … und %d weitere" % (names.size() - MAX_LOGGED_NAMES) if names.size() > MAX_LOGGED_NAMES else ""
		lines.append("%s %s (%d): %s%s" % [what, side[0], names.size(), ", ".join(shown), more])


# Text eines fremden Programms: kurz und ohne Zeilenumbrüche, sonst liessen sich Zeilen im Protokoll fälschen.
static func _for_log(text: String) -> String:
	var result: String = ""
	for character: String in text.left(80):
		result += character if character.is_valid_ascii_identifier() or character in "0123456789:.[], -" else "?"
	return result


## «Version 0.1.0, Stand 1a2b3c4d5e6f7a8b» fürs Protokoll.
static func describe(info: Dictionary) -> String:
	return "Version %s, Stand %s" % [_shown(info["version"]), _for_log(info["content"]).left(16)]


# Wer hat den neueren Stand? -1 = der Server, 1 = dieses Spiel, 0 = unklar. Bei gleicher Nummer zählt, wer mehr kennt.
static func _who_is_newer(server: Dictionary, server_details: Dictionary) -> int:
	var order: int = _compare(own()["version"], server["version"])
	if order != 0 or server_details.is_empty():
		return order
	var theirs: Array = server_details["functions"] + server_details["ids"]
	var mine: Array = details()["ids"] + (details()["functions"] if not (server_details["functions"] as Array).is_empty() else [])
	return int(_only_in(theirs, mine).is_empty()) - int(_only_in(mine, theirs).is_empty())


## "" = passt zusammen, sonst eine Meldung für den, der beitreten will. server leer = der Server hat nichts gemeldet.
## Die Versionsnummer allein ist kein Hindernis, sie sagt nur, wer den neusten Stand braucht.
static func problem(server: Dictionary, server_details: Dictionary = {}) -> String:
	if server.is_empty():
		return TranslationServer.translate("Der Server meldet keine Spielversion. Wahrscheinlich läuft dort eine ältere Fassung des Spiels.")
	var mine: Dictionary = own()
	if server["content"] == mine["content"] or _fits(server_details):
		return ""
	var order: int = _who_is_newer(server, server_details)
	if order != 0 and mine["version"] == server["version"]:
		return (TranslationServer.translate("Ihr habt beide Version %s, aber der Server hat schon einen neueren Stand. Bring dein Spiel auf den neusten Stand.") \
			if order < 0 else TranslationServer.translate("Ihr habt beide Version %s, aber dein Spiel hat schon einen neueren Stand. Der Server braucht ihn auch.")) \
			% mine["version"]
	if order < 0:
		return TranslationServer.translate("Der Server läuft mit Version %s, du hast %s. Bring dein Spiel auf den neusten Stand.") \
			% [_shown(server["version"]), mine["version"]]
	if order > 0:
		return TranslationServer.translate("Der Server läuft noch mit Version %s, du hast schon %s. Der Server braucht den neusten Stand.") \
			% [_shown(server["version"]), mine["version"]]
	return TranslationServer.translate("Ihr habt beide Version %s, aber nicht denselben Stand des Spiels. Holt beide den neusten Stand.") \
		% mine["version"]


## Hinweis nach dem Beitreten, wenn die Programme verschieden sind und trotzdem zusammenpassen. "" = nichts zu sagen.
static func hint(server: Dictionary) -> String:
	if server.is_empty():
		return ""
	var mine: Dictionary = own()
	if _compare(mine["version"], server["version"]) < 0:
		return TranslationServer.translate("Es gibt eine neuere Version des Spiels (%s). Mit deiner kannst du hier trotzdem mitspielen.") \
			% _shown(server["version"])
	if server["content"] != mine["content"]:
		return TranslationServer.translate("Der Server hat einen älteren Stand als dein Spiel. Was bei dir neu ist, gibt es hier noch nicht.")
	return ""


## Dasselbe für das Land, das der Server geschickt hat: "" = hier gibt es alle Modelle, die darin vorkommen.
static func land_problem(land: LandKey) -> String:
	var missing: PackedStringArray = land.book.missing_models() if land.book != null else PackedStringArray()
	if missing.is_empty():
		return ""
	print("GameVersion: Diese Modelle fehlen hier: %s" % ", ".join(missing))
	return TranslationServer.translate("In der Welt dieses Servers gibt es Bäume oder Häuser, die dein Spiel nicht kennt. Bring es auf den neusten Stand.")


# «0.10.0» ist neuer als «0.9.0»: Teil für Teil als Zahl vergleichen.
static func _compare(mine: String, theirs: String) -> int:
	var left: PackedStringArray = mine.split(".")
	var right: PackedStringArray = theirs.split(".")
	for index: int in maxi(left.size(), right.size()):
		var difference: int = (left[index].to_int() if index < left.size() else 0) - (right[index].to_int() if index < right.size() else 0)
		if difference != 0:
			return signi(difference)
	return 0 if mine == theirs else 1


# Der Text kommt von einem fremden Programm: nur kurz und nur übliche Zeichen zeigen.
static func _shown(version: String) -> String:
	var result: String = ""
	for character: String in version.left(16):
		if character in "0123456789.-abcdefghijklmnopqrstuvwxyz":
			result += character
	return result if not result.is_empty() else "?"


static func _fingerprint() -> String:
	var parts: PackedStringArray = _network_parts() + _content_ids()
	parts.append(land_print(load(WORLD)))
	parts.sort()
	return "\n".join(parts).sha256_text().left(16)


# Jede Netzwerk-Funktion mit den Arten ihrer Werte.
static func _network_parts() -> PackedStringArray:
	var parts: PackedStringArray = []
	for path: String in NETWORK_SCRIPTS:
		var script := load(path) as Script
		var functions: Dictionary = script.get_rpc_config()
		for method: Dictionary in script.get_script_method_list():
			if functions.has(StringName(method["name"])):
				var types: Array = (method["args"] as Array).map(func(argument: Dictionary) -> int: return argument["type"])
				parts.append("%s:%s%s" % [path, method["name"], types])
	return parts


# Die Kennungen der Spieldaten, z. B. «ItemData:seil» oder «quest:ankunft:3» (mit der Zahl ihrer Ziele).
static func _content_ids() -> PackedStringArray:
	var parts: PackedStringArray = []
	for entry: Resource in GameData.get_all_items() + GameData.get_all_recipes() + GameData.get_all_buildings() \
			+ GameData.get_all_npcs() + GameData.get_all_gather_sources() + GameData.homes.all_elements():
		parts.append("%s:%s" % [entry.get_script().get_global_name(), entry.get("id")])
	for quest: QuestData in GameData.get_all_quests():
		# Lagermissionen und erfundene Aufgaben entstehen erst beim Spielen.
		if quest.category != "camp" and not quest.generated:
			parts.append("quest:%s:%d" % [quest.id, quest.objectives.size()])
	return parts


## Prüfsumme über alles, was jeder Rechner in der Landschaft nach seinen eigenen Dateien rechnet.
static func land_print(world: WorldData) -> String:
	var values: Array = [LandValues.read(world, [&"wildland"]), LandBook.values_outside(world.wildland) if world.wildland != null else {}]
	return "land:" + JSON.stringify(values).sha256_text()
