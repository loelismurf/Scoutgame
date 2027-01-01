# Misst mit der Szene des Leistungstests, ohne etwas zu speichern, und macht ein Foto davon. So bestimmt man die Grenzen in
# data/balancing/performance_test.tres neu (Anleitung: documentation/architecture/grafikprofile.md). Braucht ein Fenster.
#
#   godot --path . res://tests/performance_probe.tscn -- [--laeufe=3] [--out=C:/Pfad]
extends Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://probe")
	Graphics.settings_path = "user://probe/settings_leistung.cfg"
	Graphics.renderer_override_path = "user://probe/graphics_override_leistung.cfg"
	var runs: int = 3
	var folder: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--laeufe="):
			runs = int(argument.trim_prefix("--laeufe="))
		elif argument.begins_with("--out="):
			folder = argument.trim_prefix("--out=")
	for i: int in runs:
		var start: int = Time.get_ticks_msec()
		var test := PerformanceTest.new()
		add_child(test)
		while test.find_child("DoneButton", true, false) == null:
			await get_tree().process_frame
			if not folder.is_empty() and i == 0 and Time.get_ticks_msec() - start > 4000:
				get_viewport().get_texture().get_image().save_png(folder + "/leistungstest.png")
				folder = ""  # ein Foto genügt
		print("Dauer %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
		test.queue_free()
		await get_tree().process_frame
	get_tree().quit()
