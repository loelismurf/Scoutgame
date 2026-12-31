# Schreibt alle gesprochenen Zeilen und Figuren in eine JSON-Datei. Aufgerufen von make_voices.py:
#   <godot> --headless --path . res://tools/voices/collect_lines.tscn -- --out=<Datei>
extends Node

const VoiceLines := preload("res://tools/voices/voice_lines.gd")


func _ready() -> void:
	var out: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	var lines := VoiceLines.new()
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("collect_lines: Kann «%s» nicht schreiben." % out)
		get_tree().quit(1)
		return
	file.store_string(JSON.stringify({"figures": lines.figures(), "lines": lines.collect()}, " ", false))
	file.close()
	get_tree().quit()
