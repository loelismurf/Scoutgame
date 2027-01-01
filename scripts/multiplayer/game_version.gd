# Passen zwei Programme zusammen? Vergleicht Spielversion und Stand des Spiels beim Beitreten.
#
# Version: application/config/version in project.godot – von Hand erhöhen, wenn es etwas Neues zum Verteilen gibt.
# Stand (content): Prüfsumme über die Netzwerk-Funktionen und die Kennungen der Spieldaten. Sie ändert sich von selbst, wenn
# jemand eine Netzwerk-Funktion, einen Gegenstand oder eine Aufgabe hinzufügt. So fällt auch auf, wenn zwei Leute dieselbe
# Version haben, aber nur einer davon den neusten Stand geholt hat. Reine Zahlen (Preise, Tempo) zählen nicht: Es gilt
# ohnehin, was der Server sagt.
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

static var _own: Dictionary = {}
## Nur für Tests: tut so, als wäre dieses Programm eine andere Version.
static var version_override: String = ""


## Angaben dieses Programms: {version, content}.
static func own() -> Dictionary:
	if _own.is_empty():
		_own = {"version": String(ProjectSettings.get_setting("application/config/version", "?")), "content": _fingerprint()}
	if not version_override.is_empty():
		return {"version": version_override, "content": _own["content"]}
	return _own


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


## "" = passt zusammen, sonst eine Meldung für den, der beitreten will. server leer = der Server hat nichts gemeldet.
static func problem(server: Dictionary) -> String:
	if server.is_empty():
		return TranslationServer.translate("Der Server meldet keine Spielversion. Wahrscheinlich läuft dort eine ältere Fassung des Spiels.")
	var mine: Dictionary = own()
	var order: int = _compare(mine["version"], server["version"])
	if order < 0:
		return TranslationServer.translate("Der Server läuft mit Version %s, du hast %s. Bring dein Spiel auf den neusten Stand.") \
			% [_shown(server["version"]), mine["version"]]
	if order > 0:
		return TranslationServer.translate("Der Server läuft noch mit Version %s, du hast schon %s. Der Server braucht den neusten Stand.") \
			% [_shown(server["version"]), mine["version"]]
	if server["content"] != mine["content"]:
		return TranslationServer.translate("Ihr habt beide Version %s, aber nicht denselben Stand des Spiels. Holt beide den neusten Stand.") \
			% mine["version"]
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
	var parts: PackedStringArray = []
	for path: String in NETWORK_SCRIPTS:
		var script := load(path) as Script
		var functions: Dictionary = script.get_rpc_config()
		for method: Dictionary in script.get_script_method_list():
			if functions.has(StringName(method["name"])):
				var types: Array = (method["args"] as Array).map(func(argument: Dictionary) -> int: return argument["type"])
				parts.append("%s:%s%s" % [path, method["name"], types])
	for entry: Resource in GameData.get_all_items() + GameData.get_all_recipes() + GameData.get_all_buildings() \
			+ GameData.get_all_npcs() + GameData.get_all_gather_sources() + GameData.homes.all_elements():
		parts.append("%s:%s" % [entry.get_script().get_global_name(), entry.get("id")])
	for quest: QuestData in GameData.get_all_quests():
		# Lagermissionen und erfundene Aufgaben entstehen erst beim Spielen.
		if quest.category != "camp" and not quest.generated:
			parts.append("quest:%s:%d" % [quest.id, quest.objectives.size()])
	parts.append(land_print(load(WORLD)))
	parts.sort()
	return "\n".join(parts).sha256_text().left(16)


## Prüfsumme über alles, was jeder Rechner in der Landschaft nach seinen eigenen Dateien rechnet.
static func land_print(world: WorldData) -> String:
	var values: Array = [LandValues.read(world, [&"wildland"]), LandBook.values_outside(world.wildland) if world.wildland != null else {}]
	return "land:" + JSON.stringify(values).sha256_text()
