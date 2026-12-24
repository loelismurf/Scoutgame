# Lagerfelder und Lagerbauten auf dem Server (bauen.md 2.7), Teil von CampService (Server.camps.fields).
#
# Die Lagerbauten gehören zum Lager, nicht zur Welt: Der Lagerzustand (CampState.builds) merkt sich, was wo auf
# dem Feld steht, gemessen ab der Feldmitte. Kommt jemand ins Spiel, teilt der Server ein freies Feld zu und
# stellt alles wieder auf (settle). Geht die Person, wird eingepackt und das Feld ist frei (leave).
# Der Spielstand der Welt enthält Lagerbauten darum nicht.
class_name CampFields
extends RefCounted

var _server: Node


func _init(server: Node) -> void:
	_server = server


## Gehört dieses Gebäude (Feld «owner») zu einem Lager?
static func is_camp_owner(owner_text: String) -> bool:
	return owner_text.begins_with(Permissions.OWNER_CAMP_PREFIX)


## Läuft ein Lager ohne Feld? Dann ein freies suchen und die Lagerbauten darauf aufstellen.
func settle(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or state.camp.field > 0 or not state.camp.phase in [CampState.RUNNING, CampState.TEARDOWN]:
		return
	var field: CampField = _free_field()
	if field == null:
		_server._notify(player_id, "Alle Lagerfelder sind besetzt. Du bekommst das nächste, das frei wird.")
		return
	state.camp.set_field(field.number)
	for build: Dictionary in state.camp.builds:
		_place(state, field, build)
	_server._notify(player_id, TranslationServer.translate("Dein Lager steht auf Lagerfeld %d.") % field.number)


## Das Lager ist vorbei oder die Person geht: Feld räumen. Was dort stand, bleibt im Lagerzustand.
func leave(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or state.camp.field == 0:
		return
	for build: Dictionary in state.camp.builds:
		if _server.forget_building(build["id"]):
			_server.building_removed.emit(build["id"])
	state.camp.set_field(0)
	for waiting_id: int in _server.get_player_ids():
		if waiting_id != player_id:
			settle(waiting_id)


## Darf auf diesem Feld gebaut werden? Leer = ja, sonst der Grund. Gilt für Server und Bauvorschau.
static func build_problem(camp: CampState, field: CampField) -> String:
	if camp.phase == CampState.TEARDOWN and camp.field == field.number:
		return "Jetzt wird abgebaut, nicht mehr aufgestellt."
	if camp.phase != CampState.RUNNING:
		return "Auf einem Lagerfeld baut man nur, solange das eigene Lager läuft."
	if camp.field != field.number:
		return TranslationServer.translate("Das ist nicht dein Lagerfeld – deins hat die Nummer %d.") % camp.field \
			if camp.field > 0 else "Alle Lagerfelder sind besetzt. Du bekommst das nächste, das frei wird."
	if camp.builds.size() >= GameData.camp_rules.max_builds:
		return "Dein Lagerfeld ist voll."
	return ""


## Vom Server nach dem Bauen: im Lagerzustand festhalten.
func on_built(player_id: int, instance: Node3D, field: CampField) -> void:
	var local: Transform3D = field.global_transform.affine_inverse() * instance.global_transform
	_server.get_state(player_id).camp.add_build({"id": String(instance.get_meta(&"object_id")),
		"building": String(instance.get_meta(&"building_id")),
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


## Den Aufgaben melden, wie viele Lagerbauten noch stehen (Ziel «Bau dein Lagerfeld ab»).
func report(player_id: int) -> void:
	var left: int = _server.get_state(player_id).camp.builds.size()
	_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.CAMP_FIELD_CHANGED, "", left))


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


func _free_field() -> CampField:
	var taken: Array[int] = []
	for player_id: int in _server.get_player_ids():
		taken.append(_server.get_state(player_id).camp.field)
	var best: CampField = null
	for field: CampField in _server.get_tree().get_nodes_in_group(CampField.FIELD_GROUP):
		if not field.number in taken and (best == null or field.number < best.number):
			best = field
	return best


func _place(state: PlayerState, field: CampField, build: Dictionary) -> void:
	var spot: Vector3 = field.global_transform * Vector3(build["x"], build["y"], build["z"])
	var instance: Node3D = _server.restore_building({"object_id": build["id"], "building_id": build["building"],
		"owner": Permissions.camp_owner(state.account_id), "position": [spot.x, spot.y, spot.z],
		"rotation_y": field.global_rotation.y + float(build["turn"])})
	if instance != null:
		_server.building_spawned.emit(instance, GameData.get_building(build["building"]))
