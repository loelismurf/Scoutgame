# Geräusche: Daten vollständig, Umgebung passt zu Ort und Wetter, Schläge klingen beim Aufprall und zählen erst dann.
extends GutTest

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")
const SETTINGS: String = "user://test_sound_settings.cfg"

var _main: Node
var _world: GameWorld
var _player: Player
var _ambience: Ambience


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN.instantiate()
	add_child(_main)
	await wait_physics_frames(5)
	_world = _main.get_node("World") as GameWorld
	_player = _main.get_node("Player") as Player
	_ambience = _world.find_child("Ambience", true, false) as Ambience
	(_world.get_node("Clock") as WorldClock).paused = true


func after_all() -> void:
	Sounds.settings_path = Sounds.SETTINGS_PATH
	Sounds.load_settings()
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _listen_at(place: Vector3, hour: float, weather: String) -> void:
	var clock := _world.get_node("Clock") as WorldClock
	clock.set_time(1, hour)
	clock.force_weather(weather)
	_ambience.listen(place)


func test_every_sound_is_complete() -> void:
	assert_gt(Sounds.all_ids().size(), 50)
	for id: StringName in Sounds.all_ids():
		var sound: SoundData = Sounds.find(id)
		assert_gt(sound.streams.size(), 0, id)
		assert_false(sound.streams.has(null), id)
		assert_ne(AudioServer.get_bus_index(sound.bus), -1, "%s: Bus «%s»" % [id, sound.bus])


func test_named_sounds_exist() -> void:
	var names: Array = FigureMoves.SOUNDS.values() + SoundReactions.ON_SUCCESS.values() + SoundPanel.SAMPLES.values() \
		+ Ambience.BEDS + Ambience.SHORES + Ambience.CONFIG.forest_birds.keys() + Ambience.CONFIG.open_land_birds.keys()
	for item: ItemData in GameData.get_all_items():
		if not item.work_sound.is_empty():
			names.append(item.work_sound)
	for id: StringName in names:
		assert_true(Sounds.has_sound(id), id)


func test_beds_loop() -> void:
	for id: StringName in Ambience.BEDS + Ambience.SHORES + [&"fire", &"waterfall"]:
		assert_ne((Sounds.find(id).streams[0] as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s läuft als Schleife" % id)


func test_ambience_follows_place_and_weather() -> void:
	var meadow: Vector3 = _world.ground_position(Vector3(0, 0, 60), 1.6)
	_listen_at(meadow, 12.0, "sonnig")
	assert_gt(_ambience.wanted_level(&"wind"), 0.0)
	assert_eq(_ambience.wanted_level(&"rain"), 0.0)
	assert_eq(_ambience.wanted_level(&"crickets"), 0.0, "am Tag keine Grillen")
	_listen_at(meadow, 23.0, "sonnig")
	assert_gt(_ambience.wanted_level(&"crickets"), 0.0)
	_listen_at(meadow, 12.0, "regen")
	assert_gt(_ambience.wanted_level(&"rain"), 0.0)
	_listen_at(_world.ground_position(Vector3(46, 0, 5), 1.6), 12.0, "sonnig")
	assert_eq(_ambience.wanted_level(&"stream"), 1.0, "am Tannbach")
	_listen_at(Vector3(0, StoryInstances.ALTITUDE, 0), 12.0, "regen")
	assert_eq(_ambience.wanted_level(&"rain"), 0.0, "in Räumen hört man keinen Regen")


func test_volume_is_kept_next_to_graphics_settings() -> void:
	Sounds.settings_path = SETTINGS
	var file := ConfigFile.new()
	file.set_value("graphics", "profile", "mittel")
	file.save(SETTINGS)
	Sounds.set_volume(&"Music", 0.35)
	Sounds.load_settings()
	assert_almost_eq(Sounds.get_volume(&"Music"), 0.35, 0.001)
	file = ConfigFile.new()
	file.load(SETTINGS)
	assert_eq(file.get_value("graphics", "profile"), "mittel", "Grafik bleibt stehen")
	Sounds.set_volume(&"Music", 0.0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))


func test_strike_counts_on_impact() -> void:
	var step: HarvestStep = (load("res://data/harvest/baum.tres") as HarvestData).first_step
	Client.get_state().inventory.add("beil", 1)
	await wait_physics_frames(30)
	var strikes: Array[int] = [0]
	watch_signals(Sounds)
	_player.work_on(step, _player.global_position + Vector3(1, 0, 0), func() -> void: strikes[0] += 1)
	assert_eq(strikes[0], 0, "zuerst holt die Figur aus")
	await wait_seconds(0.25)
	assert_eq(strikes[0], 0)
	await wait_seconds(0.35)
	assert_eq(strikes[0], 1, "beim Aufprall zählt der Schlag")
	assert_signal_emitted_with_parameters(Sounds, "played", [&"chop_wood"])
	assert_gt(_player.get_facing_direction().dot(Vector3.RIGHT), 0.9, "die Figur schaut zum Baum")


func test_walking_away_cancels_the_strike() -> void:
	var step: HarvestStep = (load("res://data/harvest/baum.tres") as HarvestData).first_step
	var strikes: Array[int] = [0]
	_player.work_on(step, _player.global_position + Vector3.RIGHT, func() -> void: strikes[0] += 1)
	Input.action_press("move_forward")
	await wait_seconds(0.8)
	Input.action_release("move_forward")
	assert_eq(strikes[0], 0)
