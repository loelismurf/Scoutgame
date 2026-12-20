# Welt füllen: Entdeckungsorte (data/discoveries/, DiscoverySpot) und Sammelstellen in der ganzen Welt.
# Im echten Spiel: Die Figur wird an die Orte versetzt, der Server vergibt Erfahrung und Abzeichen.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
## So viele Zonen (von 16) sollen mindestens Inhalte haben – die Welt soll überall bespielt sein.
const MIN_ZONES_WITH_DISCOVERIES: int = 8
const MIN_ZONES_WITH_GATHER_POINTS: int = 8
## Steiler als so steht keine Sammelstelle (die Figur soll bequem hinkommen).
const MAX_GATHER_SLOPE: float = 35.0

var _main: Node
var _player: Player
var _world: GameWorld


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_world = _main.get_node("World") as GameWorld
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _spots() -> Array[DiscoverySpot]:
	var result: Array[DiscoverySpot] = []
	for node: Node in get_tree().get_nodes_in_group(DiscoverySpot.GROUP):
		result.append(node as DiscoverySpot)
	return result


func _spot(discovery_id: String) -> DiscoverySpot:
	for spot: DiscoverySpot in _spots():
		if spot.discovery.id == discovery_id:
			return spot
	return null


func _visit(target: Vector3) -> void:
	_player.global_position = target + Vector3(0, 0.5, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(6)


func _zone_count(positions: Array[Vector3]) -> int:
	var zones: Dictionary = {}
	for position: Vector3 in positions:
		zones[_world.streamer.world_data.zone_of(position)] = true
	return zones.size()


# Flachste Stelle an der Sammelstelle oder 1,5 m daneben – dort steht die Figur beim Sammeln.
func _flattest_slope_nearby(sampler: TerrainSampler, position: Vector3) -> float:
	var slope: float = sampler.slope_degrees_at(position.x, position.z)
	for offset: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		slope = minf(slope, sampler.slope_degrees_at(position.x + offset.x, position.z + offset.y))
	return slope


func test_1_every_discovery_has_one_spot_and_complete_data() -> void:
	var discoveries: Array[DiscoveryData] = GameData.get_all_discoveries()
	assert_gte(discoveries.size(), 10, "mindestens zehn Entdeckungsorte")
	for discovery: DiscoveryData in discoveries:
		assert_false(discovery.display_name.is_empty(), "%s: hat einen Namen" % discovery.id)
		assert_false(discovery.description.is_empty(), "%s: hat einen Text" % discovery.id)
		assert_gt(discovery.reward_xp, 0, "%s: gibt Erfahrung" % discovery.id)
		assert_between(discovery.reward_skills.size(), 1, 3, "%s: 1–3 Fähigkeiten" % discovery.id)
		for skill_id: String in discovery.reward_skills:
			assert_not_null(GameData.get_skill(skill_id), "%s: Fähigkeit %s existiert" % [discovery.id, skill_id])
		var count: int = _spots().filter(func(spot: DiscoverySpot) -> bool: return spot.discovery == discovery).size()
		assert_eq(count, 1, "%s: genau ein Ort in der Welt" % discovery.id)


func test_2_content_is_spread_over_the_world() -> void:
	var spot_positions: Array[Vector3] = []
	for spot: DiscoverySpot in _spots():
		spot_positions.append(spot.global_position)
	assert_gte(_zone_count(spot_positions), MIN_ZONES_WITH_DISCOVERIES, "Entdeckungsorte in vielen Zonen")
	var sampler: TerrainSampler = _world.streamer.sampler
	var gather_positions: Array[Vector3] = []
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		var position: Vector3 = point.global_position
		gather_positions.append(position)
		assert_false(sampler.is_under_lake(position.x, position.z, sampler.height_at(position.x, position.z), 0.2),
			"%s liegt nicht im See" % point.name)
		assert_lt(_flattest_slope_nearby(sampler, position), MAX_GATHER_SLOPE,
			"%s: daneben kann man stehen (kein zu steiler Hang)" % point.name)
	assert_gte(_zone_count(gather_positions), MIN_ZONES_WITH_GATHER_POINTS, "Sammelstellen in vielen Zonen")


func test_3_first_visit_gives_xp_and_banner_once() -> void:
	var spot: DiscoverySpot = _spot("hochsitz")
	assert_not_null(spot)
	var notices: Array[String] = []
	var banners: Array[DiscoveryData] = []
	var collect_notice := func(_id: int, text: String) -> void: notices.append(text)
	var collect_banner := func(discovery: DiscoveryData) -> void: banners.append(discovery)
	Server.player_notified.connect(collect_notice)
	Client.discovered.connect(collect_banner)
	var xp_before: int = _state().progression.xp_total

	await _visit(spot.global_position)
	assert_eq(_state().progression.get_stat("discovery:hochsitz"), 1, "Hochsitz entdeckt")
	assert_eq(_state().progression.xp_total, xp_before + spot.discovery.reward_xp, "Erfahrung gutgeschrieben")
	assert_has(notices, "Entdeckt: Alter Hochsitz")
	assert_eq(banners, [spot.discovery] as Array[DiscoveryData], "Banner «Entdeckt!»")

	await _visit(Vector3(0, 0, 8))  # weggehen …
	await _visit(spot.global_position)  # … und wiederkommen
	assert_eq(_state().progression.xp_total, xp_before + spot.discovery.reward_xp, "zählt nur einmal")
	assert_eq(banners.size(), 1, "kein zweites Banner")
	Server.player_notified.disconnect(collect_notice)
	Client.discovered.disconnect(collect_banner)


func test_4_server_checks_the_position() -> void:
	await _visit(Vector3(0, 0, 8))
	var result: RequestResult = Server.request_discover(PLAYER_ID, _spot("storchennest"))
	assert_false(result.ok, "aus der Ferne wird nichts entdeckt")
	assert_eq(_state().progression.get_stat("discovery:storchennest"), 0)


func test_5_all_places_give_the_explorer_badges() -> void:
	for spot: DiscoverySpot in _spots():
		await _visit(spot.global_position)
		assert_eq(_state().progression.get_stat("discovery:" + spot.discovery.id), 1,
			"%s ist erreichbar und wird entdeckt" % spot.discovery.id)
	assert_eq(_state().progression.get_stat("discoveries"), GameData.get_all_discoveries().size())
	assert_true(_state().progression.has_badge("entdecker"), "Abzeichen «Entdecker»")
	assert_true(_state().progression.has_badge("tannental_kenner"), "Abzeichen «Tannental-Kenner»")


func test_6_badge_for_all_places_matches_the_number_of_places() -> void:
	assert_eq(GameData.get_badge("tannental_kenner").amount, GameData.get_all_discoveries().size(),
		"wer einen Ort ergänzt, passt auch das Abzeichen an")
