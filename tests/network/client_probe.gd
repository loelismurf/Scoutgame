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
	ClientProfile.path_override = "user://profile_netztest.json"  # echtes Profil bleibt unberührt
	Network.player_name = "Dachs"
	ClientProfile.set_look(CharacterLook.from_dict({"hair": "dutt"}))
	var error_text: String = Network.start_client(target[0], int(target[1]))
	if not error_text.is_empty():
		print("PROBE: %s" % error_text)
		get_tree().quit(1)
		return
	get_tree().root.add_child.call_deferred(RUNNER_SCRIPT.new())
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
