# Server-Teil der Pfadiheime und Eigenheime (Server.homes): Grundstück abstecken und umziehen, Bauteile aufstellen und
# abbauen, ausbauen, fertige Baupläne errichten. Jede Anfrage wird hier geprüft; die Fenster zeigen nur an.
#
# Material: zuerst aus dem Rucksack, dann aus dem Lager des Heims – beim Pfadiheim ist das das Materiallager der Abteilung,
# beim Eigenheim ein eigener Vorrat (im Stand des Grundstücks unter «store»). Abgebautes kommt immer ins Lager zurück.
class_name HomeService
extends RefCounted

const LAMP_REACH: float = 5.0
const OBJECTS_LEFT: String = "Zuerst Bänke, Feuerstellen und andere Bauten auf dem Grundstück abbauen."

var _server: Node
# «Abteilung:Konto» → Tag, an dem sein Bauen zuletzt ins Protokoll kam (höchstens ein Eintrag pro Tag).
var _logged: Dictionary[String, int] = {}


func _init(server: Node) -> void:
	_server = server


## Alle Grundstücke eines Besitzers, das älteste zuerst. Eine Abteilung hat höchstens eines.
static func plots_of(tree: SceneTree, owner_text: String) -> Array[HomePlot]:
	var result: Array[HomePlot] = []
	for plot: HomePlot in tree.get_nodes_in_group(HomePlot.GROUP):
		if plot.owner_text() == owner_text and not plot.is_queued_for_deletion():
			result.append(plot)
	result.sort_custom(func(a: HomePlot, b: HomePlot) -> bool: return a.number() < b.number())
	return result


## Das (erste) Grundstück eines Besitzers oder null.
static func plot_of(tree: SceneTree, owner_text: String) -> HomePlot:
	var plots: Array[HomePlot] = plots_of(tree, owner_text)
	return plots[0] if not plots.is_empty() else null


## Darf dieser Besitzer (noch) ein Grundstück abstecken? Ein zweites Eigenheim gibt es, wenn eines ganz ausgebaut ist.
static func may_add_plot(tree: SceneTree, kind: HomePlotData.Kind, owner_text: String) -> bool:
	var plots: Array[HomePlot] = plots_of(tree, owner_text)
	var config: HomeConfig = GameData.home_config
	return plots.is_empty() or (kind == HomePlotData.Kind.HOME and plots.size() < config.max_home_plots
		and plots.any(func(plot: HomePlot) -> bool: return plot.stage() >= config.max_stage()))


## Das Grundstück, das beim Abstecken umzieht (null = es entsteht ein neues, oder man muss eines auswählen).
static func plot_to_move(tree: SceneTree, kind: HomePlotData.Kind, owner_text: String) -> HomePlot:
	var plots: Array[HomePlot] = plots_of(tree, owner_text)
	return plots[0] if plots.size() == 1 and not may_add_plot(tree, kind, owner_text) else null


## Material fürs nächste Grundstück dieses Besitzers. Jedes weitere ist teurer (HomeConfig.next_plot_factor).
static func stake_costs(tree: SceneTree, data: HomePlotData, owner_text: String) -> Array[ItemAmount]:
	return _times(data.costs, _next_factor(tree, owner_text))


static func _next_factor(tree: SceneTree, owner_text: String) -> float:
	return 1.0 if plots_of(tree, owner_text).is_empty() else GameData.home_config.next_plot_factor


static func _times(costs: Array[ItemAmount], factor: float) -> Array[ItemAmount]:
	var result: Dictionary = {}
	for cost: ItemAmount in costs:
		result[cost.item.id] = ceili(cost.amount * factor)
	return amounts(result)


## Kann diese Person die Aufgabe jetzt beginnen? Wie QuestLog.can_accept, dazu das Grundstück (QuestData.needs_own_plot)
## der Gegenstand, den man erst freispielt (needs_item), und die Etappe, zu der sie gehört (step_badge).
static func can_accept(tree: SceneTree, state: PlayerState, quest: QuestData) -> bool:
	return state.quest_log.can_accept(quest) \
		and (quest.needs_item == null or state.progression.is_unlocked(quest.needs_item)) \
		and (quest.step_badge.is_empty() or state.progression.is_step_open(GameData.get_badge(quest.step_badge))) \
		and (not quest.needs_own_plot or plot_of(tree, Permissions.player_owner(state.account_id)) != null)


## Darf dieses Konto auf dem Grundstück bauen? Beim Pfadiheim alle Mitglieder.
static func may_build(plot: HomePlot, account_id: String) -> bool:
	return plot != null and Permissions.can_help(plot.owner_text(), Permissions.ACCESS_OWNER, account_id)


## Darf dieses Konto diesen Bau aus dem Baumenü abbauen? Auf dem Grundstück alle, die dort bauen dürfen.
static func may_remove(instance: Node3D, building: BuildingData, account_id: String) -> bool:
	var owner_text: String = String(instance.get_meta(&"owner", Permissions.OWNER_WORLD))
	if Permissions.can_modify(owner_text, account_id):
		return true
	var plot: HomePlot = BuildRules.plot_for(instance.get_tree(), building, instance.global_transform) if building != null else null
	return plot != null and plot.owner_text() == owner_text and may_build(plot, account_id)


# --------------------------------------------------------------------------------------------
# Grundstück
# --------------------------------------------------------------------------------------------

## Grundstück abstecken – oder umziehen, wenn schon eines da ist und es kein weiteres gibt.
## moving: Objekt-ID des Grundstücks, das umziehen soll (Heim-Fenster), leer = siehe plot_to_move.
func request_stake(player_id: int, data: HomePlotData, placement: Transform3D, moving: String = "") -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var container: Node3D = _tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if state == null or container == null:
		return RequestResult.failure("Bauen ist hier nicht möglich.")
	var owner_text: String = Permissions.player_owner(state.account_id)
	var sign_text: String = _tr("Bei %s") % _server.display_name_of(player_id)
	var department: Department = null
	if data.kind == HomePlotData.Kind.CLUB:
		department = _server.departments.of_account(state.account_id)
		if department == null:
			return _fail(player_id, "Ein Pfadiheim baut eine Abteilung – tritt einer bei oder gründe eine.")
		var role: RoleData = GameData.get_role(department.role_of(state.account_id))
		if role == null or not role.can_choose_plot:
			return _fail(player_id, "Den Platz fürs Pfadiheim wählt die Leitung.")
		owner_text = Permissions.department_owner(department.id)
		sign_text = department.name
	var turn: int = HomeGrid.turn_of(placement.basis.get_euler().y)
	if turn < 0 or not placement.origin.is_finite():
		return RequestResult.failure("Ungültige Anfrage.")
	var place: WorldPosition = HomeRules.snap_place(data, WorldPosition.of(placement.origin))
	placement = Transform3D(Basis(Vector3.UP, turn * PI * 0.5), place.scene())
	var old: HomePlot = plot_to_move(_tree(), data.kind, owner_text)
	if not moving.is_empty():
		var chosen: Array[HomePlot] = plots_of(_tree(), owner_text).filter(func(plot: HomePlot) -> bool: return plot.object_id() == moving)
		if chosen.is_empty():
			return RequestResult.failure("Ungültige Anfrage.")
		old = chosen[0]
	elif old == null and not may_add_plot(_tree(), data.kind, owner_text):
		return _fail(player_id, _tr("Du hast schon %d Grundstücke. Umziehen kannst du im Heim-Fenster des Grundstücks.") % plots_of(_tree(), owner_text).size())
	var factor: float = _next_factor(_tree(), owner_text)
	if not _is_near_site(player_id, placement.origin):
		return _fail(player_id, "Das ist zu weit weg.")
	if old != null and not BuildRules.objects_in(_tree(), old.rect()).is_empty():
		return _fail(player_id, OBJECTS_LEFT)
	var site: HomeRules.Site = HomeRules.check_site(_tree(), data, placement, old)
	if not site.problem.is_empty():
		return _fail(player_id, site.problem)
	if old == null:
		var problem: String = _pay(player_id, department, null, _times(data.costs, factor), data.cash_cost, _tr("Grundstück fürs Pfadiheim"))
		if not problem.is_empty():
			return _fail(player_id, problem)
	placement.origin.y = site.height
	place.y = site.height
	var project: Dictionary = old.get_project().duplicate(true) if old != null else {"stage": 1, "rooms": {}, "store": {},
		"number": plots_of(_tree(), owner_text).reduce(func(highest: int, plot: HomePlot) -> int: return maxi(highest, plot.number()), 0) + 1,
		"paid": factor}
	project["cells"] = data.cells
	project["name"] = sign_text
	project["village"] = site.village.id() if site.village != null else ""
	project["path"] = Array(site.path).map(WorldPosition.flat_to_list)
	if old != null:
		old.move_to(placement, place)
		old.set_project(project)
		_server.building_changed.emit(old)
		for piece: HomePiece in old.pieces.values():
			_server.building_changed.emit(piece)
		_notify(player_id, _tr("Umgezogen nach %s – alles ist mitgekommen.") % site.village.name if site.village != null
			else _tr("Umgezogen – alles ist mitgekommen."))
	else:
		var plot: HomePlot = _server._spawn_building(container, data, placement, Uuid.v4(), owner_text, place)
		plot.set_project(project)
		_server.building_spawned.emit(plot, data)
		_notify(player_id, _tr("Grundstück in %s abgesteckt. Mit {key:toggle_build_menu} beginnst du zu bauen.") % site.village.name if site.village != null
			else _tr("Grundstück abgesteckt. Mit {key:toggle_build_menu} beginnst du zu bauen."))
		_server.start_story(player_id)  # Aufgaben, die auf ein eigenes Grundstück warten
	if department != null:
		_server.departments.move_storage_to_home(department)
		var text: String = _tr("Das Pfadiheim steht jetzt in %s.") % site.village.name if site.village != null else _tr("Das Pfadiheim hat einen neuen Platz.")
		_server.departments.record_home(department.id, text, _server.display_name_of(player_id))
	return RequestResult.success()


## Weitere Anfragen: action = lamp, stage, blueprint, deposit, leave.
func request_action(player_id: int, action: String, instance: Node3D, value: Variant) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or instance == null:
		return RequestResult.failure("Ungültige Anfrage.")
	if action == "lamp" and instance is HomePiece:
		return _switch_lamp(player_id, instance as HomePiece)
	var plot := instance as HomePlot
	if plot == null:
		return RequestResult.failure("Ungültige Anfrage.")
	if not may_build(plot, state.account_id):
		return _fail(player_id, Permissions.explain_denial(plot.owner_text()))
	if not _is_near_plot(player_id, plot):
		return _fail(player_id, "Das ist zu weit weg.")
	match action:
		"stage":
			return _raise_stage(player_id, plot)
		"blueprint":
			if value is String:
				return _build_blueprint(player_id, plot, value)
		"deposit":
			if value is String:
				return _deposit(player_id, plot, value)
		"leave":
			return request_dismantle(player_id, plot)
	return RequestResult.failure("Ungültige Anfrage.")


func _raise_stage(player_id: int, plot: HomePlot) -> RequestResult:
	var config: HomeConfig = GameData.home_config
	if plot.stage() >= config.max_stage():
		return _fail(player_id, "Das Heim ist schon ganz ausgebaut.")
	var kind: HomePlotData.Kind = plot.data().kind
	var problem: String = _pay(player_id, _department_of(plot), plot, amounts(config.stage_cost(kind, plot.stage())), config.stage_cash(kind),
		_tr(config.stage_names[plot.stage()]))
	if not problem.is_empty():
		return _fail(player_id, problem)
	_set_stage(plot, plot.stage() + 1)
	_server.building_changed.emit(plot)
	var text: String = _tr("Ausgebaut: %s") % _tr(config.stage_names[plot.stage() - 1])
	_notify(player_id, text)
	_remember(plot, player_id, text)
	return RequestResult.success()


func _set_stage(plot: HomePlot, stage: int) -> void:
	var project: Dictionary = plot.get_project().duplicate(true)
	project["stage"] = stage
	plot.set_project(project)


func _deposit(player_id: int, plot: HomePlot, item_id: String) -> RequestResult:
	var inventory: Inventory = _server.get_state(player_id).inventory
	var item: ItemData = GameData.get_item(item_id)
	var amount: int = inventory.count(item_id)
	if item == null or amount <= 0:
		return _fail(player_id, "So viel hast du nicht dabei.")
	if item.is_personal:
		return _server.refuse_personal(player_id, item)
	inventory.remove(item_id, amount)
	_put_in_store(plot, {item_id: amount})
	_server.building_changed.emit(plot)
	_notify(player_id, _tr("Eingelagert: %d × %s") % [amount, item.display_name])
	return RequestResult.success()


# --------------------------------------------------------------------------------------------
# Bauteile
# --------------------------------------------------------------------------------------------

## place: die genaue Stelle, wenn die Anfrage von einem Mitspieler kommt (sonst die aus placement).
func request_piece(player_id: int, element: HomeElementData, placement: Transform3D, place: WorldPosition = null) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or not placement.is_finite():
		return RequestResult.failure("Ungültige Anfrage.")
	placement = Transform3D(Basis(Vector3.UP, placement.basis.get_euler().y), placement.origin)
	var plot: HomePlot = HomePlot.at(_tree(), placement.origin, 0.1)
	if plot == null:
		return _fail(player_id, "Das geht nur auf deinem Grundstück.")
	if not may_build(plot, state.account_id):
		return _fail(player_id, Permissions.explain_denial(plot.owner_text()))
	if not _server._is_near(player_id, placement.origin, GameData.home_config.build_reach):
		return _fail(player_id, "Das ist zu weit weg.")
	var problem: String = HomeRules.check_piece(plot, element, placement)
	if not problem.is_empty():
		return _fail(player_id, problem)
	problem = _pay(player_id, _department_of(plot), plot, element.costs)
	if not problem.is_empty():
		return _fail(player_id, problem)
	_place(plot, element, placement, place)
	_log_work(player_id, plot)
	_check_rooms(player_id, plot)
	return RequestResult.success()


func request_dismantle(player_id: int, instance: Node3D) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var piece := instance as HomePiece
	var plot: HomePlot = piece.plot if piece != null else instance as HomePlot
	if state == null or plot == null:
		return RequestResult.failure("Das kann man nicht abbauen.")
	if not may_build(plot, state.account_id):
		return _fail(player_id, Permissions.explain_denial(plot.owner_text()))
	if piece == null:
		return _give_up_plot(player_id, plot)
	if not _server._is_near(player_id, piece.global_position, GameData.home_config.build_reach + 3.0):
		return _fail(player_id, "Das ist zu weit weg.")
	var problem: String = HomeRules.check_removal(plot, piece)
	if not problem.is_empty():
		return _fail(player_id, problem)
	_put_in_store(plot, _refund(piece.element.costs))
	_server.building_changed.emit(plot)
	_remove(piece)
	_log_work(player_id, plot)
	return RequestResult.success()


# Ein Eigenheim-Grundstück gibt man auf, wenn es leer ist. Das Pfadiheim gehört allen und zieht höchstens um.
func _give_up_plot(player_id: int, plot: HomePlot) -> RequestResult:
	if plot.data().kind == HomePlotData.Kind.CLUB:
		return _fail(player_id, "Ein Pfadiheim wird nicht abgerissen – es kann aber umziehen.")
	if not plot.pieces.is_empty():
		return _fail(player_id, "Zuerst alles abbauen, was auf dem Grundstück steht.")
	if not BuildRules.objects_in(_tree(), plot.rect()).is_empty():
		return _fail(player_id, OBJECTS_LEFT)
	var back: Dictionary = _refund(_times(plot.data().costs, float(plot.get_project().get("paid", 1.0))))
	for item_id: String in plot.get_project().get("store", {}):
		back[item_id] = int(back.get(item_id, 0)) + int(plot.get_project().store[item_id])
	var inventory: Inventory = _server.get_state(player_id).inventory
	var refund: Array[ItemAmount] = amounts(back)
	if not inventory.can_add_all(refund):
		return _fail(player_id, "Dein Rucksack ist zu voll für das Material.")
	_remove(plot)
	for entry: ItemAmount in refund:
		inventory.add(entry.item.id, entry.amount)
	_notify(player_id, _tr("Grundstück aufgegeben – der Platz ist wieder frei."))
	return RequestResult.success()


func _place(plot: HomePlot, element: HomeElementData, placement: Transform3D, place: WorldPosition = null) -> void:
	var piece: Node3D = _server._spawn_building(plot.get_parent(), element, placement, Uuid.v4(), plot.owner_text(), place)
	_server.building_spawned.emit(piece, element)


## Entfernt alles, was diesem Besitzer gehört, ohne Material zurückzugeben (gelöschte Abteilung): Grundstück, Bauteile und andere Bauten.
func remove_all_of(owner_text: String) -> void:
	var container: Node = _tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if container == null:
		return
	for instance: Node in container.get_children():
		if instance.has_meta(&"object_id") and String(instance.get_meta(&"owner", "")) == owner_text:
			_remove(instance as Node3D)


func _remove(instance: Node3D) -> void:
	var object_id: String = String(instance.get_meta(&"object_id"))
	_server.forget_building(object_id)
	_server.building_removed.emit(object_id)


func _switch_lamp(player_id: int, piece: HomePiece) -> RequestResult:
	if piece.element.use != "lamp" or not _server._is_near(player_id, piece.global_position, LAMP_REACH):
		return RequestResult.failure("Das ist zu weit weg.")
	piece.set_meta(HomePiece.META, {} if bool((piece.get_meta(HomePiece.META, {}) as Dictionary).get("off", false)) else {"off": true})
	piece.refresh()
	_server.building_changed.emit(piece)
	return RequestResult.success()


# --------------------------------------------------------------------------------------------
# Baupläne
# --------------------------------------------------------------------------------------------

func _build_blueprint(player_id: int, plot: HomePlot, id: String) -> RequestResult:
	var blueprint: Dictionary = GameData.homes.blueprints.get(id, {})
	if blueprint.is_empty() or int(blueprint.cells) > plot.cells():
		return _fail(player_id, "Dieser Bauplan passt nicht auf das Grundstück.")
	if not plot.pieces.is_empty() or not BuildRules.objects_in(_tree(), plot.rect()).is_empty():
		return _fail(player_id, "Ein fertiger Bauplan braucht ein leeres Grundstück.")
	var kind: HomePlotData.Kind = plot.data().kind
	var problem: String = _pay(player_id, _department_of(plot), plot, amounts(GameData.homes.blueprint_costs(id, plot.stage(), GameData.home_config, kind)),
		GameData.homes.blueprint_cash(id, plot.stage(), GameData.home_config, kind), _tr(blueprint.name))
	if not problem.is_empty():
		return _fail(player_id, problem)
	_set_stage(plot, maxi(plot.stage(), int(blueprint.stage)))
	_server.building_changed.emit(plot)
	for entry: Array in blueprint.pieces:
		_place(plot, GameData.homes.get_element(entry[0]), blueprint_place(plot, entry), WorldPosition.place_of(plot).moved(_blueprint_way(plot, entry)))
	_notify(player_id, _tr("Gebaut: %s") % _tr(blueprint.name))
	_remember(plot, player_id, _tr("Das Heim ist gebaut: %s.") % _tr(blueprint.name))
	_check_rooms(player_id, plot)
	return RequestResult.success()


## Lage eines Eintrags [Element, x, y, z, Grad] aus einem Bauplan auf diesem Grundstück. Die Tür zeigt zum Gartentor.
static func blueprint_place(plot: HomePlot, entry: Array) -> Transform3D:
	return Transform3D(_blueprint_turn(plot) * Basis(Vector3.UP, deg_to_rad(entry[4])), plot.from_grid(_blueprint_way(plot, entry)))


static func _blueprint_turn(plot: HomePlot) -> Basis:
	return Basis(Vector3.UP, HomeGrid.turn_of(plot.global_basis.get_euler().y) * PI * 0.5)


# Weg von der Mitte des Grundstücks zu diesem Bauteil.
static func _blueprint_way(plot: HomePlot, entry: Array) -> Vector3:
	return _blueprint_turn(plot) * Vector3(entry[1], entry[2], entry[3])


# --------------------------------------------------------------------------------------------
# Material
# --------------------------------------------------------------------------------------------

## Vorrat eines Heims: Gegenstand → Menge (nur lesen).
static func store_of(plot: HomePlot, department: Department) -> Dictionary:
	if plot.data().kind == HomePlotData.Kind.CLUB:
		return department.storage if department != null else {}
	return plot.get_project().get("store", {})


static func amounts(costs: Dictionary) -> Array[ItemAmount]:
	var result: Array[ItemAmount] = []
	for item_id: String in costs:
		var entry := ItemAmount.new()
		entry.item = GameData.get_item(item_id)
		entry.amount = int(costs[item_id])
		if entry.item != null and entry.amount > 0:
			result.append(entry)
	return result


# Bezahlt aus Rucksack und Lager, Batzen aus der Vereinskasse. Gibt den Grund zurück, wenn es nicht reicht (dann wird
# nichts genommen). department = null: Eigenheim. plot = null: Das Grundstück entsteht erst.
func _pay(player_id: int, department: Department, plot: HomePlot, costs: Array[ItemAmount], cash: int = 0, cash_text: String = "") -> String:
	var inventory: Inventory = _server.get_state(player_id).inventory
	var store: Dictionary = department.storage if department != null else store_of(plot, null) if plot != null else {}
	for cost: ItemAmount in costs:
		if inventory.count(cost.item.id) + int(store.get(cost.item.id, 0)) < cost.amount:
			return "Dir fehlt Material."
	if cash > 0 and (department == null or department.cash < cash):
		return _tr("Das kostet %d Batzen, in der Vereinskasse sind %d. Alle können einzahlen: bei der Vereinskiste oder am Pfadiheim.") % [
			cash, department.cash if department != null else 0]
	var from_store: Dictionary = {}
	for cost: ItemAmount in costs:
		var carried: int = mini(inventory.count(cost.item.id), cost.amount)
		if carried > 0:
			inventory.remove(cost.item.id, carried)
		if cost.amount > carried:
			from_store[cost.item.id] = carried - cost.amount
	if department != null and not from_store.is_empty():
		_server.departments.change_storage(department, from_store)
	elif not from_store.is_empty():
		_put_in_store(plot, from_store)
		_server.building_changed.emit(plot)
	if cash > 0:
		_server.departments.take_cash(department, cash, _tr("%s: %d Batzen aus der Vereinskasse.") % [cash_text, cash])
	return ""


# Legt Material ins Lager des Heims (negative Mengen = herausnehmen).
func _put_in_store(plot: HomePlot, changes: Dictionary) -> void:
	if changes.is_empty():
		return
	var department: Department = _department_of(plot)
	if department != null:
		_server.departments.change_storage(department, changes)
		return
	var project: Dictionary = plot.get_project()
	project["store"] = changed_store(project.get("store", {}), changes)
	plot.set_meta(HomePlot.META, project)
	plot.changed.emit()


static func changed_store(store: Dictionary, changes: Dictionary) -> Dictionary:
	var result: Dictionary = store.duplicate()
	for item_id: String in changes:
		result[item_id] = int(result.get(item_id, 0)) + int(changes[item_id])
		if result[item_id] <= 0:
			result.erase(item_id)
	return result


static func _refund(costs: Array[ItemAmount]) -> Dictionary:
	var result: Dictionary = {}
	for cost: ItemAmount in costs:
		result[cost.item.id] = floori(cost.amount * GameData.rules.dismantle_refund_ratio + 0.001)
	return result


# --------------------------------------------------------------------------------------------
# Räume, Protokoll, Hilfen
# --------------------------------------------------------------------------------------------

# Ein Raum ist zum ersten Mal fertig eingerichtet: Erfahrung und ein Eintrag in der Chronik.
func _check_rooms(player_id: int, plot: HomePlot) -> void:
	var known: Dictionary = plot.get_project().get("rooms", {})
	var fresh: Array[String] = []
	for kind: String in HomeRooms.kinds_in(plot):
		if not known.has(kind):
			fresh.append(kind)
	if fresh.is_empty():
		return
	var project: Dictionary = plot.get_project()
	for kind: String in fresh:
		known[kind] = true
	project["rooms"] = known
	plot.set_meta(HomePlot.META, project)
	_server.building_changed.emit(plot)
	for room: Dictionary in GameData.homes.rooms:
		if room.id in fresh:
			var text: String = _tr("Neuer Raum fertig: %s") % _tr(room.name)
			_notify(player_id, text)
			_remember(plot, player_id, text)
	_server.grant_xp(player_id, GameData.home_config.room_xp * fresh.size())


func _department_of(plot: HomePlot) -> Department:
	if not plot.owner_text().begins_with(Permissions.OWNER_DEPARTMENT_PREFIX):
		return null
	return _server.departments.get_department(plot.owner_text().trim_prefix(Permissions.OWNER_DEPARTMENT_PREFIX))


func _remember(plot: HomePlot, player_id: int, text: String) -> void:
	var department: Department = _department_of(plot)
	if department != null:
		_server.departments.record_home(department.id, text, _server.display_name_of(player_id))


func _log_work(player_id: int, plot: HomePlot) -> void:
	var department: Department = _department_of(plot)
	if department == null:
		return
	var key: String = "%s:%s" % [department.id, _server.get_state(player_id).account_id]
	var today: int = floori(_server.departments.now() / 86400.0)
	if _logged.get(key, -1) != today:
		_logged[key] = today
		_server.departments.log_home_work(department, _tr("%s baut am Pfadiheim.") % _server.display_name_of(player_id))


func _is_near_site(player_id: int, place: Vector3) -> bool:
	var figure: Node3D = _server.get_player_node(player_id)
	return figure != null and Vector2(figure.global_position.x - place.x, figure.global_position.z - place.z).length() < GameData.home_config.stake_reach


func _is_near_plot(player_id: int, plot: HomePlot) -> bool:
	var figure: Node3D = _server.get_player_node(player_id)
	return figure != null and plot.rect().grow(GameData.home_config.build_reach).has_point(Vector2(figure.global_position.x, figure.global_position.z))


func _tree() -> SceneTree:
	return _server.get_tree()


func _tr(text: String) -> String:
	return TranslationServer.translate(text)


func _notify(player_id: int, text: String) -> void:
	_server._notify(player_id, text)


func _fail(player_id: int, text: String) -> RequestResult:
	return _server._fail(player_id, text)
