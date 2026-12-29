# Lagerplatz und Lagerbauten auf dem Server (Entscheid E-096), Teil von CampService (Server.camps.ground).
#
# Es gibt keine festen Lagerfelder: Wer ein Lager startet, setzt den Lagerplatz selbst, irgendwo im Land. Die Welt zeigt ihn
# als CampSite (Zelte, Küche, Luca und Ayla). Eigene Lagerbauten stehen frei im Umkreis von camp_rules.build_reach.
#
# Der Platz gehört zum Lager, nicht zur Welt: CampState.place merkt sich, wo er liegt, CampState.builds, was darauf steht
# (gemessen ab der Mitte). Geht die Person, wird eingepackt (leave); kommt sie wieder, steht alles am selben Ort (settle).
# Hat dort inzwischen jemand gebaut, rückt das Lager auf den nächsten freien Fleck.
class_name CampGround
extends RefCounted

## So sucht das Lager beim Zurückkommen einen Ersatzplatz: Ringe mit diesem Abstand …
const SEARCH_STEP: float = 12.0
## … höchstens so viele.
const SEARCH_RINGS: int = 10
const SEARCH_TURNS: int = 12

var _server: Node


func _init(server: Node) -> void:
	_server = server


## Gehört dieses Gebäude (Feld «owner») zu einem Lager?
static func is_camp_owner(owner_text: String) -> bool:
	return owner_text.begins_with(Permissions.OWNER_CAMP_PREFIX)


## Lage des Lagerplatzes in der Szene (gespeichert ist die Stelle in der Welt).
static func transform_of(camp: CampState) -> Transform3D:
	return transform_at(camp.place)


## Lage einer gemerkten Stelle {x, y, z, turn} in der Szene.
static func transform_at(place: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(place.get("turn", 0.0))),
		WorldPosition.new(place.get("x", 0.0), place.get("y", 0.0), place.get("z", 0.0)).scene())


## Wird das ein Lagerbau (gehört zum Lager und wird am Schluss abgebaut)?
static func takes(camp: CampState, building: BuildingData, placement: Transform3D) -> bool:
	return building.is_for_camp() and camp.phase == CampState.RUNNING and is_in_reach(camp, placement.origin)


## Spricht das Lager gegen diesen Bau? Leer = nein, sonst der Grund. Gilt für Server und Bauvorschau.
static func build_problem(camp: CampState, building: BuildingData, placement: Transform3D) -> String:
	if building.is_camp_site:
		return _stake_problem(camp)
	if building.is_for_camp() and not building.is_free() and camp.host() != null:
		return "In diesem Lager ist schon alles aufgestellt."
	if takes(camp, building, placement):
		return "Dein Lager ist voll." if camp.builds.size() >= GameData.camp_rules.max_builds else ""
	if building.is_free() or not building.is_for_camp():
		return ""
	if camp.phase == CampState.TEARDOWN:
		return "Jetzt wird abgebaut, nicht mehr aufgestellt."
	if camp.phase != CampState.RUNNING:
		return "Das stellt man nur in einem Lager auf. Plane eines an einer Lagertafel."
	if not camp.has_place():
		return "Setz zuerst deinen Lagerplatz."
	return TranslationServer.translate("Zu weit weg vom Lager – höchstens %d m.") % roundi(GameData.camp_rules.build_reach)


static func _stake_problem(camp: CampState) -> String:
	if camp.phase != CampState.RUNNING:
		return "Einen Lagerplatz brauchst du erst, wenn dein Lager läuft."
	if camp.host() != null:
		return "Dieses Lager hat seinen Platz schon."
	return "" if camp.builds.is_empty() else "Bau zuerst deine Lagerbauten ab, dann kannst du umziehen."


## Nah genug am Lagerplatz, um Lagerbauten aufzustellen? In einem offenen Lager stellt man selbst nichts auf.
static func is_in_reach(camp: CampState, position: Vector3) -> bool:
	var way: Vector3 = position - transform_of(camp).origin
	return camp.has_place() and camp.host() == null and Vector2(way.x, way.z).length() <= GameData.camp_rules.build_reach


# --------------------------------------------------------------------------------------------
# Lagerplatz
# --------------------------------------------------------------------------------------------

## Den Lagerplatz setzen – oder umziehen, solange noch keine eigenen Lagerbauten stehen.
func request_stake(player_id: int, building: BuildingData, placement: Transform3D) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if not placement.is_finite():
		return RequestResult.failure("Ungültige Anfrage.")
	placement = Transform3D(Basis(Vector3.UP, placement.basis.get_euler().y), placement.origin)
	if not _server._is_near(player_id, placement.origin, GameData.camp_rules.stake_reach):
		return _server._fail(player_id, "Das ist zu weit weg.")
	var container: Node3D = _container()
	var old: Node3D = _server.find_building(String(state.camp.place.get("id", "")))
	var problem: String = build_problem(state.camp, building, placement)
	if problem.is_empty():
		problem = BuildRules.check_placement(container, building, placement, state.account_id, old)
	if not problem.is_empty():
		return _server._fail(player_id, problem)
	if old != null:
		_remove(String(state.camp.place["id"]))
	state.camp.set_place(_place_at(placement, Uuid.v4()))
	_put_up_site(state)
	_server._notify(player_id, "Dein Lager ist umgezogen." if old != null else "Der Lagerplatz steht. Luca und Ayla sind schon da.")
	var event := QuestEvent.new(QuestEvent.BUILDING_BUILT, building.id)
	event.in_camp = true
	_server._process_quest_event(player_id, event)
	_server.camps.baptism.move(player_id)
	return RequestResult.success()


## Läuft ein Lager, das gerade nicht in der Welt steht? Dann Platz und Lagerbauten wieder aufstellen.
func settle(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or not state.camp.has_place() or not state.camp.phase in [CampState.RUNNING, CampState.TEARDOWN] \
			or _server.find_building(String(state.camp.place["id"])) != null:
		return
	if state.camp.host() != null:
		_put_up_site(state)
		return
	var wanted: Transform3D = transform_of(state.camp)
	var spot: Transform3D = _free_site_near(wanted)
	if spot.origin.distance_to(wanted.origin) > 1.0:
		_server._notify(player_id, "An deinem Lagerplatz wurde inzwischen gebaut. Dein Lager steht jetzt gleich daneben.")
	state.camp.set_place(_place_at(spot, String(state.camp.place["id"])))
	_put_up_site(state)
	for build: Dictionary in state.camp.builds.duplicate():
		if not _put_up(state, build):
			_pack_into_depot(state.camp, build)
	hand_out(player_id)


## Ein offenes Lager beginnt: Der Platz steht immer an derselben Stelle.
func open(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	state.camp.set_place(_place_at(_on_ground(CampHostData.placed(state.camp.host().site_place)), Uuid.v4()))
	_put_up_site(state)


## Das Lager ist vorbei oder die Person geht: alles aus der Welt nehmen. Was stand, bleibt im Lagerzustand.
func leave(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or not state.camp.has_place():
		return
	for build: Dictionary in state.camp.builds:
		_remove(build["id"])
	_remove(String(state.camp.place["id"]))


# --------------------------------------------------------------------------------------------
# Lagerbauten
# --------------------------------------------------------------------------------------------

## Vom Server nach dem Bauen: im Lagerzustand festhalten.
func on_built(player_id: int, instance: Node3D) -> void:
	var camp: CampState = _server.get_state(player_id).camp
	var local: Transform3D = transform_of(camp).affine_inverse() * instance.global_transform
	camp.add_build({"id": String(instance.get_meta(&"object_id")), "building": String(instance.get_meta(&"building_id")),
		"x": local.origin.x, "y": local.origin.y, "z": local.origin.z, "turn": local.basis.get_euler().y})


## Vom Server nach dem Abbauen: austragen und das Material zurückgeben.
func on_dismantled(player_id: int, object_id: String, refund: Array[ItemAmount]) -> void:
	var camp: CampState = _server.get_state(player_id).camp
	for entry: ItemAmount in refund:
		camp.store(entry.item.id, entry.amount)
	camp.remove_build(object_id)
	hand_out(player_id)
	if camp.phase == CampState.TEARDOWN:
		report(player_id)


## Den Aufgaben melden, wie viele Lagerbauten noch stehen (Ziel «Bau deine Lagerbauten ab»).
func report(player_id: int) -> void:
	var left: int = _server.get_state(player_id).camp.builds.size()
	_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.CAMP_BUILDS_CHANGED, "", left))


## Material aus der Lagerkiste in den Rucksack, so viel Platz hat. Der Rest wartet bei Luca.
func hand_out(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or state.camp.depot.is_empty():
		return
	for item_id: String in state.camp.depot.keys():
		var given: int = mini(int(state.camp.depot[item_id]), state.inventory.get_free_space(item_id))
		if given > 0:
			state.inventory.add(item_id, given)
			state.camp.store(item_id, -given)
	if not state.camp.depot.is_empty():
		_server._notify(player_id, "Dein Rucksack ist voll. Das übrige Lagermaterial wartet bei Luca auf dich.")


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

func _container() -> Node3D:
	return _server.get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP) as Node3D


func _site_plan(host: CampHostData = null) -> BuildingData:
	return GameData.get_building(host.site_building if host != null else GameData.camp_rules.site_building)


func _place_at(spot: Transform3D, id: String) -> Dictionary:
	var place: WorldPosition = WorldPosition.of(spot.origin)
	return {"id": id, "x": place.x, "y": place.y, "z": place.z, "turn": spot.basis.get_euler().y}


func _on_ground(spot: Transform3D) -> Transform3D:
	var world: GameWorld = GameWorld.of(_container())
	return Transform3D(spot.basis, world.ground_position(spot.origin)) if world != null else spot


func _put_up_site(state: PlayerState) -> void:
	_spawn(state, String(state.camp.place["id"]), _site_plan(state.camp.host()).id, transform_of(state.camp))


# Stellt einen Lagerbau wieder auf. false = dort steht inzwischen etwas anderes.
func _put_up(state: PlayerState, build: Dictionary) -> bool:
	var local := Transform3D(Basis(Vector3.UP, float(build["turn"])), Vector3(build["x"], build["y"], build["z"]))
	var spot: Transform3D = _on_ground(transform_of(state.camp) * local)
	var plan: BuildingData = GameData.get_building(build["building"])
	if plan == null or BuildRules.is_built_on(_container(), plan, spot, Permissions.camp_owner(state.account_id)):
		return false
	_spawn(state, build["id"], plan.id, spot)
	return true


func _spawn(state: PlayerState, object_id: String, building_id: String, spot: Transform3D) -> void:
	var instance: Node3D = _server.restore_building({"object_id": object_id, "building_id": building_id,
		"owner": Permissions.camp_owner(state.account_id), "position": WorldPosition.of(spot.origin).to_list(),
		"rotation_y": spot.basis.get_euler().y})
	if instance != null:
		_server.building_spawned.emit(instance, GameData.get_building(building_id))


func _remove(object_id: String) -> void:
	if _server.forget_building(object_id):
		_server.building_removed.emit(object_id)


func _pack_into_depot(camp: CampState, build: Dictionary) -> void:
	var plan: BuildingData = GameData.get_building(build["building"])
	if plan != null:
		for cost: ItemAmount in plan.costs:
			camp.store(cost.item.id, cost.amount)
	camp.remove_build(build["id"])


# Der gewünschte Platz oder der nächste, an dem niemand gebaut hat und das Gelände passt.
func _free_site_near(wanted: Transform3D) -> Transform3D:
	var plan: BuildingData = _site_plan()
	wanted = _on_ground(wanted)
	if not BuildRules.is_built_on(_container(), plan, wanted):
		return wanted
	for ring: int in range(1, SEARCH_RINGS + 1):
		for turn: int in SEARCH_TURNS:
			var way: Vector3 = Vector3(ring * SEARCH_STEP, 0, 0).rotated(Vector3.UP, TAU * turn / SEARCH_TURNS)
			var spot: Transform3D = _on_ground(Transform3D(wanted.basis, wanted.origin + way))
			if not BuildRules.is_built_on(_container(), plan, spot) and BuildRules.check_ground(_container(), plan, spot).is_empty():
				return spot
	return wanted  # alles voll: lieber überlappen als das Lager verlieren
