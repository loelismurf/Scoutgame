# Freizeit: Angeln vom Steg, Bogenschiessen und Musik am Feuer – Rechnung, Server und Bedienung der Figur.
extends GutTest

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")
const JETTY: Vector3 = Vector3(161.0, -2.2, 98.0)

var _main: Node
var _world: GameWorld
var _player: Player
var _config: LeisureConfig
var _wait_before: Vector2


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN.instantiate()
	add_child(_main)
	await wait_physics_frames(5)
	_world = _main.get_node("World") as GameWorld
	_player = _main.get_node("Player") as Player
	_config = GameData.leisure
	_wait_before = _config.bite_wait
	_config.bite_wait = Vector2(0.2, 0.2)


func after_all() -> void:
	_config.bite_wait = _wait_before
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(Server.LOCAL_PLAYER_ID)


func test_every_fish_can_bite_somewhere() -> void:
	assert_eq(GameData.get_all_fish().size(), 5)
	for fish: FishData in GameData.get_all_fish():
		assert_gt(fish.chance(3.0, 12.0, "sonnig"), 0.0, fish.id)
		assert_eq(fish.chance(0.1, 12.0, "sonnig"), 0.0, fish.id)
		assert_between(fish.keep_from, int(fish.length.x), int(fish.length.y), fish.id)
		assert_gt(fish.item.sell_price, 0, fish.id)
	var trout: FishData = GameData.get_fish("fish_trout")
	assert_gt(trout.chance(3.0, 6.0, "regen"), trout.chance(3.0, 12.0, "sonnig"), "Morgens bei Regen beissen Forellen besser")


func test_choice_follows_the_water() -> void:
	for step: int in 20:
		var shallow: FishData = LeisureService.choose_fish(0.7, 12.0, "sonnig", step / 20.0)
		assert_eq(shallow.id, "fish_perch", "Im flachen Wasser nur Egli")
	assert_null(LeisureService.choose_fish(0.2, 12.0, "sonnig", 0.5))


func test_fight_needs_reeling_and_yielding() -> void:
	for strength: float in [0.2, 0.95]:
		assert_eq(_fight(strength, func(fight: FishFight) -> bool: return fight.tension < 0.55), FishFight.Result.LANDED, "mit Gefühl")
		assert_eq(_fight(strength, func(_f: FishFight) -> bool: return true), FishFight.Result.SNAPPED, "immer ziehen")
	assert_eq(_fight(0.2, func(_f: FishFight) -> bool: return false), FishFight.Result.ESCAPED, "nie ziehen")


func _fight(strength: float, wants_reel: Callable) -> FishFight.Result:
	var fight := FishFight.new(_config, strength)
	for step: int in 60 * 60:
		var result: FishFight.Result = fight.advance(1.0 / 60.0, wants_reel.call(fight))
		if result != FishFight.Result.RUNNING:
			return result
	return FishFight.Result.RUNNING


func test_fishing_from_the_jetty() -> void:
	_player.restore_transform(JETTY, -PI * 0.5)  # Blick auf den See (Osten)
	await wait_physics_frames(30)
	assert_false(_player.fishing.is_active())
	assert_false((_player.fishing.get_node("Cursor") as Interactable).enabled, "Ohne Rute kein Hinweis")
	_state().inventory.add("angelrute", 1)
	await wait_physics_frames(30)
	assert_true((_player.fishing.get_node("Cursor") as Interactable).enabled, "Mit Rute am tiefen Wasser")
	_player.fishing.start()
	assert_true(await wait_until(func() -> bool: return _player.fishing.phase == Fishing.Phase.BITE, 4.0), "Biss")
	_player.fishing.press()
	assert_eq(_player.fishing.phase, Fishing.Phase.FIGHT)
	assert_false(Server.leisure.request_fish(Server.LOCAL_PLAYER_ID, "land", Vector3.ZERO).ok, "Nicht sofort gelandet")
	assert_true(await wait_until(_reel_with_feeling, 25.0), "Fisch gelandet")
	Input.action_release("interact")
	assert_eq(_state().progression.get_stat("fish_caught"), 1)
	assert_eq(_state().progression.get_stat("fish_species"), 1)
	assert_gt(_state().progression.get_stat("fish_length:" + String(_player.fishing.last_catch.id)), 0)
	var kept: int = _state().inventory.count(String(_player.fishing.last_catch.id))
	assert_eq(kept, 1 if _player.fishing.last_catch.kept else 0, "Kleine Fische schwimmen weiter")
	_player.fishing.stop()
	assert_false(_player.fishing.is_active())


func _reel_with_feeling() -> bool:
	if _player.fishing.phase != Fishing.Phase.FIGHT:
		return not _player.fishing.last_catch.is_empty()
	if _player.fishing.fight.tension < 0.5:
		Input.action_press("interact")
	else:
		Input.action_release("interact")
	return false


func test_no_fishing_on_land() -> void:
	_player.restore_transform(Vector3(0, 0.1, 0), 0.0)
	await wait_physics_frames(2)
	assert_eq(Fishing.find_spot(_world, _player.global_position, Vector3.FORWARD), Vector3.INF)
	_state().inventory.add("angelrute", 1)
	assert_false(Server.leisure.request_fish(Server.LOCAL_PLAYER_ID, "cast", _player.global_position).ok)
	assert_false(Server.leisure.request_fish(Server.LOCAL_PLAYER_ID, "hook", Vector3.ZERO).ok)


func test_archery_points_come_from_the_server() -> void:
	assert_eq(_config.points_for(Vector2.ZERO), 10)
	assert_eq(_config.points_for(Vector2(0.3, 0.0)), 6)
	assert_eq(_config.points_for(Vector2(2.0, 0.0)), 0)
	var hits: PackedVector2Array = []
	hits.resize(_config.arrows)
	assert_false(Server.leisure.request_archery(Server.LOCAL_PLAYER_ID, hits).ok, "Weit weg von der Scheibe")
	var stand := _world.find_child("Schiessstand1", true, false) as ArcheryRange
	_player.restore_transform(stand.global_position, stand.global_rotation.y)
	assert_true(Server.leisure.request_archery(Server.LOCAL_PLAYER_ID, hits).ok)
	assert_eq(_state().progression.get_stat("archery_best"), 10 * _config.arrows)
	assert_true(_state().progression.has_badge("bogen_36"))
	assert_false(Server.leisure.request_archery(Server.LOCAL_PLAYER_ID, hits.slice(1)).ok, "Falsche Anzahl Pfeile")


func test_archery_panel_shoots_a_round() -> void:
	var stand := _world.find_child("Schiessstand1", true, false) as ArcheryRange
	Events.archery_requested.emit(stand)
	await wait_physics_frames(3)
	var panel := _main.find_child("ArcheryPanel", true, false) as ArcheryPanel
	assert_true(panel.visible)
	var middle: Vector2 = stand.offset_of_ray(stand.to_global(Vector3(0, 1.5, 0)), stand.to_global(Vector3(0, 1.5, 0)).direction_to(stand.bullseye.global_position))
	assert_lt(middle.length(), 0.01, "Blick auf die Mitte trifft die Mitte")
	for shot: int in _config.arrows:
		panel.shoot(Vector2(0.3, 0.0))
	assert_true(panel.is_round_over())
	(_main.find_child("HUD", true, false) as Hud).close_panel()
	await wait_physics_frames(2)
	assert_eq(_main.get_viewport().get_camera_3d().get_parent().get_parent().name, &"CameraRig", "Kamera wieder bei der Figur")


func test_songs_are_playable() -> void:
	assert_eq(GameData.get_all_songs().filter(func(song: SongData) -> bool: return not song.in_songbook).size(), 5, "Grundlieder")
	for song: SongData in GameData.get_all_songs():
		var last: float = -1.0
		for note: Vector3 in song.notes:
			assert_gt(note.x, last, song.id)
			assert_between(int(note.y), 0, SongBoard.STRING_COUNT - 1, song.id)
			assert_between(int(note.z), 0, 12, song.id)
			last = note.x
		var play := SongPlay.new(song, _config)
		for index: int in song.notes.size():
			play.time = song.seconds_of(index)
			assert_eq(play.strike(int(song.notes[index].y)), index, song.id)
		assert_eq(play.share(), 1.0, song.id)
	var late := SongPlay.new(GameData.get_song("funken"), _config)
	late.time = 0.5
	assert_eq(late.strike(0), -1, "Zu spät zählt nicht")


func test_music_needs_a_fire_and_a_guitar() -> void:
	var song: SongData = GameData.get_song("funken")
	_player.restore_transform(Vector3(40, 0.5, 40), 0.0)
	assert_false(Server.leisure.request_song(Server.LOCAL_PLAYER_ID, song.id, song.notes.size()).ok, "Mitten auf der Wiese")
	var spot := _world.find_child("Leihgitarre", true, false) as Node3D
	_player.restore_transform(spot.global_position + Vector3(0, 0.1, -0.8), 0.0)
	assert_false(Server.leisure.request_song(Server.LOCAL_PLAYER_ID, song.id, 2).ok, "Zu wenig getroffen")
	assert_true(Server.leisure.request_song(Server.LOCAL_PLAYER_ID, song.id, song.notes.size()).ok)
	assert_eq(_state().progression.get_stat("songs_learned"), 1)
	var fresh := PlayerState.new(99, 10)
	assert_false(LeisureService.may_play_music(fresh, false, true), "Fremdes Feuer ohne Gitarre")
	fresh.inventory.add("gitarre", 1)
	assert_true(LeisureService.may_play_music(fresh, false, true))
