# Die Taufe am letzten Abend eines Lagers (E-144): im eigenen Lager, vom Lagerfeuer bis zum Abbau.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const TEMPLATE: String = "wochenendlager_falkennest"
const MEADOW := Vector2(23.5, 47)

var _main: Node
var _player: Player


func before_each() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_state().account_id = "aaaaaaaa-0000-4000-8000-000000000001"
	await wait_physics_frames(6)


func after_each() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _quests() -> QuestLog:
	return _state().quest_log


func _world() -> GameWorld:
	return _main.get_node("World")


# Ein Lager auf der Zeltwiese, in dem nur noch der letzte Programmpunkt fehlt.
func _start_camp() -> void:
	var camp: CampState = _state().camp
	var template: CampTemplate = GameData.get_camp_template(TEMPLATE)
	camp.start_planning(template)
	camp.set_program(template.suggested_program)
	camp.block_index = camp.program.size() - 1
	camp.set_phase(CampState.RUNNING)
	Server.camps.resume(PLAYER_ID)
	var middle: Vector3 = _world().ground_position(Vector3(MEADOW.x, 0, MEADOW.y))
	_player.global_position = middle + Vector3(0, 0.1, -13)
	await wait_physics_frames(3)
	assert_true(Server.request_build(PLAYER_ID, "lagerplatz", Transform3D(Basis(), middle)).ok)


# Den letzten Programmpunkt (Nachtwanderung) abkürzen.
func _finish_program() -> void:
	var location: Node3D = _site().get_node("AussichtLocation")
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.LOCATION_REACHED, (location as QuestLocation).location_id))
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.NPC_TALKED, "npc_ayla"))
	await wait_process_frames(3)


func _site() -> CampSite:
	return get_tree().get_first_node_in_group(CampSite.GROUP)


func _place() -> BaptismSite:
	return get_tree().get_first_node_in_group(BaptismSite.GROUP)


func _go_to(target: Node3D) -> void:
	_player.stand_up()
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _use(target: Node3D) -> RequestResult:
	await _go_to(target)
	return Server.request_interact(PLAYER_ID, target.get_node("Interactable") as Interactable)


func _finish_film() -> Cutscene:
	(_main.get_node("HUD") as Hud).close_panel()
	await wait_process_frames(3)
	var film := _main.get_node_or_null("StoryScene") as Cutscene
	assert_not_null(film, "eine Filmszene läuft")
	return film


func test_the_whole_evening() -> void:
	await _start_camp()
	assert_null(_place(), "vorher verrät nichts die Überraschung")
	await _finish_program()
	assert_eq(_state().camp.phase, CampState.RUNNING, "vor dem Abbau kommt noch etwas")
	assert_true(_quests().is_active("camp_taufe"))
	var place: BaptismSite = _place()
	assert_not_null(place, "der Server stellt den Taufplatz auf")
	var way: Vector3 = place.global_position - _site().global_position
	assert_almost_eq(Vector2(way.x, way.z).length(), GameData.camp_rules.baptism_distance, 0.1)
	assert_gt(place.global_basis.z.normalized().dot(-way.normalized()), 0.95, "+Z zeigt zum Lager")
	assert_false(place.get_node("Taufkreis").visible, "noch dunkel")

	var luca := _site().get_node("Leitung") as Npc
	var seat := _site().get_node("Sitz1") as RestSpot
	await _go_to(seat)
	(seat.get_node("Interactable") as Interactable).interact(_player)
	assert_true(_player.is_sitting(), "man sitzt am Lagerfeuer")
	assert_eq(_quests().get_step("camp_taufe"), 1)
	assert_true(luca.is_visible_in_tree(), "niemand verschwindet, solange man noch liest")
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
	clock.set_time(2, 14.0)
	var film: Cutscene = await _finish_film()
	assert_false(luca.is_visible_in_tree(), "im Schwarzbild wird umgebaut")
	assert_true(place.get_node("Taufkreis").visible, "das Ratsfeuer brennt")
	film.finish()
	var night: StoryNight = place.get_node("Nacht/Himmel")
	night.hours_per_second = 1000.0
	await wait_process_frames(3)
	assert_almost_eq(clock.shown_hour(), night.hour, 0.05, "schon im Lager ist es Nacht")
	assert_almost_eq(clock.hour(), 14.0, 0.2, "die Uhr der Welt läuft normal weiter")

	assert_false((await _use(place.get_node("Taufkreis/Becher"))).ok, "zuerst die Fackeln")
	for word: String in ["Mut", "Achtsamkeit", "Freundschaft"]:
		assert_false(place.get_node("Flamme" + word).visible)
		assert_true((await _use(place.get_node("Fackel" + word + "/Anzuenden"))).ok, word)
		assert_true(place.get_node("Flamme" + word).visible, "die Fackel brennt")
	assert_true((await _use(place.get_node("Taufkreis/Becher"))).ok)
	var eule: Npc = place.get_node("Runde/Eule")
	assert_false((_world().get_node("Interactables/Eule") as Npc).visible, "die Eule ist hier und nicht beim Heim")
	await _go_to(eule)
	var talk: TalkResult = Server.request_talk(PLAYER_ID, eule)
	assert_true(talk.choose_pfadiname, "die Eule bietet die Namenswahl an")
	assert_true(talk.offers.is_empty(), "keine Nebenaufgaben mitten in der Taufe")
	assert_false(Server.request_choose_pfadiname(PLAYER_ID, "Superman").ok, "nur Namen aus der Liste")
	assert_true(Server.request_choose_pfadiname(PLAYER_ID, "Kompass").ok)
	film = await _finish_film()
	assert_eq((film.get("_text") as Label).text, "«Kompass!», ruft die Eule in die Nacht.")
	film.finish()
	await wait_process_frames(2)
	assert_true(place.get_node("Jubel").visible, "alle jubeln")
	eule = place.get_node("Jubel/Eule")
	await _go_to(eule)
	Server.request_talk(PLAYER_ID, eule)
	assert_true(_quests().is_completed("camp_taufe"))
	assert_true(_state().progression.has_badge("pfadiname"), "Abzeichen «Pfadiname»")
	assert_false(Server.request_choose_pfadiname(PLAYER_ID, "Luchs").ok, "nur einmal")
	assert_eq(_state().camp.phase, CampState.TEARDOWN, "jetzt wird abgebaut")
	assert_true(_quests().is_active("camp_abbau"))
	assert_true(place.get_node("Taufkreis").visible, "man darf am Feuer bleiben")

	await _go_to(_site().get_node("Aufraeumen"))
	get_tree().call_group(StoryPresence.GROUP, &"refresh")
	await wait_process_frames(4)
	assert_false(place.get_node("Taufkreis").visible, "wer ins Lager zurückgeht, lässt die Nacht hinter sich")
	assert_eq(clock.scene_offset, 0.0, "und es ist wieder so hell wie überall")
	assert_true((_site().get_node("Hilfe") as Npc).visible)
	assert_true((await _use(_site().get_node("Zelte"))).ok)
	assert_true((await _use(_site().get_node("Aufraeumen"))).ok)
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.NPC_TALKED, "npc_luca"))
	await wait_process_frames(3)
	assert_eq(_state().camp.phase, "", "Lager abgeschlossen")
	assert_null(_place(), "auch der Taufplatz ist weg")
	assert_true((_world().get_node("Interactables/Eule") as Npc).visible)


func test_who_has_a_name_goes_straight_to_the_teardown() -> void:
	_state().pfadiname = "Luchs"
	await _start_camp()
	await _finish_program()
	assert_eq(_state().camp.phase, CampState.TEARDOWN)
	assert_null(_place())
	assert_false(_quests().is_active("camp_taufe"))


func test_the_evening_survives_saving_and_moving() -> void:
	await _start_camp()
	await _finish_program()
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, "camp_lagerfeuer"))
	var spot: Vector3 = _place().global_position
	var saved: Dictionary = _state().to_dict()
	Server.camps.leave(PLAYER_ID)
	await wait_process_frames(2)
	assert_null(_place(), "wer geht, nimmt sein Lager mit")
	Server.restore_player(PLAYER_ID, _state().account_id, saved)
	await wait_process_frames(2)
	assert_almost_eq(_place().global_position.distance_to(spot), 0.0, 0.1, "wieder am selben Ort")
	assert_eq(_quests().get_step("camp_taufe"), 1, "am selben Punkt des Abends")
	assert_eq(get_tree().get_nodes_in_group(BaptismSite.GROUP).size(), 1)
	var there: Vector3 = _world().ground_position(Vector3(MEADOW.x + 2.0, 0, MEADOW.y))
	assert_true(Server.request_build(PLAYER_ID, "lagerplatz", Transform3D(Basis(), there)).ok, "umziehen geht auch jetzt noch")
	await wait_process_frames(2)
	assert_eq(get_tree().get_nodes_in_group(BaptismSite.GROUP).size(), 1, "der Taufplatz kommt mit")


func test_others_do_not_see_it() -> void:
	await _start_camp()
	await _finish_program()
	var place: BaptismSite = _place()
	assert_true(place.is_mine())
	place.set_meta(&"owner", Permissions.camp_owner("jemand-anderes"))
	Client.needs_changed.emit()
	assert_false(place.visible)
	assert_true(CampSite.is_foreign(place.get_node("Taufkreis/Becher")))


func test_every_direction_is_tried() -> void:
	await _start_camp()
	var spot: Transform3D = Server.camps.baptism.find_spot(_state().camp)
	assert_eq(Server.camps.baptism._trouble_at(spot, _state().camp), 0.0, "rund um die Zeltwiese gibt es einen freien Platz")
