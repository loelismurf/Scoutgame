# Streiche (E-174): an Haustüren (entwischt, erwischt, wiedergutmachen, Meisterstreich) und in der eigenen Gruppe.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
const FRIEND: int = 7
const HOMES: Array[String] = ["HausNordwest", "HausWest", "HausGasse", "HausSued"]
## Schneller als in Wirklichkeit: Die Bewohner brauchen sonst je Streich gut zehn Sekunden.
const HURRY: float = 3.0

var _main: Node
var _player: Player
var _friend: Node3D
var _state: PlayerState
var _pranks: PrankService
var _world: PrankWorld
var _door: PrankDoor


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_world = _main.get_node("PrankWorld")
	_pranks = Server.pranks
	_friend = Node3D.new()
	_friend.set_script(preload("res://tests/integration/helpers/still_figure.gd"))
	_main.add_child(_friend)
	Server.teleport_player(ME, WorldPosition.new(-48.0, 0.0, 114.0), 0.0)
	await wait_until(func() -> bool: return _doors().size() >= HOMES.size(), 20.0)


func after_all() -> void:
	Engine.time_scale = 1.0
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	_pranks.clear()
	Server.register_player(FRIEND, _friend)
	_state = Server.get_state(ME)
	_state.account_id = "acc_me"
	_state.allows_pranks = true
	_state.progression.stats.clear()
	_state.progression.week_counts.clear()
	Server.get_state(FRIEND).account_id = "acc_friend"
	Server.get_state(FRIEND).allows_pranks = true
	_door = _door_of("HausWest")
	await _stand(_door.step_place())


func after_each() -> void:
	Engine.time_scale = 1.0
	await wait_physics_frames(2)


func _doors() -> Array[Node]:
	return get_tree().get_nodes_in_group(PrankDoor.PRANK_DOORS)


func _door_of(house: String) -> PrankDoor:
	for door: PrankDoor in _doors():
		if door.get_parent().name == house:
			return door
	return null


func _stand(place: Vector3) -> void:
	var world: GameWorld = _main.get_node("World")
	Server.teleport_player(ME, WorldPosition.of(world.ground_position(place, 0.05)), 0.0)
	await wait_physics_frames(3)


# So weit vor der Tür (hinaus) und so weit daneben (rechts, von der Strasse aus gesehen).
func _spot(out: float, side: float = 0.0) -> Vector3:
	return _door.global_position - _door.global_basis.z * out + _door.global_basis.x * side


func _entry() -> Dictionary:
	return _pranks._doors.get(String(Client.path_of(_door)), {})


func _resident() -> PrankResident:
	return _entry().get("resident") as PrankResident


## Klingeln, an diese Stelle stehen und warten, bis es entschieden ist.
func _ring_and_wait_at(place: Vector3) -> void:
	assert_true(_pranks.request_play(ME, _door, "klingeln").ok, "klingeln")
	await _stand(place)
	Engine.time_scale = HURRY
	var is_out: bool = await wait_until(func() -> bool: return _resident() != null, 8.0)
	assert_true(is_out, "jemand kommt heraus")
	await wait_until(func() -> bool: return _resident() == null or _resident().phase >= PrankResident.Phase.HOME, 30.0)
	Engine.time_scale = 1.0


func test_homes_in_the_village_have_a_door() -> void:
	for house: String in HOMES:
		assert_not_null(_door_of(house), house)
	assert_null(_door_of("HausNordost"), "bei Tante Vreni nicht")
	assert_null(_door_of("Altersheim"), "beim Altersheim nicht")
	var world: GameWorld = _main.get_node("World")
	for door: PrankDoor in _doors():
		var place: Vector3 = door.step_place()
		assert_almost_eq(world.ground_position(place).y, place.y, 0.5, "%s: vor der Tür ist Boden" % door.get_parent().name)


func test_using_the_door_opens_the_window() -> void:
	var panel: PrankPanel = _main.get_node("HUD").find_child("PrankPanel", true, false)
	assert_false(panel.visible)
	_door.interact(_player)
	assert_true(panel.visible)
	assert_not_null(panel.find_child("klingeln", true, false))
	var cones: Button = panel.find_child("tannzapfen", true, false)
	assert_true(cones.disabled, "ohne Tannzapfen geht es nicht")
	(panel.find_child("klingeln", true, false) as Button).pressed.emit()
	assert_false(panel.visible, "das Fenster geht zu, damit man wegrennen kann")
	assert_false(_entry().is_empty(), "geklingelt")


func test_who_hides_far_away_gets_away() -> void:
	await _ring_and_wait_at(_spot(-40.0))
	assert_eq(_state.progression.get_stat(PrankService.STAT_DONE), 1)
	assert_eq(_state.progression.get_stat(PrankService.STAT_MASTER), 0, "zu weit weg für einen Meisterstreich")
	assert_eq(Client.get_pranks()["debt"], "")
	assert_false(_pranks.request_play(ME, _door, "klingeln").ok, "zu weit weg")
	await _stand(_door.step_place())
	assert_false(_pranks.request_play(ME, _door, "klingeln").ok, "das Haus hat Ruhe")


func test_who_watches_from_behind_the_corner_makes_a_master_prank() -> void:
	await _ring_and_wait_at(_spot(-2.5, 4.6))  # neben dem Haus, hinter der Vorderwand
	assert_eq(_state.progression.get_stat(PrankService.STAT_MASTER), 1)
	assert_eq(_state.progression.get_stat(PrankService.STAT_DONE), 1)


func test_who_stays_at_the_door_is_caught_and_makes_it_good() -> void:
	var xp: int = _state.progression.xp_total
	await _ring_and_wait_at(_spot(5.0))
	assert_eq(_state.progression.get_stat(PrankService.STAT_DONE), 0)
	assert_eq(_state.progression.xp_total - xp, GameData.pranks.reward_xp, "gleich viele XP wie beim Entwischen")
	assert_eq(Client.get_pranks()["debt"], String(Client.path_of(_door)))
	var other: PrankDoor = _door_of("HausNordwest")
	await _stand(other.step_place())
	assert_false(_pranks.request_play(ME, other, "klingeln").ok, "zuerst wiedergutmachen")
	assert_false(_pranks.request_make_good(ME, other).ok, "nur an der richtigen Tür")
	await _stand(_door.step_place())
	assert_true(_pranks.request_make_good(ME, _door).ok)
	await wait_seconds(GameData.get_prank("klingeln").make_good_seconds + 0.6)
	assert_eq(Client.get_pranks()["debt"], "")
	await _stand(other.step_place())
	assert_true(_pranks.request_play(ME, other, "klingeln").ok, "jetzt geht es wieder")


func test_cones_lie_at_the_door_until_somebody_sweeps() -> void:
	var prank: PrankData = GameData.get_prank("tannzapfen")
	assert_false(_pranks.request_play(ME, _door, prank.id).ok, "braucht Tannzapfen")
	_state.inventory.add(prank.item.id, prank.item_count)
	assert_true(_pranks.request_play(ME, _door, prank.id).ok)
	assert_eq(_door.shown_prank(), "", "erst wenn man fertig ist")
	await wait_seconds(prank.work_seconds + 0.6)
	assert_eq(_door.shown_prank(), prank.id)
	assert_eq(_state.inventory.count(prank.item.id), 0)
	await _stand(_spot(-40.0))
	Engine.time_scale = HURRY
	assert_true(await wait_until(func() -> bool: return _door.shown_prank().is_empty(), 40.0), "aufgewischt")
	assert_eq(_world._figures.size(), 0, "und wieder im Haus")


func test_who_walks_away_too_early_did_nothing() -> void:
	assert_true(_pranks.request_play(ME, _door, "zahnpasta").ok)
	assert_false(_pranks.request_play(ME, _door, "klingeln").ok, "eins nach dem anderen")
	await _stand(_spot(20.0))
	await wait_seconds(0.6)
	assert_true(_entry().is_empty())
	assert_true(_pranks._works.is_empty())


func test_the_figure_is_visible_and_speaks() -> void:
	assert_true(_pranks.request_play(ME, _door, "klingeln").ok)
	await _stand(_spot(-40.0))
	await wait_until(func() -> bool: return _resident() != null, 8.0)
	await wait_physics_frames(3)
	assert_eq(_world._figures.size(), 1)
	var figure: Npc = _world._figures.values()[0]
	assert_lt(figure.global_position.distance_to(_resident().global_position), 0.1)
	assert_true(figure.figure_text.speech in GameData.pranks.lines_come_out)
	assert_false(figure.is_in_group(Npc.GROUP), "keine Figur, mit der man sprechen kann")
	assert_gt((-_door.global_basis.z).dot(figure.global_basis.z), 0.3, "schaut aus dem Haus hinaus")
	assert_eq(Client.get_pranks()["danger"], 1)
	assert_not_null(_world.get_node_or_null(^"ChaseFeel"), "die Trommeln schlagen")


func test_leaving_the_game_ends_everything() -> void:
	assert_true(_pranks.request_play(ME, _door, "klingeln").ok)
	await wait_until(func() -> bool: return _resident() != null, 8.0)
	_pranks.clear()
	await wait_physics_frames(3)
	assert_eq(_world._figures.size(), 0)
	assert_eq(_world._bodies.size(), 0)


# ------------------------------------------------------------------------------------------------------------ Gruppe

func _group_up() -> void:
	Server.groups.clear()
	assert_true(Server.groups.request_invite(FRIEND, ME).ok)
	assert_true(Server.groups.request_answer(ME, true).ok)


func test_pranks_need_the_own_group() -> void:
	Server.groups.clear()
	_friend.global_position = _player.global_position + Vector3(0, 0, 1.5)
	assert_false(_pranks.request_friend(FRIEND, ME, "kuhglocke").ok, "nicht in derselben Gruppe")


func test_sneak_up_and_hang_a_bell() -> void:
	_friend.global_position = _player.global_position + Vector3(0, 0, 1.5)
	_group_up()
	# Ich schaue nach Norden (−Z), der Freund steht zuerst vor mir, dann hinter mir.
	_friend.global_position = _player.global_position - _forward() * -1.5
	assert_false(_pranks.request_friend(FRIEND, ME, "kuhglocke").ok, "von vorne sieht man ihn kommen")
	_friend.global_position = _player.global_position - _forward() * 6.0
	assert_false(_pranks.request_friend(FRIEND, ME, "kuhglocke").ok, "zu weit weg")
	_friend.global_position = _player.global_position - _forward() * 1.5
	assert_false(_pranks.request_friend(FRIEND, ME, "klingeln").ok, "ein Streich für Haustüren")
	assert_true(_pranks.request_friend(FRIEND, ME, "kuhglocke").ok)
	var wear: PrankWear = _player.get_visual().get_node(PlayerVisual.SKELETON_PATH).get_node_or_null(^"PrankWear")
	assert_not_null(wear, "hängt am Rücken")
	assert_false(_pranks.request_friend(FRIEND, ME, "zettel").ok, "einer aufs Mal")
	assert_false(Client.get_pranks()["knows"], "noch nichts gemerkt")
	_pranks.tick(GameData.pranks.tell_seconds + 0.1)
	assert_true(Client.get_pranks()["knows"])
	assert_true(_pranks.request_take_off(ME).ok)
	await wait_physics_frames(2)
	assert_eq(_world._wears.size(), 0)
	assert_false(_pranks.request_friend(FRIEND, ME, "zettel").ok, "danach ist eine Weile Ruhe")
	_pranks.tick(GameData.pranks.friend_rest_seconds + 0.1)
	assert_true(_pranks.request_friend(FRIEND, ME, "zettel").ok)
	_pranks.tick(GameData.pranks.wear_seconds + 0.1)
	assert_true(Client.get_prank_world()["worn"].is_empty(), "fällt von selbst ab")


func test_who_does_not_want_pranks_gets_none() -> void:
	_friend.global_position = _player.global_position - _forward() * 1.5
	_group_up()
	assert_true(_pranks.request_friend(FRIEND, ME, "schnauz").ok)
	assert_true(_pranks.request_allow(ME, false).ok)
	assert_true(Client.get_prank_world()["worn"].is_empty(), "sofort weg")
	_pranks.tick(GameData.pranks.friend_rest_seconds + 0.1)
	assert_false(_pranks.request_friend(FRIEND, ME, "schnauz").ok)
	var copy := PlayerState.new(99, 10)
	copy.load_from_dict(_state.to_dict())
	assert_false(copy.allows_pranks, "steht im Spielstand")


func _forward() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _player.get_yaw())


func test_strange_requests_are_refused() -> void:
	for args: Array in [[], ["play"], ["play", []], ["play", [1, 2]], ["play", [NodePath("World"), "klingeln"]], ["friend", ["a", "b"]], ["friend", [ME, "zettel"]],
			["friend", [12345, "zettel"]], ["make_good", [NodePath("../..")]], ["allow", [1]], ["take_off", []], ["nichts", []]]:
		var result: RequestResult = Client._run_action(ME, &"prank", args)
		assert_false(result.ok, str(args))


# ------------------------------------------------------------------------------------------------------------- Daten

func test_every_prank_is_complete() -> void:
	var skeleton: Skeleton3D = _player.get_visual().get_node(PlayerVisual.SKELETON_PATH)
	for prank: PrankData in GameData.get_pranks(PrankData.Target.HOUSE):
		assert_false(prank.make_good_text.is_empty(), prank.id)
		assert_true(FigureMoves.is_known(prank.work_move) and FigureMoves.is_known(prank.make_good_move), prank.id)
		assert_lte(prank.answer_seconds.x, prank.answer_seconds.y, prank.id)
	for prank: PrankData in GameData.get_pranks(PrankData.Target.PLAYER):
		assert_not_null(prank.prop, prank.id)
		assert_false(prank.found_text.is_empty(), prank.id)
		assert_gte(skeleton.find_bone(prank.bone), 0, prank.id)
	assert_eq(GameData.get_pranks(PrankData.Target.HOUSE).size() + GameData.get_pranks(PrankData.Target.PLAYER).size(), GameData._pranks.size())


func test_every_resident_has_something_to_say() -> void:
	assert_gt(GameData.pranks.residents.size(), 1)
	for what: StringName in [PrankResident.COME_OUT, PrankResident.SPOTTED, PrankResident.CAUGHT, PrankResident.LOST, PrankResident.UNSEEN, PrankResident.MASTER]:
		assert_false(_world.line_of(what, 99).is_empty(), what)


func test_homes_in_the_open_land_have_a_door_where_the_model_has_one() -> void:
	var data: WildlandData = load("res://data/world/wildland.tres")
	var homes: int = 0
	for house: VillageHouse in data.houses:
		if house.is_home:
			homes += 1
			assert_lt(absf(house.door_x), house.half_size.x, house.scene.resource_path)
	assert_gt(homes, 3)
