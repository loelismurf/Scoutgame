# Die Taufe am letzten Abend eines Lagers (Entscheid E-144), Teil von CampService (Server.camps.baptism).
#
# Wer noch keinen Pfadinamen hat, wird nach dem letzten Programmpunkt getauft: im eigenen Lager, in einem Lager aus dem
# Lagerplaner und in einem offenen Lager. Im Programm steht davon nichts, es ist eine Überraschung. Der Ablauf ist eine
# Aufgabe (data/quests/camp/camp_taufe.tres).
#
# Dafür steht nahe beim Lager ein Taufplatz (BaptismSite): Fackelweg, Ratsfeuer und die Runde. Der Server sucht die Stelle und
# stellt ihn auf wie den Lagerplatz. CampState.baptism_place merkt sich, wo er steht; nach dem Lager ist er wieder weg.
class_name CampBaptism
extends RefCounted

## So viele Richtungen rund ums Lager werden angeschaut. Die erste ganz freie gilt, sonst die mit den wenigsten Hindernissen.
const DIRECTIONS: int = 24
## Rund ums Ratsfeuer soll in diesem Umkreis kein Baum stehen …
const CIRCLE_RADIUS: float = 6.5
## … und an diesen Stellen des Fackelwegs auch keiner (Abstand vom Ratsfeuer Richtung Lager, etwa bei den Fackeln).
const WAY: Array[float] = [10.0, 19.0, 28.0]
const WAY_RADIUS: float = 2.5
## So schwer wiegt ein Hindernis: Baum auf dem Weg, Baum im Kreis, Wasser oder Weg bei einer Fackel, unbrauchbarer Boden.
const TREE_ON_WAY: float = 1.0
const TREE_IN_CIRCLE: float = 3.0
const BAD_WAY: float = 10.0
const BAD_GROUND: float = 100.0

var _server: Node
var _ground: CampGround


func _init(server: Node, ground: CampGround) -> void:
	_server = server
	_ground = ground


## Wird diese Person in ihrem Lager noch getauft?
func is_due(state: PlayerState) -> bool:
	var quest_id: String = GameData.camp_rules.baptism_quest
	return not state.quest_log.is_completed(quest_id) and (state.pfadiname.is_empty() or state.quest_log.is_active(quest_id))


## Der letzte Abend beginnt (oder geht nach dem Laden weiter): Taufplatz aufstellen, Aufgabe ins Tagebuch.
func start(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	var quest: QuestData = GameData.get_quest(GameData.camp_rules.baptism_quest)
	if state.camp.baptism_place.is_empty():
		_put_up(state, find_spot(state.camp))
	if state.quest_log.accept(quest):
		_server.player_message.emit(player_id, quest.title, quest.offer_text)


## Der Lagerplatz ist umgezogen: Der Taufplatz kommt mit.
func move(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if not state.camp.baptism_place.is_empty():
		leave(player_id)
		_put_up(state, find_spot(state.camp))


## Nach dem Laden: Steht er gerade nicht in der Welt, kommt er wieder an seine Stelle.
func settle(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	var place: Dictionary = state.camp.baptism_place
	if not place.is_empty() and _server.find_building(String(place["id"])) == null:
		_spawn(state)


func leave(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state != null and not state.camp.baptism_place.is_empty():
		_ground._remove(String(state.camp.baptism_place["id"]))


## Lage des Taufplatzes: Mitte = Ratsfeuer, +Z zeigt zum Lager. Ein Gastgeber hat dafür eine feste Stelle.
func find_spot(camp: CampState) -> Transform3D:
	if camp.host() != null:
		return _ground._on_ground(CampHostData.placed(camp.host().baptism_place))
	var middle: Transform3D = CampGround.transform_of(camp)
	var best: Transform3D
	var least: float = INF
	for direction: int in DIRECTIONS:
		var turned := Basis(Vector3.UP, middle.basis.get_euler().y + TAU * direction / DIRECTIONS)
		var spot: Transform3D = _ground._on_ground(Transform3D(turned, middle.origin - turned.z * GameData.camp_rules.baptism_distance))
		var trouble: float = _trouble_at(spot, camp)
		if trouble < least:
			best = spot
			least = trouble
		if least <= 0.0:
			break
	return best


# Was an dieser Stelle im Weg ist (0 = nichts).
func _trouble_at(spot: Transform3D, camp: CampState) -> float:
	var container: Node3D = _ground._container()
	var plan: BuildingData = _plan_for(camp)
	if not BuildRules.check_ground(container, plan, spot).is_empty() or BuildRules.is_built_on(container, plan, spot):
		return BAD_GROUND
	var trouble: float = _trees_near(spot.origin, CIRCLE_RADIUS) * TREE_IN_CIRCLE
	var sampler: TerrainSampler = GameWorld.of(container).streamer.sampler
	for distance: float in WAY:
		var place: Vector3 = spot * Vector3(0, 0, distance)
		trouble += _trees_near(place, WAY_RADIUS) * TREE_ON_WAY
		if sampler.is_under_lake(place.x, place.z, sampler.height_at(place.x, place.z), 0.4) or sampler.path_clearance(place.x, place.z)[0] < 1.0 \
				or sampler.gorge_clearance(place.x, place.z) < 4.0:
			trouble += BAD_WAY
	return trouble


func _trees_near(place: Vector3, radius: float) -> int:
	var field: HarvestField = _server.harvest_field()
	if field == null:
		return 0
	return field.spots_near(place, radius).filter(func(spot: HarvestSpot) -> bool:
		return spot.data.id.begins_with("baum") and field.phase_of(spot.id) == HarvestField.Phase.STANDING).size()


func _plan_for(camp: CampState) -> BuildingData:
	return GameData.get_building(camp.host().baptism_building if camp.host() != null else GameData.camp_rules.baptism_building)


func _put_up(state: PlayerState, spot: Transform3D) -> void:
	state.camp.set_baptism_place(_ground._place_at(spot, Uuid.v4()))
	_spawn(state)


func _spawn(state: PlayerState) -> void:
	_ground._spawn(state, String(state.camp.baptism_place["id"]), _plan_for(state.camp).id, CampGround.transform_at(state.camp.baptism_place))
