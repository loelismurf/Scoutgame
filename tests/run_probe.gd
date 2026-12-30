# Misst, ob das Spiel beim Rennen flüssig bleibt: Die Spielfigur läuft geradeaus durch die Welt, während Zonen nachladen.
# Braucht ein Fenster, darum nicht in run_all.ps1. Rund eine Minute.
#
#   godot --path . res://tests/run_probe.tscn -- --grafik=ultra [--tempo=7] [--sekunden=30] [--grenze=60] [--bild]
#
# Zum Vergleich steht die Figur zuerst 6 Sekunden still. «CPU» ist die Rechenzeit aller Kerne pro Sekunde (1.0 = ein Kern voll).
extends Node

const START := Vector3(-60.0, 0.0, 130.0)
const DIRECTION := Vector3(1.0, 0.0, 0.35)

var _speed: float = 7.0
var _seconds: float = 30.0
var _limit: int = 60
var _frames: PackedFloat32Array = []
var _sums: Dictionary[String, float] = {}
var _last: int = 0
var _is_measuring: bool = false
var _player: Player
var _world: GameWorld
var _moving: bool = false
var _at: Vector3 = START


func _ready() -> void:
	SaveSession.enabled = false
	DirAccess.make_dir_recursive_absolute("user://probe")
	Graphics.settings_path = "user://probe/settings.cfg"
	Graphics.renderer_override_path = "user://probe/graphics_override.cfg"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--grafik="):
			Graphics.set_profile(argument.trim_prefix("--grafik="))
		elif argument.begins_with("--tempo="):
			_speed = float(argument.trim_prefix("--tempo="))
		elif argument.begins_with("--sekunden="):
			_seconds = float(argument.trim_prefix("--sekunden="))
		elif argument.begins_with("--grenze="):
			_limit = int(argument.trim_prefix("--grenze="))
	_run.call_deferred()


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _is_measuring:
		_frames.append((now - _last) / 1000.0)
		var viewport: RID = get_viewport().get_viewport_rid()
		_add("Skripte", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		_add("Physik", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		_add("Zeichnen CPU", RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu())
		_add("GPU", RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		_add("Zeichenaufrufe", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		_add("Objekte", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
	_last = now
	if _moving:
		_at += DIRECTION.normalized() * _speed * minf(delta, 0.1)
		_player.global_position = _world.ground_position(_at, 0.05)
		_player.velocity = Vector3.ZERO


func _run() -> void:
	get_parent().remove_child(self)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	tree.root.add_child(self)
	tree.current_scene = null
	var start: int = Time.get_ticks_msec()
	LoadingScreen.enter_world(tree)
	await tree.process_frame
	while tree.root.has_node("LoadingScreen"):
		await tree.process_frame
	print("LAUF Ladezeit %.1f s, Profil %s" % [(Time.get_ticks_msec() - start) / 1000.0, Graphics.current_profile().id])
	var main: Node = tree.get_first_node_in_group(&"main_scene")
	_world = main.get_node("World")
	_player = main.get_node("Player")
	Events.cutscene_toggled.emit(false)
	Engine.max_fps = _limit
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_player.restore_transform(_world.ground_position(START, 0.2), 0.0)
	await tree.create_timer(4.0).timeout
	await _measure("steht", 4.0)
	_moving = true
	await _measure("rennt", _seconds)
	tree.quit()


func _measure(label: String, seconds: float) -> void:
	_frames.clear()
	_sums.clear()
	_is_measuring = true
	print("LAUF-ANFANG %s" % label)
	await get_tree().create_timer(seconds).timeout
	print("LAUF-ENDE %s" % label)
	_is_measuring = false
	if OS.get_cmdline_user_args().has("--bild"):
		get_viewport().get_texture().get_image().save_png("user://probe/%s.png" % label)
		await get_tree().process_frame  # Das Speichern des Bildes dauert; es soll nicht als Ruckler der nächsten Messung zählen.
		await get_tree().process_frame
	var sorted: PackedFloat32Array = _frames.duplicate()
	sorted.sort()
	var count: int = sorted.size()
	var total: float = 0.0
	var slow: int = 0
	var hitches: int = 0
	for time: float in sorted:
		total += time
		slow += int(time > 25.0)
		hitches += int(time > 50.0)
	var text: String = "LAUF %s: %.0f FPS | Mitte %.1f ms, 99%% %.1f ms, laengstes %.1f ms | ueber 25 ms: %d, ueber 50 ms: %d von %d" % [
		label, count * 1000.0 / total, sorted[count / 2], sorted[int(count * 0.99)], sorted[count - 1], slow, hitches, count]
	for name: String in _sums:
		text += "\n      %s %.1f" % [name, _sums[name] / count]
	print(text)


func _add(label: String, value: float) -> void:
	_sums[label] = _sums.get(label, 0.0) + value
