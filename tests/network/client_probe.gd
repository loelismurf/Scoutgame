# Testhelfer für tests/network/two_instances.ps1: startet einen Client ohne Startmenü und hängt einen
# «Probe-Spieler» an die Wurzel des Baums (überlebt den Szenenwechsel), der ehrlich sammelt und
# einmal schummelt. Aufruf: … res://tests/network/client_probe.tscn -- --join=127.0.0.1:24690
extends Node

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const RUNNER_SCRIPT: GDScript = preload("res://tests/network/client_probe_runner.gd")


func _ready() -> void:
	var target: PackedStringArray = ["127.0.0.1", str(Network.config.default_port)]
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--join="):
			target = argument.trim_prefix("--join=").split(":")
	var profile: String = "user://profile_netztest.json"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--as-version="):  # falsche Spielversion vortäuschen (two_instances.ps1)
			GameVersion.version_override = argument.trim_prefix("--as-version=")
			profile = "user://profile_netztest_version.json"
		elif argument.begins_with("--invite="):
			Network.invite_code = argument.trim_prefix("--invite=")
		elif argument.begins_with("--probe-profile="):  # mehrere Proben gleichzeitig
			profile = "user://profile_netztest_%s.json" % argument.trim_prefix("--probe-profile=")
	Network.connection_lost.connect(func(reason: String) -> void: print("PROBE: Getrennt – %s" % reason))
	ClientProfile.path_override = profile  # echtes Profil bleibt unberührt
	Network.player_name = "Dachs"
	ClientProfile.set_look(CharacterLook.from_dict({"hair": "dutt"}))
	var error_text: String = Network.start_client(target[0], int(target[1]))
	if not error_text.is_empty():
		print("PROBE: %s" % error_text)
		get_tree().quit(1)
		return
	var runner: Node = RUNNER_SCRIPT.new()
	runner.change_own_land()
	get_tree().root.add_child.call_deferred(runner)
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
