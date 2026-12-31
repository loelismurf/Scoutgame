# Spielt alle Geräusche ab (Autoload «Sounds») und merkt sich die Lautstärke.
#
#   Sounds.play_at(&"chop_wood", ort)   an einem Ort in der Welt
#   Sounds.play(&"coins")               ohne Ort (Oberfläche)
#   Sounds.set_volume(&"Music", 0.5)    Regler im Fenster «Ton»
#
# Neues Geräusch: WAV nach assets/audio/ und eine SoundData nach data/sounds/ – kein Code nötig.
# Reine Darstellung: Der Server weiss nichts davon, jedes Programm spielt für sich.
extends Node

## Ein Geräusch hat begonnen (für Tests).
signal played(id: StringName)
signal volume_changed

const SOUNDS_DIR: String = "res://data/sounds/"
const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "sound"
## Regler: Bus aus default_bus_layout.tres → Lautstärke beim ersten Start (0–1).
const BUSES: Dictionary[StringName, float] = {&"Master": 0.8, &"Effects": 0.9, &"Ambience": 0.7, &"Music": 0.8, &"Interface": 0.7, &"Voices": 0.9}
## Unter Wasser klingt alles auf diesen Bussen dumpf (Tiefpass als erster Effekt des Busses).
const MUFFLED_BUSES: Array[StringName] = [&"Effects", &"Ambience"]
## So viele Geräusche klingen höchstens gleichzeitig; weitere fallen weg.
const MAX_VOICES: int = 28
## Dasselbe Geräusch beginnt frühestens nach so vielen Millisekunden wieder.
const REPEAT_PAUSE_MS: int = 45

## In Tests auf eine andere Datei zeigen lassen.
var settings_path: String = SETTINGS_PATH

var _sounds: Dictionary[StringName, SoundData] = {}
var _last_variant: Dictionary[StringName, int] = {}
var _last_start: Dictionary[StringName, int] = {}
var _volumes: Dictionary[StringName, float] = {}
var _flat_players: Array[AudioStreamPlayer] = []
var _place_players: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	for file: String in ResourceLoader.list_directory(SOUNDS_DIR):
		var sound := load(SOUNDS_DIR + file) as SoundData
		if sound != null:
			_sounds[StringName(sound.id)] = sound
	load_settings()
	var reactions := SoundReactions.new()
	reactions.name = "Reactions"
	add_child(reactions)


# ---------------------------------------------------------------------------------------------- Abspielen

func has_sound(id: StringName) -> bool:
	return _sounds.has(id)


func find(id: StringName) -> SoundData:
	return _sounds.get(id)


func all_ids() -> Array[StringName]:
	return _sounds.keys()


## Ohne Ort in der Welt: Oberfläche, Meldungen. pitch: 2 = eine Oktave höher (Gitarre).
func play(id: StringName, extra_db: float = 0.0, pitch: float = 1.0) -> void:
	var sound: SoundData = _next(id)
	if sound == null:
		return
	var player: AudioStreamPlayer = _free_flat_player()
	if player == null:
		return
	player.stream = _pick(sound)
	player.bus = sound.bus
	player.volume_db = sound.volume_db + extra_db
	player.pitch_scale = sound.pitch() * pitch
	player.play()
	played.emit(id)


## An einem Ort in der Welt. Zu weit weg wird gar nichts abgespielt.
func play_at(id: StringName, place: Vector3, extra_db: float = 0.0) -> void:
	var sound: SoundData = _sounds.get(id)
	if sound != null and not _is_heard(place, sound.reach):
		return
	sound = _next(id)
	if sound == null:
		return
	var player: AudioStreamPlayer3D = _free_place_player()
	if player == null:
		return
	player.stream = _pick(sound)
	prepare(player, sound)
	player.volume_db += extra_db
	player.pitch_scale = sound.pitch()
	player.global_position = place
	player.play()
	played.emit(id)


## Nach einer Pause abspielen (Donner nach dem Blitz).
func play_later(id: StringName, seconds: float) -> void:
	get_tree().create_timer(seconds).timeout.connect(play.bind(id))


## Stellt einen Lautsprecher in der Welt nach den Werten des Geräuschs ein.
func prepare(player: AudioStreamPlayer3D, sound: SoundData) -> void:
	player.bus = sound.bus
	player.volume_db = sound.volume_db
	player.unit_size = sound.full_volume_distance
	player.max_distance = sound.reach
	player.attenuation_filter_cutoff_hz = 9000.0  # Entferntes klingt etwas dumpfer


func _next(id: StringName) -> SoundData:
	if not _sounds.has(id):
		push_warning("Sounds: Geräusch «%s» fehlt in data/sounds/." % id)
		return null
	var now: int = Time.get_ticks_msec()
	if now - int(_last_start.get(id, -REPEAT_PAUSE_MS)) < REPEAT_PAUSE_MS:
		return null
	_last_start[id] = now
	return _sounds[id]


# Zufällige Variante, aber nicht dieselbe wie beim letzten Mal.
func _pick(sound: SoundData) -> AudioStream:
	var count: int = sound.streams.size()
	var last: int = _last_variant.get(StringName(sound.id), -1)
	var index: int = randi() % count
	if count > 1 and index == last:
		index = (index + 1) % count
	_last_variant[StringName(sound.id)] = index
	return sound.streams[index]


func _is_heard(place: Vector3, reach: float) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(place) < reach * reach


func _free_flat_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _flat_players:
		if not player.playing:
			return player
	if _flat_players.size() + _place_players.size() >= MAX_VOICES:
		return null
	var player := AudioStreamPlayer.new()
	add_child(player)
	_flat_players.append(player)
	return player


func _free_place_player() -> AudioStreamPlayer3D:
	for player: AudioStreamPlayer3D in _place_players:
		if not player.playing:
			return player
	if _flat_players.size() + _place_players.size() >= MAX_VOICES:
		return null
	var player := AudioStreamPlayer3D.new()
	add_child(player)
	_place_players.append(player)
	return player


# ---------------------------------------------------------------------------------------------- Lautstärke

func get_volume(bus: StringName) -> float:
	return _volumes.get(bus, 1.0)


## value: 0 (stumm) bis 1. Gilt sofort und wird gespeichert.
func set_volume(bus: StringName, value: float) -> void:
	_volumes[bus] = clampf(value, 0.0, 1.0)
	_apply_volume(bus)
	save_settings()
	volume_changed.emit()


## Dumpfer Klang, solange die Kamera unter Wasser ist.
func set_underwater(is_underwater: bool) -> void:
	for bus: StringName in MUFFLED_BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		if AudioServer.is_bus_effect_enabled(index, 0) != is_underwater:
			AudioServer.set_bus_effect_enabled(index, 0, is_underwater)


func load_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	for bus: StringName in BUSES:
		_volumes[bus] = clampf(float(file.get_value(SECTION, bus, BUSES[bus])), 0.0, 1.0)
		_apply_volume(bus)


func save_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)  # die Grafik-Einstellungen stehen in derselben Datei
	for bus: StringName in BUSES:
		file.set_value(SECTION, bus, _volumes[bus])
	file.save(settings_path)


func _apply_volume(bus: StringName) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(_volumes[bus]))
	AudioServer.set_bus_mute(index, _volumes[bus] <= 0.0)
