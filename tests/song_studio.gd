# Liederstudio: öffnet das Spiel direkt am Feuer, mit Rondo und allen Liedern, um ein neu importiertes Lied anzuhören und zu spielen.
# Oben sind zwei Knöpfe: «Vorspielen» spielt das Lied fehlerlos vor (gut, um Noten und Tempo zu prüfen), «Selber spielen» startet es neu.
# Welcher Modus gilt, wählt man wie immer im Fenster («Einfach» oder «Mit Griffen»).
#
#   <godot> --path . res://tests/song_studio.tscn -- --lied=eine_seefahrt
#   … --pruefen   spielt das Lied in beiden Modi vor, meldet das Ergebnis und schliesst sich wieder (mit --out=<Ordner> auch je ein Bild)
#   … --modus=griffe   nur dieser Modus (einfach oder griffe)
#
# Gespeichert wird nichts: kein Spielstand, und das Profil liegt in einer eigenen Datei.
extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
## So viel schneller als in Wirklichkeit läuft «--pruefen».
const CHECK_SPEED: float = 5.0
const PROFILE: String = "user://song_studio_profile.json"

var _song: SongData
var _main: Node
var _panel: SongPanel
var _is_demo: bool = false
# Bis zu diesem Ton oder Anschlag hat das Vorspielen schon gespielt.
var _next: int = 0


func _ready() -> void:
	SaveSession.enabled = false
	ClientProfile.path_override = PROFILE
	ClientProfile.set_owns_rondo(true)
	var song_id: String = _argument("--lied=", "eine_seefahrt")
	_song = GameData.get_song(song_id)
	if _song == null:
		printerr("Lied «%s» gibt es nicht." % song_id)
		get_tree().quit(1)
		return
	_open.call_deferred()


func _argument(prefix: String, fallback: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return fallback


func _open() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	Events.cutscene_toggled.emit(false)
	var player := _main.get_node("Player") as Player
	player.restore_transform((_main.get_node("World/Interactables/Leihgitarre") as Node3D).global_position + Vector3(0, 0.2, 1.4), 0.0)
	Client.get_state().inventory.add("rondo", 1)
	_panel = _main.find_child("SongPanel", true, false) as SongPanel
	_add_buttons()
	if "--pruefen" in OS.get_cmdline_user_args():
		await _check()
	else:
		await get_tree().create_timer(1.0).timeout
		_start(true)


func _add_buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var row := HBoxContainer.new()
	row.theme = load(StartMenu.GAME_THEME) as Theme
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 10)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.add_theme_constant_override("separation", 10)
	layer.add_child(row)
	for entry: Array in [["Vorspielen", true], ["Selber spielen", false]]:
		var button := Button.new()
		button.text = entry[0]
		button.focus_mode = Control.FOCUS_NONE  # sonst löst die Leertaste den Knopf aus
		button.pressed.connect(_start.bind(entry[1]))
		row.add_child(button)


func _start(is_demo: bool) -> void:
	if not _panel.is_visible_in_tree():
		Events.songs_requested.emit()
	if not _song.is_playable(_panel.with_chords):
		_panel.set_mode(not _panel.with_chords)
	_is_demo = is_demo
	_next = 0
	_panel.start(_song)


func _process(_delta: float) -> void:
	if not _is_demo or _panel == null or _panel.play == null:
		return
	var play: SongPlay = _panel.play
	while _next < play.event_count() and play.seconds_of(_next) <= play.time:
		var guitar_play := play as GuitarPlay
		if guitar_play == null:
			_panel.strike(int(_song.notes[_next].y))
		else:
			_panel.hold_chord(_song.used_chords().find(guitar_play.chord_of(_next)))
			if guitar_play.is_strum(_next):
				_panel.strum()
			else:
				_panel.pluck(int(_song.strokes[_next].y))
		_next += 1


# Beide Modi einmal vorspielen; ein Lied, das sich nicht ganz treffen lässt, hat einen Fehler in den Daten.
func _check() -> void:
	var failures: int = 0
	Engine.time_scale = CHECK_SPEED
	Events.songs_requested.emit()
	for with_chords: bool in [false, true]:
		var mode: String = "griffe" if with_chords else "einfach"
		if not _song.is_playable(with_chords) or _argument("--modus=", mode) != mode:
			continue
		_panel.set_mode(with_chords)
		_start(true)
		var play: SongPlay = _panel.play
		await get_tree().create_timer(8.0).timeout
		var folder: String = _argument("--out=", "")
		if not folder.is_empty():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/lied_%s.png" % [folder, mode])
		while _panel.play != null:
			await get_tree().process_frame
		var best: int = Client.get_state().progression.get_stat(LeisureService.stat_key(_song.id, with_chords))
		print("%s, %s: %d von %d getroffen, Server %d %%" % [_song.display_name, "mit Griffen" if with_chords else "einfach", play.hit_count(), play.event_count(), best])
		if best != 100:
			failures += 1
	print("LIEDERSTUDIO BESTANDEN" if failures == 0 else "LIEDERSTUDIO: %d Fehler" % failures)
	get_tree().quit(failures)
