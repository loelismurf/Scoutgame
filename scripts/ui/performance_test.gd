# Leistungstest: misst beim allerersten Programmstart, wie schnell dieses Gerät zeichnet, und wählt das passende Grafikprofil.
# Die Wahl gilt für alle Server und das Sologame, denn sie steht in den Einstellungen des Geräts (Graphics, user://settings.cfg).
# Wiederholen kann man ihn im Startmenü unter Einstellungen → Grafik.
#
# Ablauf: Testszene aufbauen und warten, bis keine Shader mehr übersetzt werden → Grafikkarte messen → Prozessor messen → Profil
# wählen und zeigen. Der Prozessor löst eine feste Rechenaufgabe; beim Zeichnen der kleinen Szene hätte er fast nichts zu tun.
# Gemessen wird ohne V-Sync und ohne Bildratengrenze, sonst ruht sich die Grafikkarte aus und wirkt langsamer, als sie ist.
# Grenzen und Szene: data/balancing/performance_test.tres.
class_name PerformanceTest
extends CanvasLayer

## Fertig, auch nach «Überspringen».
signal finished

const CONFIG: PerformanceConfig = preload("res://data/balancing/performance_test.tres")
const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")
const TITLE_PICTURE: Texture2D = preload("res://assets/textures/ui/title.webp")
## Kommen so lange keine Shader dazu, ist alles vorbereitet.
const QUIET_MSEC: int = 700
## So viel vom Balken gehört der Vorbereitung.
const WARM_SHARE: float = 0.4
## Die Rechenaufgabe für den Prozessor: So oft wird sie gelöst, und so viele Punkte hat sie. Wer das ändert, muss die Grenzen neu messen.
const CPU_RUNS: int = 15
const CPU_POINTS: int = 20000

var _scene: PerformanceScene
var _box: VBoxContainer
var _bar: ProgressBar
var _is_cancelled: bool = false


## Ist das der erste Start auf diesem Gerät? Danach steht ein Profil in den Einstellungen.
static func is_needed() -> bool:
	return DisplayServer.get_name() != "headless" and not LaunchMode.is_pure_server and not Graphics.has_chosen_profile()


func _ready() -> void:
	name = "PerformanceTest"
	layer = 90
	_build()
	_run()


func _run() -> void:
	await get_tree().process_frame  # zuerst das Fenster zeigen, dann laden
	await get_tree().process_frame
	_scene = PerformanceScene.new(CONFIG)
	add_child(_scene)
	(get_node(^"Picture") as TextureRect).texture = _scene.get_texture()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(_scene.get_viewport_rid(), true)
	await _warm_up()
	if _is_cancelled:
		return
	var times := Vector2(await _measure_gpu(), await _measure_cpu())
	if _is_cancelled:
		return
	_clean_up()
	var offered: Array[GraphicsProfile] = Graphics.profiles()
	if Graphics.renderer_was_refused():  # ohne Vulkan gibt es nur die einfachen Profile
		offered = offered.filter(func(profile: GraphicsProfile) -> bool: return profile.renderer == GraphicsProfile.COMPATIBILITY)
	var profile_id: String = CONFIG.choose(Graphics.running_renderer(), times.x, times.y, offered)
	print("Leistungstest: Grafikkarte %.2f ms, Prozessor %.2f ms (%s) → %s" % [times.x, times.y, Graphics.running_renderer(), profile_id])
	Graphics.set_profile(profile_id)
	if OS.has_feature("mobile") and Graphics.max_fps > CONFIG.mobile_fps_limit:
		Graphics.set_max_fps(CONFIG.mobile_fps_limit)
	_show_result()


func _warm_up() -> void:
	var start: int = Time.get_ticks_msec()
	var last_change: int = start
	var before: int = -1
	while Time.get_ticks_msec() - last_change < QUIET_MSEC and not _is_cancelled:
		await get_tree().process_frame
		var now: int = Time.get_ticks_msec()
		if now - start > CONFIG.max_warm_seconds * 1000.0:
			return
		if ShaderWarmup.compiled() != before:
			before = ShaderWarmup.compiled()
			last_change = now
		_bar.value = WARM_SHARE * clampf(float(now - last_change) / QUIET_MSEC, _bar.value / WARM_SHARE, 1.0)


# So lange zeichnet die Grafikkarte an einem Bild, in Millisekunden. Der mittlere Wert zählt, einzelne Ausreisser stören so nicht.
func _measure_gpu() -> float:
	var gpu := PackedFloat32Array()
	var whole := PackedFloat32Array()
	var rid: RID = _scene.get_viewport_rid()
	var start: int = Time.get_ticks_usec()
	var last: int = start
	var length: float = CONFIG.measure_seconds * 1_000_000.0
	while last - start < length and not _is_cancelled:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		whole.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		_bar.value = WARM_SHARE + (1.0 - WARM_SHARE) * (now - start) / length
	# Manche Handys verraten die Zeit der Grafikkarte nicht. Dann zählt das ganze Bild.
	return _middle(gpu) if _middle(gpu) > 0.0 else _middle(whole)


# So lange rechnet ein Kern an der festen Aufgabe (Höhen einer Landschaft und ein Verzeichnis davon), in Millisekunden.
func _measure_cpu() -> float:
	var times := PackedFloat32Array()
	var noise := FastNoiseLite.new()
	noise.seed = PerformanceScene.SEED
	for run: int in CPU_RUNS:
		if _is_cancelled:
			return 0.0
		var start: int = Time.get_ticks_usec()
		var heights: Dictionary[int, float] = {}
		for i: int in CPU_POINTS:
			heights[i % 997] = noise.get_noise_2d(i % 200, i / 200.0)
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		await get_tree().process_frame
	return _middle(times)


static func _middle(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


# Die Szene weg, und Bildrate und V-Sync wieder wie eingestellt.
func _clean_up() -> void:
	(get_node(^"Picture") as TextureRect).texture = TITLE_PICTURE
	if _scene != null:
		_scene.queue_free()
		_scene = null
	Graphics.apply()


# --------------------------------------------------------------------------------------------
# Anzeige
# --------------------------------------------------------------------------------------------

func _build() -> void:
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = TITLE_PICTURE
	picture.mouse_filter = Control.MOUSE_FILTER_STOP  # das Menü dahinter ist so lange gesperrt
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	var frame := PanelContainer.new()
	frame.theme = GAME_THEME
	frame.theme_type_variation = &"MenuPanelFrame"
	frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	frame.offset_bottom = -40.0
	add_child(frame)
	_box = VBoxContainer.new()
	_box.custom_minimum_size = Vector2(560, 0)
	_box.add_theme_constant_override("separation", 12)
	frame.add_child(_box)
	_add_label("Passende Grafik wird gesucht …", 26)
	_add_label("Das Spiel misst einmal, wie schnell dein Gerät zeichnet. Das dauert etwa zehn Sekunden.", 16)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 14)
	_box.add_child(_bar)
	_add_button("Überspringen", _skip).name = "SkipButton"


func _show_result() -> void:
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_add_label(tr("Grafik: %s") % tr(Graphics.current_profile().display_name), 26)
	_add_label("Das passt zu deinem Gerät. Ändern kannst du es jederzeit unter Einstellungen → Grafik.", 16)
	if Graphics.needs_restart() or (Graphics.textures_need_restart() and not OS.has_feature("mobile")):
		_add_label("Damit alles gilt, muss das Spiel einmal neu starten.", 16)
		_add_button("Jetzt neu starten", _restart).name = "RestartButton"
		_add_button("Später", _close).name = "DoneButton"
	else:
		_add_button("Weiter", _close).name = "DoneButton"


# Ohne Test gilt das Profil, das ohnehin eingestellt ist. Gespeichert wird es trotzdem: Gefragt wird nur einmal.
func _skip() -> void:
	_is_cancelled = true
	_clean_up()
	Graphics.save_settings()
	_close()


func _close() -> void:
	finished.emit()
	queue_free()


func _restart() -> void:
	OS.set_restart_on_exit(true, OS.get_cmdline_args() + PackedStringArray(["--"]) + OS.get_cmdline_user_args())
	get_tree().quit()


func _add_label(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	_box.add_child(label)


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	_box.add_child(button)
	return button
