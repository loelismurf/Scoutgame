# Effekte in der Welt: Spuren nur im weichen Boden, kurze Effekte räumen sich weg, Regenringe, Feuer, Rauch und Wolken.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const EFFECTS_DIR: String = "res://scenes/effects/"
## Waldboden neben dem Weg, Dorfplatz und Weg im Westen des Falkennests.
const FOREST: Vector3 = Vector3(-41.5, 0, -18.0)
const PLAZA: Vector3 = Vector3(5, 0, 110)

var _main: Node
var _world: GameWorld
var _player: Player
var _clock: WorldClock
var _effects: EffectLayer


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	_clock = _main.get_node("World/Clock")
	_effects = _world.get_node("Effects")
	_clock.paused = true
	_clock.set_time(0, 11.0)
	await wait_physics_frames(10)


func after_all() -> void:
	_clock.forced_weather = null
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _stand_at(place: Vector3) -> void:
	_player.restore_transform(_world.ground_position(place, 0.1), 0.0)
	_player.reset_physics_interpolation()
	await wait_physics_frames(20)


func _bursts() -> int:
	var count: int = 0
	for child: Node in _effects.get_children():
		if child is GPUParticles3D and (child as GPUParticles3D).one_shot:
			count += 1
	return count


func test_every_effect_scene_loads() -> void:
	var count: int = 0
	for file: String in ResourceLoader.list_directory(EFFECTS_DIR):
		var effect: Node = (load(EFFECTS_DIR + file) as PackedScene).instantiate()
		assert_true(effect is Node3D, file)
		effect.free()
		count += 1
	assert_gt(count, 5, "Effekte gefunden")


func test_burst_appears_and_cleans_up() -> void:
	await _stand_at(PLAZA)
	await wait_seconds(3.0)  # der Staub vom Landen ist weg
	var before: int = _bursts()
	_effects.burst(EffectLayer.SPARKS, _player.global_position)
	assert_eq(_bursts(), before + 1, "Funken sind da")
	_effects.burst(EffectLayer.SPARKS, _player.global_position + Vector3.RIGHT * 500.0)
	assert_eq(_bursts(), before + 1, "weit weg lohnt sich kein Effekt")
	await wait_seconds(3.0)
	assert_eq(_bursts(), before, "und wieder weg")


func test_only_soft_ground_keeps_tracks() -> void:
	var sampler: TerrainSampler = _world.streamer.sampler
	assert_true(sampler.is_soft_ground(FOREST.x, FOREST.z, 0.0), "Waldboden")
	assert_false(sampler.is_soft_ground(PLAZA.x, PLAZA.z, 0.0), "Pflaster")
	assert_true(sampler.is_soft_ground(0, 0, sampler.data.snow_height + 1.0), "Schnee")


func test_walking_leaves_footprints_in_the_forest() -> void:
	await _stand_at(FOREST)
	var steps: StepEffects = _step_effects()
	assert_not_null(steps, "Figur hat Schritt-Effekte")
	var before: int = _effects.tracks.next_index()
	await _walk(steps, FOREST)
	assert_gt(_effects.tracks.next_index(), before, "Spuren im Waldboden")
	await _stand_at(PLAZA)
	before = _effects.tracks.next_index()
	await _walk(steps, PLAZA)
	assert_eq(_effects.tracks.next_index(), before, "keine Spuren auf dem Pflaster")


func _step_effects() -> StepEffects:
	return _player.find_children("*", "StepEffects", true, false).front() as StepEffects


# Führt die Schritte einer Figur an diesem Ort nach (ohne Tasten: der Ort wird von Hand weitergeschoben).
func _walk(steps: StepEffects, from: Vector3) -> void:
	var walker := Node3D.new()
	_world.add_child(walker)
	var figure: Node3D = steps.figure
	steps.figure = walker
	for i: int in 60:
		walker.global_position = _world.ground_position(from + Vector3(0, 0, -0.06 * i))
		await wait_physics_frames(1)
	steps.figure = figure
	walker.queue_free()


func test_rain_draws_rings() -> void:
	await _stand_at(PLAZA)
	_clock.force_weather("sonnig")
	var before: int = _effects.rings.next_index()
	await wait_seconds(0.5)
	assert_eq(_effects.rings.next_index(), before, "ohne Regen keine Ringe")
	_clock.force_weather("regen")
	await wait_seconds(0.5)
	assert_ne(_effects.rings.next_index(), before, "Ringe im Regen")
	_clock.force_weather("sonnig")


func test_path_surface_matches_the_drawn_path() -> void:
	# Mitten auf den Wegen: die Schuhe stehen nie unter dem Boden und nie auffällig hoch in der Luft.
	for path: TerrainPath in _world.streamer.world_data.paths:
		if path.is_water or _world.streamer.sampler.data.ground_layer_index(path.swatch) < 0:
			continue
		for i: int in path.points.size() - 1:
			var place: Vector2 = path.points[i].lerp(path.points[i + 1], 0.37)
			assert_between(_world.streamer.path_lift_at(place.x, place.y), 0.0, 0.6, "%s, Stück %d" % [path.name, i])


func test_fire_and_chimneys_are_in_the_world() -> void:
	var bowl: Node = _world.get_node("Interactables/Feuerschale")
	assert_not_null(bowl.get_node("Glow").find_child("*", true, false), "Feuerschale hat Flammen")
	Server.get_state(Server.LOCAL_PLAYER_ID).quest_log.load_from_dict({"completed": ["main_1_5"]})  # vorher ist sie verwittert
	var was_lit: bool = bowl.is_lit
	bowl._on_interactable_interacted(null)
	assert_eq((bowl.get_node("Glow") as Node3D).visible, not was_lit, "Flammen gehen an und aus")
	bowl._on_interactable_interacted(null)


func test_more_clouds_in_bad_weather() -> void:
	var clouds: CloudLayer = _world.get_node("Clouds")
	var material := clouds.material_override as ShaderMaterial
	var sky: SkyController = _world.get_node("Sky")
	_clock.force_weather("sonnig")
	sky.update_now()
	var fair: float = material.get_shader_parameter(&"cover")
	_clock.force_weather("bewoelkt")
	for i: int in 200:
		sky.update_now()
		await wait_physics_frames(1)
	assert_gt(float(material.get_shader_parameter(&"cover")), fair, "mehr Wolken bei Bewölkung")
	_clock.force_weather("sonnig")


func test_tracks_lead_to_the_search_site() -> void:
	assert_true((load("res://data/story/endless/plots/spurensuche.tres") as StoryPlotData).shows_tracks)
	var sites: StorySites = _main.find_children("*", "StorySites", true, false).front()
	var root := Node3D.new()
	sites.add_child(root)
	root.global_position = _world.ground_position(FOREST)
	sites._lay_tracks(root, root.global_position)
	var marks: GroundMarks = root.get_node("Tracks")
	assert_eq(marks.multimesh.instance_count, StorySites.TRACK_STEPS)
	assert_eq(marks.next_index(), 0, "alle Spuren gelegt")
	root.free()
