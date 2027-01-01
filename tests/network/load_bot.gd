# Lasttest-Bot (tests/network/load_test.ps1): ein Client ohne Fenster und ohne Startmenü, der sich wie
# ein Spieler verhält. Aufruf: … res://tests/network/load_bot.tscn -- --join=127.0.0.1:24691 --bot=3 --seconds=60
# Jeder Bot hat ein eigenes Testprofil (user://profile_lastbot_<n>.json), nie das echte Profil.
extends Node

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const RUNNER_SCRIPT: GDScript = preload("res://tests/network/load_bot_runner.gd")


func _ready() -> void:
	var target: PackedStringArray = ["127.0.0.1", str(Network.config.default_port)]
	var number: int = 1
	var seconds: float = 60.0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--join="):
			target = argument.trim_prefix("--join=").split(":")
		elif argument.begins_with("--bot="):
			number = int(argument.trim_prefix("--bot="))
		elif argument.begins_with("--seconds="):
			seconds = float(argument.trim_prefix("--seconds="))
	ClientProfile.path_override = "user://profile_lastbot_%d.json" % number
	var answer: Dictionary = await Network.login.open(target[0], int(target[1]))
	if answer["ok"]:
		answer = await Network.login.sign_in_or_register("Bot%d" % number, "nur für den Lasttest", "")
	if answer["ok"]:
		answer = await Network.login.enter()
	if not answer["ok"]:
		print("BOT %d: %s" % [number, answer["text"]])
		get_tree().quit(1)
		return
	var runner: Node = RUNNER_SCRIPT.new()
	runner.set("number", number)
	runner.set("run_seconds", seconds)
	get_tree().root.add_child.call_deferred(runner)
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
