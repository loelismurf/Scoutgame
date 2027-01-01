# Testhelfer für tests/network/two_instances.ps1: startet einen Client ohne Startmenü und hängt einen
# «Probe-Spieler» an die Wurzel des Baums (überlebt den Szenenwechsel), der ehrlich sammelt und
# einmal schummelt. Aufruf: … res://tests/network/client_probe.tscn -- --join=127.0.0.1:24690
extends Node

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const STAY_SECONDS: float = 20.0
## So lange steht das Programm mit «--freeze» still. Ohne die Geduld beim Laden trennt der Server nach rund 6 Sekunden.
const FREEZE_MSEC: int = 12000
const PASSWORD: String = "nur für den Netztest"
const RUNNER_SCRIPT: GDScript = preload("res://tests/network/client_probe_runner.gd")


func _ready() -> void:
	var target: PackedStringArray = ["127.0.0.1", str(Network.config.default_port)]
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--join="):
			target = argument.trim_prefix("--join=").split(":")
	var profile: String = "user://profile_netztest.json"
	var invite: String = ""
	var player_name: String = "Dachs"
	var is_newer: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--as-version="):  # älteres Spiel vortäuschen, dem etwas vom Server fehlt (two_instances.ps1)
			_pretend(argument.trim_prefix("--as-version="), (GameVersion.details()["ids"] as Array).slice(1))
			profile = "user://profile_netztest_version.json"
		elif argument == "--as-newer":  # neueres Spiel vortäuschen, das etwas kennt, was der Server nicht hat
			is_newer = true
			_pretend("99.0.0", GameVersion.details()["ids"] + ["RecipeData:erfunden"], ["res://scripts/erfunden.gd:_neu[2]"])
			profile = "user://profile_netztest_neuer.json"
			player_name = "Luchs"  # ein eigenes Konto, sonst übernähme er die Figur der anderen Probe
		elif argument.begins_with("--invite="):
			invite = argument.trim_prefix("--invite=")
		elif argument.begins_with("--probe-name="):
			player_name = argument.trim_prefix("--probe-name=")
		elif argument.begins_with("--probe-profile="):  # mehrere Proben gleichzeitig
			profile = "user://profile_netztest_%s.json" % argument.trim_prefix("--probe-profile=")
	Network.connection_lost.connect(func(reason: String) -> void: print("PROBE: Getrennt – %s" % reason))
	ClientProfile.path_override = profile  # echtes Profil bleibt unberührt
	var answer: Dictionary = await Network.login.open(target[0], int(target[1]))
	if answer["ok"]:
		answer = await Network.login.sign_in_or_register(player_name, PASSWORD, invite)
	if answer["ok"] and Network.login.person.look == null:
		answer = await Network.login.send_look(CharacterLook.from_dict({"hair": "dutt"}))
	if answer["ok"]:
		answer = await Network.login.enter()
	if not answer["ok"]:
		print("PROBE: Getrennt – %s" % answer["text"])
		get_tree().quit(1)
		return
	print("PROBE: Angemeldet als «%s»." % Network.login.player_name)
	if "--freeze" in OS.get_cmdline_user_args():
		get_tree().root.add_child.call_deferred(FrozenLoadingScreen.new())
		get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
		return
	if "--stay" in OS.get_cmdline_user_args():  # nur da sein, bis die Verbindung endet oder die Zeit um ist
		get_tree().root.add_child.call_deferred(_make_guard())
		get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
		return
	var runner: Node = RUNNER_SCRIPT.new()
	runner.is_newer = is_newer
	runner.change_own_land()
	get_tree().root.add_child.call_deferred(runner)
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)


# Ein Ladebild, das gleich nach dem Hereinkommen stillsteht, wie beim allerersten Start auf einem neuen PC (Shader übersetzen).
class FrozenLoadingScreen extends Node:
	func _init() -> void:
		name = "LoadingScreen"  # daran erkennt PlayerSync, dass noch geladen wird

	func _process(_delta: float) -> void:
		var sync := get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
		if sync == null or not sync.is_welcomed():
			return
		print("PROBE: Das Programm steht still.")
		set_process(false)
		OS.delay_msec(FREEZE_MSEC)
		name = "Fertig"
		await get_tree().create_timer(4.0).timeout
		print("PROBE: FERTIG")
		get_tree().quit()


func _make_guard() -> Timer:
	var timer := Timer.new()
	timer.wait_time = STAY_SECONDS
	timer.autostart = true
	timer.timeout.connect(get_tree().quit)
	Network.connection_lost.connect(func(_reason: String) -> void: timer.get_tree().quit())
	return timer


func _pretend(version: String, ids: Array, more_functions: Array = []) -> void:
	var details: Dictionary = GameVersion.details().duplicate()
	details["ids"] = ids
	if not more_functions.is_empty():
		details["functions"] = details["functions"] + more_functions
		details["network"] = "anders"
	GameVersion.test_details = details
	GameVersion.test_own = {"version": version, "content": "anders"}
