# Fangtest in der echten Welt (E-173): Kiwi rennt weg, der Zöllner rennt nach, und danach ist alles wieder wie vorher.
extends GutTest

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node
var _player: Player
var _hud: Hud


func before_all() -> void:
	Server.endless.enabled = false
	Server.reset()
	TestWorld.start()
	_main = MAIN.instantiate()
	add_child(_main)
	await wait_physics_frames(6)
	_player = _main.get_node("Player") as Player
	_hud = _main.get_node("HUD") as Hud


func after_all() -> void:
	remove_child(_main)
	_main.free()
	TestWorld.stop()
	Server.reset()
	Server.endless.enabled = true


func before_each() -> void:
	seed(7)


func after_each() -> void:
	Input.action_release(&"move_forward")
	Accessibility.relaxed = false
	_hud.close_panel()
	ChaseRound.stop_current()
	await wait_physics_frames(2)


# Startet die Runde und überspringt den Countdown.
func _start(id: String) -> ChaseRound:
	TestWorld.run(_player, TestWorld.get_setup(id))
	var chase: ChaseRound = ChaseRound.current
	chase.countdown = 0.01
	await wait_physics_frames(3)
	assert_eq(chase.phase, ChaseRound.Phase.PLAY)
	return chase


func _put_player(place: Vector3) -> void:
	_player.restore_transform(GameWorld.of(_player).ground_position(place, 0.05), 0.0)


# Der Zöllner steht still und schaut in diese Richtung, die Figur steht so weit davor.
func _face(chase: SmugglerRound, spot: Vector2, direction: Vector3, distance: float) -> void:
	chase.opponent.place_at(chase.place_of(spot), atan2(-direction.x, -direction.z))
	_put_player(chase.opponent.global_position + direction * distance)


func test_countdown_holds_the_player() -> void:
	TestWorld.run(_player, TestWorld.get_setup("hase"))
	var chase: ChaseRound = ChaseRound.current
	assert_eq(chase.phase, ChaseRound.Phase.COUNTDOWN)
	Input.action_press(&"move_forward")
	var before: Vector3 = _player.global_position
	await wait_physics_frames(20)
	assert_lt(_player.global_position.distance_to(before), 0.1, "vor dem Start steht man still")
	chase.countdown = 0.0
	await wait_physics_frames(30)
	assert_gt(_player.global_position.distance_to(before), 0.5, "danach geht es los")


func test_everything_is_as_before_afterwards() -> void:
	var usual: Npc = null
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == "npc_kiwi" and not npc.is_companion():
			usual = npc
	assert_not_null(usual)
	await _start("hase")
	assert_not_null(_player.stamina, "in der Runde zählt die Puste")
	assert_false(usual.visible, "Kiwi gibt es nicht zweimal")
	ChaseRound.stop_current()
	assert_null(ChaseRound.current)
	assert_null(_player.stamina, "sonst rennt man ohne Pause")
	assert_false(_player.waits_for_start)
	assert_true(usual.visible)
	await wait_physics_frames(2)
	assert_eq(_player.get_camera_rig().extra_fov, 0.0, "der Blick ist wieder normal weit")


func test_next_round_keeps_its_breath() -> void:
	await _start("hase")
	TestWorld.run(_player, TestWorld.get_setup("zoellner"))
	await wait_physics_frames(3)
	assert_true(ChaseRound.current is SmugglerRound)
	assert_not_null(_player.stamina, "die alte Runde nimmt der neuen nichts weg")


func test_hare_waits_then_runs_away() -> void:
	var chase := await _start("hase") as HareRound
	var place: Vector3 = chase.opponent.global_position
	await wait_physics_frames(40)
	assert_true(chase.is_resting)
	assert_lt(chase.opponent.global_position.distance_to(place), 0.3, "niemand ist nahe, Kiwi wartet")
	_put_player(chase.opponent.global_position + chase.opponent.facing() * 4.0)
	await wait_physics_frames(60)
	assert_false(chase.is_resting)
	assert_gt(chase.distance_to_opponent(), 7.0, "Kiwi rennt weg")


func test_hare_hears_less_from_behind() -> void:
	var chase := await _start("hase") as HareRound
	var distance: float = chase.config.hare_hears_walking * 0.8
	_put_player(chase.opponent.global_position + chase.opponent.facing() * distance)
	assert_true(chase.hears_player(), "von vorne gesehen")
	_put_player(chase.opponent.global_position - chase.opponent.facing() * distance)
	assert_false(chase.hears_player(), "von hinten angeschlichen")


func test_hare_stays_on_the_field() -> void:
	var chase := await _start("hase") as HareRound
	var farthest: float = 0.0
	for index: int in 12:
		_put_player(chase.opponent.global_position.lerp(chase.place_of(chase.data.center), 0.2) + Vector3(0.1, 0.0, 3.0))
		await wait_physics_frames(25)
		if ChaseRound.current != chase or chase.phase != ChaseRound.Phase.PLAY:
			break
		farthest = maxf(farthest, chase.opponent.global_position.distance_to(chase.place_of(chase.data.center)))
	assert_lt(farthest, chase.data.radius + 8.0)


func test_three_eggs_win_and_one_button_starts_again() -> void:
	var chase := await _start("hase") as HareRound
	for egg: int in chase.config.hare_catches:
		chase._head_start = 0.0
		_put_player(chase.opponent.global_position + Vector3(0.5, 0.0, 0.0))
		await wait_physics_frames(2)
		assert_eq(chase.eggs, egg + 1)
	assert_eq(chase.phase, ChaseRound.Phase.OVER)
	assert_true(chase.has_won)
	await wait_seconds(RoundDisplay.RESULT_DELAY + 0.4)
	var panel := _hud.get_open_panel() as RoundPanel
	assert_not_null(panel, "das Fenster mit dem Ergebnis")
	(panel.find_child("AgainButton", true, false) as Button).pressed.emit()
	assert_null(_hud.get_open_panel())
	assert_eq(ChaseRound.current, chase, "dieselbe Runde von vorne")
	assert_eq(chase.phase, ChaseRound.Phase.COUNTDOWN)
	assert_eq(chase.eggs, 0)


func test_closing_the_result_ends_the_round() -> void:
	var chase: ChaseRound = await _start("hase")
	chase.finish(false)
	await wait_seconds(RoundDisplay.RESULT_DELAY + 0.4)
	assert_true(_hud.get_open_panel() is RoundPanel)
	_hud.close_panel()  # wie Esc
	assert_null(ChaseRound.current)
	assert_null(_player.stamina)


func test_head_start_after_an_egg() -> void:
	var chase := await _start("hase") as HareRound
	_put_player(chase.opponent.global_position + Vector3(0.5, 0.0, 0.0))
	await wait_physics_frames(10)
	assert_eq(chase.eggs, 1, "nicht gleich alle auf einmal")


func test_officer_sees_only_what_he_can_see() -> void:
	var chase := await _start("zoellner") as SmugglerRound
	chase.process_mode = Node.PROCESS_MODE_DISABLED  # er soll stehen bleiben
	var open_field := Vector2(20, 62)
	_face(chase, open_field, Vector3.FORWARD, 10.0)
	await wait_physics_frames(2)
	assert_true(chase.sees_player(), "vor ihm auf der Wiese")
	_face(chase, open_field, Vector3.FORWARD, -10.0)
	await wait_physics_frames(2)
	assert_false(chase.sees_player(), "hinter seinem Rücken")
	_face(chase, open_field, Vector3.FORWARD, chase.config.sight_distance + 3.0)
	assert_false(chase.sees_player(), "zu weit weg")
	_face(chase, open_field, Vector3.FORWARD, 10.0)
	chase.is_hidden = true
	assert_false(chase.sees_player(), "im Gebüsch")
	_face(chase, open_field, Vector3.FORWARD, 2.0)
	assert_true(chase.sees_player(), "im Gebüsch, aber er steht davor")


func test_bales_block_the_view() -> void:
	var chase := await _start("zoellner") as SmugglerRound
	var bales: Vector3 = chase.place_of(chase.data.bales[2])
	chase.process_mode = Node.PROCESS_MODE_ALWAYS
	chase.set_physics_process(false)
	chase.opponent.set_physics_process(false)
	_put_player(bales + Vector3(0.0, 0.0, 1.9))
	chase.opponent.place_at(bales + Vector3(0.0, 0.0, -6.0), PI)
	await wait_physics_frames(3)
	assert_false(chase.sees_player(), "hinter den Heuballen")
	_put_player(bales + Vector3(4.0, 0.0, 1.9))
	await wait_physics_frames(3)
	assert_true(chase.sees_player(), "daneben")


func test_officer_catches_and_the_bundle_stays() -> void:
	var chase := await _start("zoellner") as SmugglerRound
	_face(chase, Vector2(20, 62), Vector3.FORWARD, 5.0)
	var warned_at: float = -1.0
	for frame: int in 360:
		await wait_physics_frames(1)
		if warned_at < 0.0 and chase.lanterns == 2:
			warned_at = chase.seconds
		if chase.bands < chase.config.bands:
			break
	assert_gt(warned_at, 0.0, "zuerst pfeift er")
	assert_gt(chase.seconds - warned_at, chase.config.whistle_seconds * 0.8, "danach bleibt Zeit, um loszurennen")
	assert_eq(chase.bands, chase.config.bands - 1, "ein Bändeli weg")
	assert_false(chase.has_bundle)
	await wait_physics_frames(5)
	assert_false(chase.has_bundle, "solange er danebensteht, bekommt man es nicht")
	assert_eq(chase.bands, chase.config.bands - 1, "er schnappt nicht gleich nochmals")
	_put_player(chase.place_of(chase.data.goal))
	await wait_physics_frames(3)
	assert_eq(chase.phase, ChaseRound.Phase.PLAY, "ohne Bündel zählt das Ziel nicht")
	chase.opponent.place_at(chase.place_of(chase.data.opponent_points[0]), 0.0)
	_put_player(chase._bundle.global_position)
	await wait_physics_frames(3)
	assert_true(chase.has_bundle, "jetzt schon")
	_put_player(chase.place_of(chase.data.goal))
	await wait_physics_frames(3)
	assert_true(chase.has_won)


func test_losing_all_bands_ends_the_round() -> void:
	var chase := await _start("zoellner") as SmugglerRound
	for band: int in chase.config.bands:
		chase._snatch()
	assert_eq(chase.phase, ChaseRound.Phase.OVER)
	assert_false(chase.has_won)


func test_out_of_sight_the_lanterns_go_out() -> void:
	var chase := await _start("zoellner") as SmugglerRound
	_face(chase, Vector2(20, 62), Vector3.FORWARD, 12.0)
	chase._think(true, 5.0)
	assert_eq(chase.lanterns, 2)
	_put_player(chase.place_of(chase.data.start))
	for second: int in ceili(chase.config.lose_seconds + chase.config.whistle_seconds) + 1:
		chase._chase(false, 1.0)
		if chase.lanterns < 2:
			break
	assert_eq(chase.lanterns, 1, "er sucht noch")
	for second: int in 60:
		chase._look_around(1.0)
		if chase.lanterns == 0:
			break
	assert_eq(chase.lanterns, 0, "und gibt auf")


func test_an_open_window_pauses_the_round() -> void:
	var chase: ChaseRound = await _start("hase")
	_hud.open_tests()
	var before: float = chase.seconds
	await wait_physics_frames(15)
	assert_eq(chase.seconds, before)
	_hud.close_panel()
	await wait_physics_frames(5)
	assert_gt(chase.seconds, before)


func test_walking_away_ends_the_round() -> void:
	var chase: ChaseRound = await _start("hase")
	_put_player(chase.place_of(chase.data.center + Vector2(0.0, chase.data.radius + ChaseRound.LEAVE_MARGIN + 5.0)))
	await wait_physics_frames(4)
	assert_null(ChaseRound.current)


func test_relaxed_slows_opponents_down() -> void:
	var chase: ChaseRound = await _start("hase")
	var usual: float = chase.pace(6.0)
	Accessibility.relaxed = true
	assert_lt(chase.pace(6.0), usual)


# Was in data/testing/rounds/ steht, muss ins Gelände passen: nichts in einem Baum, im Wasser oder in einer Wand.
func test_places_are_free() -> void:
	for id: String in ["hase", "zoellner"]:
		ChaseRound.stop_current()
		await wait_physics_frames(2)
		var data: RoundData = TestWorld.get_setup(id).round_data
		_player.restore_transform(GameWorld.of(_player).ground_position(Vector3(data.center.x, 0.0, data.center.y), 0.1), 0.0)
		await wait_physics_frames(30)
		var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
		for spot: Vector2 in [data.start, data.goal] + data.opponent_points + data.bushes + data.bales:
			if spot == Vector2.ZERO:
				continue
			var place: Vector3 = GameWorld.of(_player).ground_position(Vector3(spot.x, 0.0, spot.y))
			assert_lt(GameWorld.of(_player).water_depth_at(place), 0.0, "%s %s: trocken" % [id, spot])
			var query := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 0.9
			query.shape = ball
			query.transform = Transform3D(Basis.IDENTITY, place + Vector3.UP * 1.6)
			query.collision_mask = ChaseSteering.WORLD_LAYER
			for hit: Dictionary in space.intersect_shape(query):
				fail_test("%s %s: dort steht %s" % [id, spot, (hit["collider"] as Node).get_path()])
