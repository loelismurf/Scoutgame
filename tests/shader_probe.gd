# Zählt, wie viele Shader-Varianten (Pipelines) erst mitten im Spiel übersetzt werden, und wie lange das längste Bild dauert.
# Der Weg ist derselbe wie im Spiel: Ladebild, dann Orte, Wetter und Nacht. Braucht ein Fenster, darum nicht in run_all.ps1.
#
#   godot --path . res://tests/shader_probe.tscn -- --grafik=hoch
#
# Wie auf einem neuen PC (ohne Zwischenspeicher): vorher APPDATA auf einen leeren Ordner setzen.
extends Node

## Dorfplatz Lindwil, Alp, Fuchsenwald, Pfadiheim, Fuchsenrüti
const PLACES: Array[Vector3] = [Vector3(4, 1.6, 100), Vector3(150, 3, 98), Vector3(-118, 1.7, -45), Vector3(16, 1.7, 2), Vector3(-110, 1.7, 60)]

var _counted: Dictionary[String, int] = {}
var _longest: int = 0
var _last: int = 0


func _ready() -> void:
	SaveSession.enabled = false
	DirAccess.make_dir_recursive_absolute("user://probe")
	Graphics.settings_path = "user://probe/settings.cfg"
	Graphics.renderer_override_path = "user://probe/graphics_override.cfg"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--grafik="):
			Graphics.set_profile(argument.trim_prefix("--grafik="))
	_run.call_deferred()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	_longest = maxi(_longest, now - _last) if _last > 0 else 0
	_last = now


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
	print("PROBE Ladezeit %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	_report("Laden")
	var main: Node = tree.get_first_node_in_group(&"main_scene")
	var world: GameWorld = main.get_node("World")
	var clock: WorldClock = world.find_child("Clock", true, false) as WorldClock if world.find_child("Clock", true, false) else (world.get_node("Sky") as SkyController).clock
	var player: Player = main.get_node("Player")
	Events.cutscene_toggled.emit(false)
	for place: Vector3 in PLACES:
		player.restore_transform(world.ground_position(place, 0.2), 0.0)
		await _frames(150)
		_report("Ort %s" % place)
	for weather: String in ["regen", "gewitter", "sonnig"]:
		clock.force_weather(weather)
		await _frames(120)
		_report("Wetter " + weather)
	clock.set_time(0, 23.0)
	await _frames(120)
	_report("Nacht")
	Client.get_state().inventory.add("taschenlampe", 1)
	player.toggle_lamp()
	await _frames(120)
	_report("Taschenlampe")
	# Taufplatz eines offenen Lagers: Feuer, Fackeln und viele Lichter in der Nacht
	var state: PlayerState = Client.get_state()
	state.camp.join(GameData.get_camp_template("schnupperlager"))
	Server.camps.ground.open(Server.LOCAL_PLAYER_ID)
	player.restore_transform(world.ground_position(Vector3(-160, 0, 62), 0.2), 0.0)
	await _frames(150)
	_report("Lagerplatz")
	Server.camps.baptism.start(Server.LOCAL_PLAYER_ID)
	state.quest_log.load_from_dict({"active": {"camp_taufe": {"step": 4, "progress": 0}}})
	Client.quests_changed.emit()
	player.restore_transform(world.ground_position(Vector3(-211, 0, 62), 0.2), 0.0)
	await _frames(150)
	_report("Taufkreis")
	tree.quit()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _report(step: String) -> void:
	var text: String = ""
	for source: Array in [["Canvas", RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS], ["Mesh", RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH],
			["Flaeche", RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE], ["ZEICHNEN", RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW],
			["Feinschliff", RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]]:
		var total: int = RenderingServer.get_rendering_info(source[1])
		text += " %s %d" % [source[0], total - _counted.get(source[0], 0)]
		_counted[source[0]] = total
	print("PROBE %-28s%s | laengstes Bild %d ms" % [step, text, _longest / 1000])
	_longest = 0
