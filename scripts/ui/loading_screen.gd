# Ladebild zwischen Startmenü und Welt: Bild des Tals, Balken und ein Tipp.
#
# Ablauf:
#   1. Die Teile der Welt werden nacheinander gelesen, der Balken läuft dabei mit.
#   2. Szenenwechsel. Das Ladebild hängt an der Wurzel des Baums und überlebt ihn.
#   3. Es wartet, bis Boden, Häuser und Bewuchs rund um die Figur stehen (WorldStreamer), bevor es weitergeht.
#   4. Shader für alles, was erst später auftaucht, werden vorbereitet (ShaderWarmup).
#   5. Danach übernimmt die Hauptszene (main.gd, start_playing): Einleitung oder gleich losspielen.
# Werte und Tipps: data/balancing/loading.tres.
class_name LoadingScreen
extends CanvasLayer

const MAIN_SCENE: String = "res://scenes/main/main.tscn"
const WORLD_SCENE: String = "res://scenes/world/tannental.tscn"
const CONFIG: LoadingConfig = preload("res://data/balancing/loading.tres")
const BACKGROUND: Texture2D = preload("res://assets/textures/ui/title.webp")
const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")
## Anteil des Balkens für das Lesen der Szene; der Rest gehört der Landschaft.
const SCENE_SHARE: float = 0.4
## Ab hier zählt der Balken die Vorbereitung der Shader.
const WORLD_SHARE: float = 0.8
## So lange wird am Stück gelesen, dann kommt ein Bild dazwischen.
const STEP_MSEC: int = 30
## Der Wechsel zur Welt hält das Bild kurz an. Vorher müssen Balken und Text sicher gezeichnet sein.
const FRAMES_BEFORE_SWITCH: int = 2

var _picture: Control
var _title: Label
var _bar: ProgressBar
var _tip: Label
var _tips: Array[String] = []
var _tip_timer: float = 0.0


## Wechselt in die Welt. Ohne Bildschirm (reiner Server, Tests) geht es direkt, ohne Ladebild.
static func enter_world(tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless" or not Network.has_local_player():
		tree.change_scene_to_file(MAIN_SCENE)
		return
	tree.root.add_child(LoadingScreen.new())


## Steht das Ladebild noch? Ohne Bildschirm (reiner Server, Tests) gibt es keines.
static func is_open(tree: SceneTree) -> bool:
	return tree.root.has_node(^"LoadingScreen")


func _ready() -> void:
	name = "LoadingScreen"
	layer = 100
	_build()
	_run()


func _process(delta: float) -> void:
	_tip_timer -= delta
	if _tip_timer <= 0.0:
		_next_tip()


# Unter dem Ladebild soll niemand laufen, Fenster öffnen oder Knöpfe drücken.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


## Fortschritt 0–1 (für Tests).
func get_progress() -> float:
	return _bar.value


func _run() -> void:
	var tree: SceneTree = get_tree()
	# Solange die Welt fehlt, kann ein Server niemanden hereinlassen: Alles wartet, bis die Szene da ist. Als Client ist man dagegen
	# schon verbunden und muss sich regelmässig melden.
	tree.multiplayer_poll = Network.mode == Network.Mode.CLIENT
	var scene: PackedScene = await _read_scene()
	for i: int in FRAMES_BEFORE_SWITCH:
		await tree.process_frame
	if scene != null:
		tree.change_scene_to_packed(scene)
	else:
		tree.change_scene_to_file(MAIN_SCENE)  # meldet den Fehler
	await tree.process_frame
	await tree.process_frame
	tree.multiplayer_poll = true
	Events.cutscene_toggled.emit(true)
	await _wait_for_world()
	var main: Node = _main_scene()
	if main == null:  # Verbindung verloren: wieder im Startmenü
		queue_free()
		return
	_title.text = "Bäume, Licht und Schatten werden vorbereitet …"
	var warmup := ShaderWarmup.new()
	main.add_child(warmup)
	await warmup.run(main, CONFIG, func(done: float) -> void: _show_progress(WORLD_SHARE + done * (1.0 - WORLD_SHARE)))
	main = _main_scene()
	if main == null:
		queue_free()
		return
	main.call(&"start_playing")
	set_process_input(false)
	var tween: Tween = create_tween()
	tween.tween_property(_picture, "modulate:a", 0.0, CONFIG.fade_seconds)
	tween.tween_callback(queue_free)


# Liest zuerst alles, was Hauptszene und Welt brauchen, Stück für Stück mit Bildern dazwischen, damit der Balken läuft.
# Absichtlich nicht mit ResourceLoader.load_threaded_request: Damit blieb das Spiel beim Testen einmal hängen (E-078).
func _read_scene() -> PackedScene:
	var paths: Array[String] = _dependencies(WORLD_SCENE)
	paths.append_array(_dependencies(MAIN_SCENE))
	var kept: Array[Resource] = []  # sonst wären die Teile gleich wieder vergessen
	var last_frame: int = Time.get_ticks_msec()
	for index: int in paths.size():
		kept.append(load(paths[index]))
		if Time.get_ticks_msec() - last_frame >= STEP_MSEC:
			_show_progress(SCENE_SHARE * (index + 1) / paths.size())
			await get_tree().process_frame
			last_frame = Time.get_ticks_msec()
	return load(MAIN_SCENE) as PackedScene


# Pfade aller Dateien, die eine Szene direkt benutzt. Einträge sehen so aus: «uid://…::Typ::res://pfad» oder «res://pfad».
static func _dependencies(scene_path: String) -> Array[String]:
	var result: Array[String] = []
	for entry: String in ResourceLoader.get_dependencies(scene_path):
		var path: String = entry.get_slice("::", entry.get_slice_count("::") - 1)
		if ResourceLoader.exists(path):
			result.append(path)
	return result


# Wartet auf die Landschaft (höchstens max_wait_seconds) und beim Beitreten vorher auf den Server. Antwortet er nicht, gibt
# Godot nach etwa einer halben Minute auf, und PlayerSync wechselt ins Startmenü – dann ist die Hauptszene weg.
func _wait_for_world() -> void:
	var streamer: WorldStreamer = (get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld).streamer
	streamer.is_hurrying = true
	var latest: int = Time.get_ticks_msec() + int(CONFIG.max_wait_seconds * 1000.0)
	while _main_scene() != null:
		var is_connected: bool = (get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync).is_welcomed()
		_title.text = "Das Tannental erwacht …" if is_connected else "Verbinde mit dem Server …"
		if is_connected:
			var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
			var done: float = world.ready_share(CONFIG.ready_distance)
			_show_progress(SCENE_SHARE + done * (WORLD_SHARE - SCENE_SHARE))
			if done >= 1.0 or Time.get_ticks_msec() >= latest:
				streamer.is_hurrying = false
				return
		else:
			latest = Time.get_ticks_msec() + int(CONFIG.max_wait_seconds * 1000.0)
		await get_tree().process_frame


func _main_scene() -> Node:
	return get_tree().get_first_node_in_group(&"main_scene")


# Der Balken läuft nie rückwärts.
func _show_progress(share: float) -> void:
	_bar.value = maxf(_bar.value, share)


func _next_tip() -> void:
	_tip_timer = CONFIG.tip_seconds
	if _tips.is_empty():
		_tips = CONFIG.tips if InputMode.is_touch else CONFIG.tips + CONFIG.key_tips
		_tips = _tips.duplicate()
		_tips.shuffle()
	if not _tips.is_empty():
		_tip.text = InputNames.fill(tr(_tips.pop_back()))


func _build() -> void:
	_picture = Control.new()
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.theme = GAME_THEME
	add_child(_picture)
	var background := TextureRect.new()
	background.texture = BACKGROUND
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.add_child(background)

	var frame := PanelContainer.new()
	frame.theme_type_variation = &"MenuPanelFrame"
	frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	frame.offset_bottom = -40.0
	_picture.add_child(frame)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(640, 0)
	box.add_theme_constant_override("separation", 10)
	frame.add_child(box)
	_title = Label.new()
	_title.text = "Das Tannental erwacht …"
	_title.add_theme_font_size_override("font_size", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 14)
	_bar.add_theme_stylebox_override("background", _bar_style(Color(0.45, 0.3, 0.18, 0.3)))
	_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.33, 0.5, 0.2)))
	box.add_child(_bar)
	_tip = Label.new()
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_tip)


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	return style
