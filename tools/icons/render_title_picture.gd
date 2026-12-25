# Fotografiert das Dorf in 4K – für Startmenü und Ladebild (assets/textures/ui/title.webp).
# Nach grösseren Änderungen am Dorf neu ausführen, danach einmal «--headless --import».
#
#   godot --path . -s tools/icons/render_title_picture.gd -- [--out=<datei>] [--von=x,y,z] [--nach=x,y,z] [--stunde=18.2]
extends SceneTree

const TARGET: String = "res://assets/textures/ui/title.webp"
const SIZE := Vector2i(3840, 2160)
const QUALITY: float = 0.9
const FIELD_OF_VIEW: float = 50.0
## So lange warten, bis das Gelände steht, und danach, bis Licht und Kantenglättung ruhig sind (Sekunden).
const LOAD_SECONDS: float = 30.0
const SETTLE_SECONDS: float = 3.0

var _from := Vector3(-13.0, 9.0, 197.0)
var _to := Vector3(4.0, 3.0, 110.0)
var _hour: float = 17.5
var _out: String = TARGET


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var value: String = argument.get_slice("=", 1)
		if argument.begins_with("--out="):
			_out = value
		elif argument.begins_with("--von="):
			_from = _vector(value)
		elif argument.begins_with("--nach="):
			_to = _vector(value)
		elif argument.begins_with("--stunde="):
			_hour = value.to_float()
	_run()


func _run() -> void:
	await process_frame
	# Eigene Einstellungsdateien: Die Wahl des Spielers bleibt unberührt.
	var graphics: Node = root.get_node("Graphics")
	graphics.settings_path = "user://title_picture.cfg"
	graphics.renderer_override_path = "user://title_picture_override.cfg"
	graphics.set_profile("ultra")
	graphics.set_use_upscaling(false)
	graphics.set_vsync(false)
	load("res://scripts/save/save_session.gd").enabled = false
	root.get_node("Server").reset()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	root.size = SIZE
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.get_node("HUD").visible = false
	var player: Node3D = main.get_node("Player")
	player.visible = false
	var world: Node = main.get_node("World")
	var clock: Node = world.get_node("Clock")
	clock.paused = true
	clock.set_time(2, _hour)
	clock.force_weather("sonnig")
	root.get_node("Events").cutscene_toggled.emit(true)     # blendet die Zeichen über den Aufgaben aus
	var camera := Camera3D.new()
	camera.fov = FIELD_OF_VIEW
	camera.far = 4000.0
	root.add_child(camera)
	camera.look_at_from_position(world.ground_position(_from) + Vector3.UP * _from.y, world.ground_position(_to) + Vector3.UP * _to.y)
	camera.make_current()
	var end: int = Time.get_ticks_msec() + int(LOAD_SECONDS * 1000.0)
	while Time.get_ticks_msec() < end and world.ready_share(600.0) < 1.0:
		await process_frame
	await create_timer(SETTLE_SECONDS).timeout
	for label: Node in main.find_children("*", "Label3D", true, false):     # Namen über den Leuten
		(label as Label3D).visible = false
	await process_frame
	await process_frame
	var image: Image = root.get_texture().get_image()
	var error: Error = image.save_png(_out) if _out.ends_with(".png") else image.save_webp(_out, true, QUALITY)
	if error != OK:
		push_error("Speichern fehlgeschlagen: " + _out)
	quit()


func _vector(text: String) -> Vector3:
	var numbers: PackedFloat64Array = text.split_floats(",")
	return Vector3(numbers[0], numbers[1], numbers[2])
