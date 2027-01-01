# Der Server: entscheidet über alles, was den Spielstand verändert (Technik-Kapitel 9.6, E-002, E-016).
#
# Jede Spielaktion ist eine ANFRAGE: request_gather, request_talk, request_craft, request_build …
#   1. prüfen   – Ist der Spieler nah genug? Ist genug Material da? Ist Platz im Rucksack?
#   2. ändern   – Rucksack, Quests, Welt
#   3. melden   – Signale an die Anzeige (inventory_changed, player_notified …)
# Der Client (Spielerfigur, UI) ändert nie selbst etwas am Spielstand.
#
# Im Moment läuft der Server im selben Programm (Solo). In Block B werden die request_…-Funktionen
# zu Netzwerk-Aufrufen (RPC); der Inhalt der Prüfungen bleibt gleich.
extends Node

## Die Spieler-ID des lokalen Spielers (im Solo-Spiel immer 1).
const LOCAL_PLAYER_ID: int = 1
## Schläge dürfen um so viel früher kommen als hit_interval_seconds.
const HIT_INTERVAL_TOLERANCE: float = 0.6

## Der Rucksack eines Spielers hat sich verändert.
signal inventory_changed(player_id: int)
## Die Quests eines Spielers haben sich verändert.
signal quests_changed(player_id: int)
## Rang, Fähigkeiten, Batzen oder Abzeichen eines Spielers haben sich verändert.
signal progression_changed(player_id: int)
## Energie (Bedürfnisse) oder Gute-Tat-Brett eines Spielers haben sich verändert.
signal needs_changed(player_id: int)
## Ein Spieler hat ein Abzeichen verdient (für eine grosse Anzeige).
signal badge_earned(player_id: int, badge: BadgeData)
## Eine kurze Meldung für einen Spieler, z. B. «+2 Holz» oder «Rucksack voll».
signal player_notified(player_id: int, text: String)
## Ein Spieler hat eine Quest abgeschlossen.
signal quest_completed(player_id: int, quest: QuestData)
## Ein Spieler hat einen Ort zum ersten Mal entdeckt (für das Banner «Entdeckt!»).
signal place_discovered(player_id: int, discovery: DiscoveryData)
## Ein Gebäude wurde in die Welt gesetzt (für Anzeige-Effekte; später auch für die Clients).
signal building_spawned(instance: Node3D, building: BuildingData)
## Ein Gebäude wurde abgebaut (Objekt-ID) – für Spielstand und Mitspieler.
signal building_removed(object_id: String)
## Ein Sammelpunkt wurde geleert (für Mitspieler: dort ist jetzt auch nichts mehr).
signal gather_point_depleted(point: GatherPoint)
## Längerer Text für einen Spieler (Beginn einer Hauptaufgabe, Kapitel-Abschluss): Titel und Text.
signal player_message(player_id: int, title: String, text: String)
## Ein Gebäude hat sich geändert (Baustelle wächst, Freigabe) – Speichern und an die Clients
signal building_changed(instance: Node3D)
## Eine Spielerabteilung hat sich geändert (Speichern, Weitergeben an Mitglieder und Verzeichnis)
signal department_changed(department_id: String)

# player_id → PlayerState
var _states: Dictionary = {}
# player_id → Spielerfigur in der Welt (für Entfernungsprüfungen)
var _player_nodes: Dictionary = {}
# object_id → Gebäude (ein Heim hat bis zu 2000 Teile – Suchen der Reihe nach wäre zu langsam)
var _buildings_by_id: Dictionary = {}
# player_id → Zeitpunkt (ms) des letzten Schlags beim Abbauen
var _last_hits: Dictionary[int, int] = {}
# player_id → Dorf, das er zuletzt betreten hat (für Quest-Ziele «visit_village»)
var _last_villages: Dictionary[int, String] = {}
# Welchen Knoten eine Figur gerade von wem sehen möchte (KnotExamObjective): Spieler-ID → KnotData.id.
var _knot_exams: Dictionary[int, String] = {}
# Aufgabe → alles, was in der Geschichte später kommt (_story_after).
var _story_order: Dictionary[String, Array] = {}
## Lager (Lager-Durchstich): scripts/camp/camp_service.gd
var camps: CampService = CampService.new(self)
## Spielerabteilungen (Block D): scripts/guilds/department_registry.gd
var departments: DepartmentRegistry = DepartmentRegistry.new(self)
## Gemeinsames Bauen (Block D): scripts/building/project_service.gd
var projects: ProjectService = ProjectService.new(self)
## Pfadiheime und Eigenheime: scripts/building/home/home_service.gd
var homes: HomeService = HomeService.new(self)
## Persönliche Truhe: scripts/inventory/chest_service.gd
var chests: ChestService = ChestService.new(self)
## Spielgruppen (Block D): scripts/coop/group_service.gd
var groups: GroupService = GroupService.new(self)
## Chat und Moderation (Block D): scripts/chat/chat_service.gd
var chat: ChatService = ChatService.new(self)
## Pferde: kaufen, pflegen, reiten, Reitbeteiligung (E-099): scripts/horses/horse_service.gd
var horses: HorseService = HorseService.new(self)
## Kanus: mieten, zu zweit fahren, Rundkurs (E-105): scripts/boats/boat_service.gd
var boats: BoatService = BoatService.new(self)
## Streiche an Haustüren und in der Gruppe (E-174): scripts/pranks/prank_service.gd
var pranks: PrankService = PrankService.new(self)
## Entdeckte Teile der Karte (E-127): scripts/map/exploration_service.gd
var exploration: ExplorationService = ExplorationService.new(self)
## Gespräche: Wer angesprochen wird, bleibt stehen: scripts/npc/talk_service.gd
var talks: TalkService = TalkService.new(self)
## Feuerwache: Wer Feuer macht, passt auf oder übergibt die Wache (E-130): scripts/fire/fire_watch.gd
var fires: FireWatch = FireWatch.new(self)
## Anfragen von Person zu Person, die zustimmen muss: scripts/coop/ask_service.gd
var asks: AskService = AskService.new(self)
## Schenken und Tauschen zwischen zwei Personen (E-166): scripts/coop/trade_service.gd
var trades: TradeService = TradeService.new(self)
## Reisen mit einem Befehl im Chat (E-131): scripts/coop/travel_service.gd
var travel: TravelService = TravelService.new(self)
## Fotografierte Tiere (E-107): scripts/photo/photo_service.gd
var photos: PhotoService = PhotoService.new(self)
## Rückmeldungen (E-108): scripts/feedback/feedback_service.gd
var feedback: FeedbackService = FeedbackService.new(self)
## Angeln, Bogenschiessen, Musik: scripts/leisure/leisure_service.gd
var leisure: LeisureService = LeisureService.new(self)
## Endlose Geschichte und Entdeckungsorte (E-039)
var endless: EndlessStory = EndlessStory.new(self)
## Lagerplaner mit eCamp (Block E): scripts/guilds/camp/ecamp_link.gd – startet bei Bedarf die Docker-Dienste
var ecamp: EcampLink
## Strecke, Schwimmen, Sterne, Wetter, Tiere (Zähler für Abzeichen): scripts/progression/activity_tracker.gd
var activity: ActivityTracker
# Regeln der Abteilungen (Wahlen, inaktive Leitung) regelmässig prüfen.
var _department_timer: Timer


func _ready() -> void:
	ecamp = EcampLink.new()
	ecamp.name = "Ecamp"
	add_child(ecamp)
	activity = ActivityTracker.new(self)
	add_child(activity)
	departments.changed.connect(department_changed.emit)
	_department_timer = Timer.new()
	_department_timer.wait_time = 60.0
	_department_timer.timeout.connect(departments.tick)
	add_child(_department_timer)
	_department_timer.start()
	var horse_timer := Timer.new()
	horse_timer.wait_time = 1.0
	horse_timer.timeout.connect(func() -> void:
		horses.tick(horse_timer.wait_time)
		talks.tick()
		fires.tick(horse_timer.wait_time)
		asks.tick(horse_timer.wait_time)
		trades.tick())
	add_child(horse_timer)
	horse_timer.start()
	var boat_timer := Timer.new()
	boat_timer.wait_time = 0.25
	boat_timer.timeout.connect(func() -> void:
		boats.tick(boat_timer.wait_time)
		pranks.tick(boat_timer.wait_time))
	add_child(boat_timer)
	boat_timer.start()
	var map_timer := Timer.new()
	map_timer.wait_time = ExplorationService.CONFIG.reveal_seconds
	map_timer.timeout.connect(exploration.tick)
	add_child(map_timer)
	map_timer.start()


# --------------------------------------------------------------------------------------------
# Spieler an- und abmelden
# --------------------------------------------------------------------------------------------

func register_player(player_id: int, player_node: Node3D) -> void:
	_player_nodes[player_id] = player_node
	if _states.has(player_id):
		return  # Zustand bleibt erhalten, z. B. nach einem Szenenwechsel
	var state := PlayerState.new(player_id, GameData.rules.backpack_slots)
	state.inventory.changed.connect(func() -> void: inventory_changed.emit(player_id))
	state.inventory.overflowed.connect(func(item_id: String, amount: int) -> void: chests.keep(player_id, item_id, amount))
	state.chest.changed.connect(func() -> void: inventory_changed.emit(player_id))
	state.quest_log.changed.connect(func() -> void: quests_changed.emit(player_id))
	state.progression.changed.connect(func() -> void: progression_changed.emit(player_id))
	state.needs.changed.connect(func() -> void: needs_changed.emit(player_id))
	state.deed_board.changed.connect(func() -> void: needs_changed.emit(player_id))
	state.camp.changed.connect(func() -> void: needs_changed.emit(player_id))  # Lager gehört zum Alltag
	state.story_thread.changed.connect(func() -> void: quests_changed.emit(player_id))  # neue Orte zeigen
	_states[player_id] = state
	start_story(player_id)


func unregister_player(player_id: int) -> void:
	_player_nodes.erase(player_id)


## Spieler ist gegangen: Zustand vergessen (vorher speichern – das macht SaveSession.save_player).
func remove_player(player_id: int) -> void:
	var instances: StoryInstances = _instances()
	if instances != null:
		instances.close_for(player_id)
	camps.leave(player_id)
	groups.forget(player_id)
	chat.forget(player_id)
	leisure.forget(player_id)
	horses.forget(player_id)
	boats.forget(player_id)
	pranks.forget(player_id)
	exploration.forget(player_id)
	talks.end(player_id)
	fires.forget(player_id)
	asks.forget(player_id)
	trades.forget(player_id)
	travel.forget(player_id)
	feedback.forget(player_id)
	activity.forget(player_id)
	var companions: CompanionManager = companion_manager()
	if companions != null:
		companions.release(player_id)
	_player_nodes.erase(player_id)
	_last_hits.erase(player_id)
	_last_villages.erase(player_id)
	_knot_exams.erase(player_id)
	_states.erase(player_id)


## Alle Spieler, deren Zustand der Server gerade kennt.
func get_player_ids() -> Array[int]:
	var result: Array[int] = []
	for player_id: int in _states:
		result.append(player_id)
	return result


## Welche Person steuert diese Figur? 0 = niemand.
func find_player_id(player_node: Node3D) -> int:
	var found: Variant = _player_nodes.find_key(player_node)
	return found if found != null else 0


## Figur eines Spielers (eigene Figur oder RemotePlayer) oder null.
func get_player_node(player_id: int) -> Node3D:
	return _player_nodes.get(player_id)


## Zustand eines Spielers (nur lesen! Ändern nur über request_…-Funktionen).
func get_state(player_id: int) -> PlayerState:
	return _states.get(player_id) as PlayerState


# --------------------------------------------------------------------------------------------
# Speichern und Laden (aufgerufen von SaveSession, scripts/save/save_session.gd)
# --------------------------------------------------------------------------------------------

## Zustand eines Spielers aus dem Spielstand übernehmen (ohne Prüfungen – es ist der eigene Stand).
func restore_player(player_id: int, account_id: String, data: Dictionary) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return
	state.account_id = account_id
	if not data.is_empty():
		state.load_from_dict(data)
	start_story(player_id)
	camps.resume(player_id)
	departments.touch(account_id)
	projects.grant_pending(player_id)
	if not state.muted.is_empty() or not state.blocked.is_empty():
		chat.safety_changed.emit(player_id)  # Client erfährt, wen er stumm/blockiert hat


## Alle gebauten Objekte als speicherbare Daten.
func get_buildings_data() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var container: Node3D = get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if container == null:
		return result
	for child: Node in container.get_children():
		var instance := child as Node3D
		if instance == null or not instance.has_meta(&"object_id"):
			continue
		result.append(describe_building(instance))
	return result


## Ein Gebäude als speicherbare Daten (nur IDs und Zahlen).
func describe_building(instance: Node3D) -> Dictionary:
	return {
		"object_id": String(instance.get_meta(&"object_id")),
		"building_id": String(instance.get_meta(&"building_id")),
		"owner": String(instance.get_meta(&"owner", Permissions.OWNER_WORLD)),
		"access": String(instance.get_meta(&"access", Permissions.ACCESS_OWNER)),
		"position": WorldPosition.place_of(instance).to_list(),
		"rotation_y": instance.global_rotation.y,
		"project": (instance.get_meta(&"project") as Dictionary).duplicate(true) if instance.has_meta(&"project") else {},
	}


## Ein gespeichertes Gebäude wieder aufstellen (ohne Kosten, ohne Effekte). Gibt das neue Gebäude zurück;
## null, wenn es schon steht (gleiche Objekt-ID) oder der Bauplan fehlt.
func restore_building(data: Dictionary) -> Node3D:
	var container: Node3D = get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	var building: BuildingData = GameData.get_building(String(data.get("building_id", "")))
	var object_id: String = String(data.get("object_id", ""))
	if container == null or object_id.is_empty():
		return null
	if building == null:
		push_warning("Server: Unbekannter Bauplan «%s» im Spielstand." % data.get("building_id"))
		return null
	if find_building(object_id) != null:
		return null
	var place: WorldPosition = WorldPosition.from_list(data.get("position", [0, 0, 0]))
	if place == null:
		push_warning("Server: Ein Gebäude im Spielstand hat keinen gültigen Platz («%s»)." % object_id)
		return null
	var placement := Transform3D(Basis(Vector3.UP, float(data.get("rotation_y", 0.0))), place.scene())
	var instance: Node3D = _spawn_building(container, building, placement, object_id,
		String(data.get("owner", Permissions.OWNER_WORLD)), place)
	instance.set_meta(&"access", String(data.get("access", Permissions.ACCESS_OWNER)))
	if instance is BuildProject:
		var project: Dictionary = data.get("project", {})
		(instance as BuildProject).set_project(project if not project.is_empty() else ProjectService.new_project())
	elif instance is HomePlot:
		(instance as HomePlot).set_project(data.get("project", {}))
	elif instance is HomePiece:
		instance.set_meta(HomePiece.META, data.get("project", {}))
		(instance as HomePiece).refresh()
	return instance


## Baustelle des ganzen Tals anlegen (CommunitySite), falls es sie noch nicht gibt. Alle dürfen mithelfen.
func place_community_building(building: BuildingData, placement: Transform3D) -> BuildProject:
	var container: Node3D = get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if container == null or community_site(building.id) != null:
		return community_site(building.id)
	var site := _spawn_building(container, building, placement, "tal_" + building.id, Permissions.OWNER_WORLD) as BuildProject
	site.set_meta(&"access", Permissions.ACCESS_ALL)
	site.set_project(ProjectService.new_project())
	return site


## Der Bau des ganzen Tals mit diesem Bauplan (null = nicht in der Welt).
func community_site(building_id: String) -> BuildProject:
	return find_building("tal_" + building_id) as BuildProject


## Ein Gebäude ohne Prüfung entfernen (Spielstand, Meldung des Servers). Gibt true zurück, wenn es da war.
func forget_building(object_id: String) -> bool:
	var instance: Node3D = find_building(object_id)
	if instance == null:
		return false
	instance.get_parent().remove_child(instance)
	instance.queue_free()
	return true


## Gebäude mit dieser Objekt-ID (oder null).
func find_building(object_id: String) -> Node3D:
	var container: Node3D = get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if container == null or object_id.is_empty():
		return null
	var known: Variant = _buildings_by_id.get(object_id)
	if is_instance_valid(known) and (known as Node3D).get_parent() == container:
		return known
	_buildings_by_id.erase(object_id)
	return null


## Setzt alles zurück (nach «Spiel verlassen» und für Tests). Speichert nichts – das macht vorher SaveSession.
func reset() -> void:
	for player_id: int in _states:
		leisure.forget(player_id)
		feedback.forget(player_id)
	_states.clear()
	_last_hits.clear()
	_last_villages.clear()
	_knot_exams.clear()
	_player_nodes.clear()
	departments.clear()
	groups.clear()
	chat.clear()
	horses.clear()
	boats.clear()
	pranks.clear()
	exploration.clear()
	fires.clear()
	asks.clear()
	trades.clear()
	travel.clear()
	talks.clear()
	activity.clear()


## Anzeigename eines Spielers: Pfadiname, sonst der gewählte Spielername.
func display_name_of(player_id: int) -> String:
	var state: PlayerState = get_state(player_id)
	if state != null and not state.pfadiname.is_empty():
		return state.pfadiname
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	if sync != null and not sync.name_of(player_id).is_empty():
		return sync.name_of(player_id)
	if player_id == LOCAL_PLAYER_ID and not Network.player_name.is_empty():
		return NameFilter.clean(Network.player_name, player_id)
	return tr("Pfadi %d") % player_id


# --------------------------------------------------------------------------------------------
# Anfragen
# --------------------------------------------------------------------------------------------

## Sammeln an einem Sammelpunkt (Totholz, Steine …).
func request_gather(player_id: int, point: GatherPoint, quality: float = 1.0, tool_id: String = "") -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return RequestResult.failure("Unbekannter Spieler.")
	if not point.is_available():
		return _fail(player_id, "Hier ist gerade nichts mehr zu holen.")
	if not _is_near(player_id, point.global_position, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var source: GatherSourceData = point.source
	if not state.progression.has_skill(source.required_skill, source.required_level):
		return _fail(player_id, tr("Dafür brauchst du %s.") % GameData.skill_text(source.required_skill, source.required_level))
	var tool: ItemData = source.pick_tool(state.inventory, tool_id)
	if source.needs_tool and tool == null:
		return _fail(player_id, tr("Dafür brauchst du %s.") % source.tool_names())
	var amount: int = point.amount_with(tool)
	if not state.inventory.can_add(source.item.id, amount):
		return _fail(player_id, "Dein Rucksack ist voll.")
	if source.is_hard_work() and not _may_hit(player_id):
		return RequestResult.failure("Zu schnell.")
	if not point.hit(source.hits_for(tool), clampf(quality, 0.0, 1.0)):
		return RequestResult.success()  # noch nicht fertig
	state.inventory.add(source.item.id, amount)
	point.deplete()
	gather_point_depleted.emit(point)
	_notify(player_id, tr("+%d %s") % [amount, source.item.display_name])
	count_stats(player_id, {"gathered": amount, "gathered:" + source.item.id: amount})
	_spend_energy(player_id, "gather")
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Ein Schlag auf einen Baum, einen liegenden Stamm oder einen Stein der Landschaft (HarvestField).
## Material gibt es erst mit dem letzten Schlag. quality (0–1): wie gut er war (WorkGame), tool_id: womit (leer = bestes Werkzeug).
func request_harvest(player_id: int, spot_id: String, quality: float = 1.0, tool_id: String = "") -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var player_node: Node3D = get_player_node(player_id)
	var field: HarvestField = harvest_field()
	if state == null or player_node == null or field == null:
		return RequestResult.failure("Unbekannter Spieler.")
	var step: HarvestStep = field.current_step(spot_id)
	if step == null:
		return _fail(player_id, "Hier ist gerade nichts mehr zu holen.")
	var place: Vector3 = field.work_position(spot_id, player_node.global_position)
	if not _is_near(player_id, place, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	if not state.progression.has_skill(step.required_skill, step.required_level):
		return _fail(player_id, tr("Dafür brauchst du %s.") % GameData.skill_text(step.required_skill, step.required_level))
	var tool: ItemData = step.pick_tool(state.inventory, tool_id)
	if step.needs_tool and tool == null:
		return _fail(player_id, tr("Dafür brauchst du %s.") % step.tool_names())
	var amount: int = field.current_amount(spot_id, tool)
	if amount > 0 and not state.inventory.can_add(step.item.id, amount):
		return _fail(player_id, "Dein Rucksack ist voll.")
	if not _may_hit(player_id):
		return RequestResult.failure("Zu schnell.")
	if not field.hit(spot_id, step.hits_for(tool), player_node.global_position, clampf(quality, 0.0, 1.0)):
		return RequestResult.success()  # noch nicht fertig
	if amount <= 0:
		return RequestResult.success()  # Schössling: gibt nichts
	state.inventory.add(step.item.id, amount)
	_notify(player_id, tr("+%d %s") % [amount, step.item.display_name])
	count_stats(player_id, {"gathered": amount, "gathered:" + step.item.id: amount})
	_spend_energy(player_id, "gather")
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Eine Figur ansprechen: erledigt passende Quest-Ziele und liefert, was die Figur sagt.
func request_talk(player_id: int, npc: Npc) -> TalkResult:
	var state: PlayerState = get_state(player_id)
	if state == null or not _is_near(player_id, npc.global_position, GameData.rules.max_use_distance):
		return null
	var npc_id: String = npc.data.id
	talks.begin(player_id, npc)
	count_first(player_id, "talked:" + npc_id, "people_met")
	var answer: String = _answer_of(state, npc_id)
	var finished: Array[QuestData] = _process_quest_event(player_id,
		QuestEvent.new(QuestEvent.NPC_TALKED, npc_id))
	share_with_group(player_id, QuestEvent.new(QuestEvent.NPC_TALKED, npc_id))
	if npc_id == GameData.camp_rules.depot_npc:
		camps.ground.hand_out(player_id)

	var result := TalkResult.new()
	result.npc_id = npc_id
	result.npc_name = npc.data.display_name
	if not npc.is_in_scene:
		result.offers = _get_offers(state, npc_id)
	var naming: PfadinameObjective = _current_pfadiname_objective(state)
	result.choose_pfadiname = naming != null and naming.npc_id == npc_id
	var exam: KnotExamObjective = _current_knot_exam(state)
	if exam != null and exam.npc_id == npc_id and not exam.needs_practice(state):
		_knot_exams[player_id] = exam.knot_ids.pick_random()
		result.knot_exam = _knot_exams[player_id]
	var shop: ShopData = GameData.get_shop_of_npc(npc_id)
	result.shop_id = shop.id if shop != null and not npc.is_in_scene else ""
	var host: CampHostData = GameData.get_camp_host_of_npc(npc_id)
	result.host_id = host.id if host != null and not npc.is_in_scene else ""
	result.signs_pass = not npc.is_in_scene
	var companions: CompanionManager = companion_manager()
	if npc.data.can_accompany and companions != null and not npc.is_in_scene:
		if companions.owner_of(npc_id) == player_id:
			result.companion = "dismiss"
		elif companions.owner_of(npc_id) < 0 and companions.companion_of(player_id) == null:
			result.companion = "come"
	var reminder: String = _reminder_of(state, npc_id)
	if not finished.is_empty():
		result.text = finished[-1].completion_text
	elif not answer.is_empty():
		result.text = answer
	elif not reminder.is_empty():
		result.text = reminder
		if not result.offers.is_empty():
			result.text += "\n\n" + tr(result.offers[0].offer_text)
		elif npc.has_special_greeting():
			result.text += "\n\n" + tr(npc.current_greeting())
	elif not result.offers.is_empty():
		result.text = result.offers[0].offer_text
	else:
		result.text = npc.current_greeting()
	var closed_job: JobData = _closed_job_of(npc_id)
	if closed_job != null and finished.is_empty():
		result.text += tr("\n\n(%s: Schichten von %d bis %d Uhr.)") % [closed_job.display_name,
			closed_job.open_from_hour, closed_job.open_to_hour]
	var locked: QuestData = _locked_quest_of(state, npc_id)
	if locked != null and finished.is_empty():
		result.text += tr("\n\n(Für «%s» brauchst du %s.)") % [tr(locked.title),
			GameData.skill_text(locked.required_skill, locked.required_level)]
	var resting: QuestData = _resting_quest_of(state, npc_id)
	if resting != null and finished.is_empty():
		result.text += tr("\n\n(«%s»: Im Moment ist alles sauber. In etwa %d Minuten gibt es wieder etwas zu tun.)") % [tr(resting.title),
			ceili(state.quest_log.seconds_until_ready(resting.id) / 60.0)]
	var waiting: QuestData = _waiting_quest_of(state, npc_id)
	if waiting != null and finished.is_empty():
		result.text += tr("\n\n(«%s» gibt es nur %s – komm dann wieder.)") % [waiting.title,
			waiting.conditions_text()]
	return result


## Eine Quest annehmen (nur bei der Figur, die sie vergibt).
func request_accept_quest(player_id: int, quest_id: String) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var quest: QuestData = GameData.get_quest(quest_id)
	if state == null or quest == null:
		return RequestResult.failure("Unbekannte Quest.")
	if quest.category == "daily":
		# Gute Taten nimmt man am Brett an – und nur die, die dort für diesen Spieler hängen.
		if not _is_near_group(player_id, DeedBoard.GROUP):
			return _fail(player_id, "Gute Taten findest du am Gute-Tat-Brett.")
		if quest.id not in state.deed_board.offered:
			return _fail(player_id, "Diese Aufgabe hängt nicht am Brett.")
	elif not _is_near_npc(player_id, quest.giver_npc_id):
		return _fail(player_id, tr("Du musst bei %s sein.") % _npc_name(quest.giver_npc_id))
	var job: JobData = GameData.get_job_of_quest(quest.id)
	if job != null and not job.is_open_at(current_hour()):
		return _fail(player_id, tr("%s: Schichten gibt es von %d bis %d Uhr.") % [job.display_name,
			job.open_from_hour, job.open_to_hour])
	if not state.progression.has_skill(quest.required_skill, quest.required_level):
		return _fail(player_id, tr("Dafür brauchst du %s.") % GameData.skill_text(quest.required_skill, quest.required_level))
	if not is_quest_available_now(quest):
		return _fail(player_id, tr("«%s» gibt es nur %s.") % [quest.title, quest.conditions_text()])
	if not HomeService.can_accept(get_tree(), state, quest) or not state.quest_log.accept(quest):
		return _fail(player_id, "Diese Aufgabe kannst du jetzt nicht annehmen.")
	if quest.category == "daily":
		state.deed_board.take(quest.id)
	_notify(player_id, tr("Neue Aufgabe: %s") % quest.title)
	# Vielleicht ist das erste Ziel schon erfüllt (z. B. Holz schon im Rucksack).
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Ein Objekt mit interaction_id wurde benutzt (für Quest-Ziele «interact»).
func request_interact(player_id: int, interactable: Interactable) -> RequestResult:
	if get_state(player_id) == null:
		return RequestResult.failure("Unbekannter Spieler.")
	if not _is_near(player_id, interactable.global_position, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var quest_log: QuestLog = get_state(player_id).quest_log
	var before: Dictionary = quest_log.to_dict()
	var due: Dictionary[String, String] = _interact_steps_due(player_id, interactable.interaction_id)
	var steps_before: Dictionary = _progress_of_active(quest_log)
	_process_quest_event(player_id,
		QuestEvent.new(QuestEvent.OBJECT_INTERACTED, interactable.interaction_id))
	var group_helped: bool = share_with_group(player_id,
		QuestEvent.new(QuestEvent.OBJECT_INTERACTED, interactable.interaction_id))
	if quest_log.to_dict() != before:
		_spend_energy(player_id, "task")  # ein Arbeitsschritt (Job, gute Tat …) wurde erledigt
		# Rückmeldung für Zwischenschritte (am Schluss meldet sich «Aufgabe erledigt: …» selbst).
		for quest_id: String in due:
			if quest_log.is_active(quest_id):
				_notify(player_id, tr("Erledigt: %s") % due[quest_id])
		_notify_progress(player_id, steps_before)
		return RequestResult.success()
	if interactable.quest_only and not group_helped:
		return _fail(player_id, _why_interaction_useless(player_id, interactable.interaction_id))
	return RequestResult.success()


## Durch eine Tür in eine Story-Instanz hinein oder aus ihr hinaus.
func request_use_door(player_id: int, door: InstanceDoor) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var instances: StoryInstances = _instances()
	if state == null or door == null or instances == null:
		return RequestResult.failure("Hier geht es nicht weiter.")
	if not _is_near(player_id, door.global_position, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	if door.is_exit():
		var back: WorldPosition = instances.get_return_position(player_id)
		var yaw: float = instances.get_return_yaw(player_id)
		if instances.get_instance_of(player_id) == null:
			return RequestResult.failure("Du bist in keiner Instanz.")
		instances.close_for(player_id)
		teleport_player(player_id, back, yaw)
		return RequestResult.success()
	if not instances.has_instance(door.instance_id):
		return RequestResult.failure("Unbekannte Instanz.")
	if not door.required_quest.is_empty() and not state.quest_log.is_active(door.required_quest):
		return _fail(player_id, door.closed_text)
	if door.required_item != null and state.inventory.count(door.required_item.id) == 0:
		return _fail(player_id, tr("Werkzeug benötigt: %s") % door.required_item.display_name)
	horses.force_dismount(player_id)  # Pferde warten vor der Tür
	boats.force_leave(player_id)
	var outside: WorldPosition = WorldPosition.of(_player_nodes[player_id].global_position)
	var spawn: Transform3D = instances.open_for(player_id, door.instance_id, outside,
		door.global_rotation.y + PI)
	teleport_player(player_id, WorldPosition.of(spawn.origin), spawn.basis.get_euler().y)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.LOCATION_REACHED, door.instance_id))
	return RequestResult.success()


## Knoten-Minispiel: Der Spieler hat das Seil in dieser Reihenfolge geführt (Punkt-Indizes).
## Nur an einer Knotentafel; manche bauen auf anderen auf (KnotData.needs).
func request_tie_knot(player_id: int, knot_id: String, sequence: PackedInt32Array) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var knot: KnotData = GameData.get_knot(knot_id)
	if state == null or knot == null:
		return RequestResult.failure("Diesen Knoten gibt es nicht.")
	if not _is_near_group(player_id, KnotTable.GROUP):
		return _fail(player_id, "Knoten übst du an einer Knotentafel.")
	if not is_knot_unlocked(state, knot):
		return _fail(player_id, "Dieser Knoten baut auf anderen auf. Lerne zuerst diese.")
	if not knot.is_correct(sequence):
		return _fail(player_id, "Der Knoten hält nicht – versuch es nochmals.")
	var first_time: bool = state.progression.get_stat("knot:" + knot.id) == 0
	var xp: int = state.progression.repeat_xp("knot:" + knot.id, knot.reward_xp, ServerTime.week_index(),
		first_time)
	count_stats(player_id, {"knot:" + knot.id: 1, "knots_tied": 1})
	if first_time:
		count_stat(player_id, "knots_learned")
		_notify(player_id, tr("Neuer Knoten gelernt: %s") % knot.display_name)
	else:
		_notify(player_id, tr("%s geknüpft") % knot.display_name)
	grant_xp(player_id, xp, knot.reward_skills)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, "knot:" + knot.id))
	return RequestResult.success()


## Knotenprüfung: Der Spieler zeigt einer Figur den Knoten, den sie sich beim Ansprechen gewünscht hat.
## Ein falscher Griff heisst: zuerst nochmals an der Knotentafel üben (KnotExamObjective).
func request_show_knot(player_id: int, knot_id: String, sequence: PackedInt32Array) -> RequestResult:
	var knot: KnotData = GameData.get_knot(knot_id)
	if get_state(player_id) == null or knot == null or _knot_exams.get(player_id, "") != knot_id:
		return RequestResult.failure("Diesen Knoten will gerade niemand sehen.")
	var objective: KnotExamObjective = _current_knot_exam(get_state(player_id))
	if objective == null or not _is_near_npc(player_id, objective.npc_id):
		return _fail(player_id, "Dafür musst du bei der Figur sein.")
	_knot_exams.erase(player_id)
	var holds: bool = knot.is_correct(sequence)
	var finished: Array[QuestData] = _process_quest_event(player_id, QuestEvent.new(QuestEvent.KNOT_SHOWN, knot_id, 1 if holds else 0))
	if not holds:
		return _fail(player_id, tr("So hält der %s nicht. Üb ihn nochmals an der Knotentafel und komm dann wieder.") % tr(knot.display_name))
	_notify(player_id, tr("%s geknüpft") % tr(knot.display_name))
	if not finished.is_empty():
		player_message.emit(player_id, _npc_name(objective.npc_id), finished[0].completion_text)
	return RequestResult.success()


## Feuer-Minispiel: Der Spieler hat die Feuerstelle in dieser Reihenfolge vorbereitet (Indizes in FireGameData.steps).
func request_light_fire(player_id: int, fire: Campfire, sequence: PackedInt32Array) -> RequestResult:
	if get_state(player_id) == null or fire == null:
		return RequestResult.failure("Hier ist keine Feuerstelle.")
	if not _is_near(player_id, fire.global_position, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	if not GameData.fire_game.is_correct(sequence):
		return _fail(player_id, "So brennt das Feuer nicht – versuch es nochmals.")
	fires.light(player_id, fire)
	_process_quest_event(player_id,
		QuestEvent.new(QuestEvent.MINIGAME_DONE, FireGameData.PREFIX + fire.quest_interaction_id))
	return RequestResult.success()


## Karte lesen: Der Spieler hat diese Stelle der Welt angeklickt (x = Osten, y = Süden). Zählt nur, wenn eine Aufgabe danach fragt.
func request_mark_map(player_id: int, place: Vector2) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return RequestResult.failure("Unbekannter Spieler.")
	var direction: String = ""
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as MapObjective
		if objective == null:
			continue
		if objective.is_hit(place):
			_notify(player_id, "Gefunden! Die Stelle ist jetzt auf deiner Karte markiert.")
			_process_quest_event(player_id, QuestEvent.new(QuestEvent.MAP_MARKED, objective.mark_id))
			_reach_places_around(player_id)
			return RequestResult.success()
		direction = objective.direction_from(place)
	if direction.is_empty():
		return RequestResult.failure("Gerade sucht keine Aufgabe eine Stelle auf der Karte.")
	return _fail(player_id, tr("Noch nicht ganz: Such weiter %s.") % direction)


# Wer schon am nächsten Ziel steht, soll nicht zuerst hinaus- und wieder hineinlaufen müssen.
func _reach_places_around(player_id: int) -> void:
	for location: QuestLocation in get_tree().get_nodes_in_group(QuestLocation.GROUP):
		if location.overlaps_body(_player_nodes[player_id]):
			_process_quest_event(player_id, QuestEvent.new(QuestEvent.LOCATION_REACHED, location.location_id))


## Eine Wissensfrage (data/knowledge/) bei der Figur beantworten, die sie abnimmt. Falsch geraten kostet nichts, man darf gleich nochmals.
## Gefragt wird nur, was zur eigenen Stufe gehört (PassExam).
func request_answer(player_id: int, question_id: String, choice: int) -> RequestResult:
	var knowledge: KnowledgeData = GameData.get_knowledge(question_id)
	if get_state(player_id) == null or knowledge == null or choice < 0 or choice >= knowledge.answers.size():
		return RequestResult.failure("Diese Frage gibt es nicht.")
	if not _is_near_npc(player_id, knowledge.examiner):
		return _fail(player_id, tr("Diese Frage beantwortest du bei %s.") % _npc_name(knowledge.examiner))
	if not PassExam.open_questions(get_state(player_id).progression).has(knowledge):
		return _fail(player_id, "Diese Frage brauchst du in deiner Stufe gerade nicht.")
	if choice != knowledge.correct:
		return _fail(player_id, "Das stimmt noch nicht – überleg nochmals.")
	raise_stat(player_id, BadgeTask.KNOWLEDGE_PREFIX + question_id, 1)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))  # Unterschriften-Ziele (SignatureObjective)
	return RequestResult.success()


## In die nächste Stufe aufsteigen (Wolf → Pfadi → Pio → Rover), wenn alle nötigen Abzeichen verdient sind.
## Zähler laufen immer mit: Was man für die neue Stufe schon getan hat, zählt sofort.
func request_rise_stage(player_id: int) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null or state.progression.next_stage().is_empty():
		return RequestResult.failure("Eine höhere Stufe gibt es nicht.")
	if not state.progression.can_rise(GameData.get_all_badges()):
		var progress: Vector2i = state.progression.stage_progress(GameData.get_all_badges())
		return _fail(player_id, tr("Dafür fehlen dir noch %d Abzeichen deiner Stufe.") % (progress.y - progress.x))
	state.progression.rise()
	_notify(player_id, tr("Willkommen in der neuen Stufe: %s!") % tr(BadgeData.stage_name(state.progression.stage)))
	_check_badges(player_id)
	return RequestResult.success()


## Kurs am Übungsposten (data/lessons/) abschliessen: Der Server prüft alle Antworten nochmals.
## exam = im Prüfungsmodus gelöst, das gibt es nur bei Kursen mit Karte.
func request_lesson(player_id: int, lesson_id: String, answers: PackedStringArray, exam: bool = false) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var lesson: LessonData = GameData.get_lesson(lesson_id)
	if state == null or lesson == null:
		return RequestResult.failure("Diesen Kurs gibt es nicht.")
	if not _is_near_group(player_id, LessonPost.GROUP):
		return _fail(player_id, "Kurse machst du an einem Übungsposten.")
	if not lesson.is_solved_by(answers):
		return _fail(player_id, "Da stimmt noch etwas nicht – versuch es nochmals.")
	var key: String = LessonData.PREFIX + lesson.id
	var first_time: bool = state.progression.get_stat(key) == 0
	var xp: int = state.progression.repeat_xp(key, lesson.reward_xp, ServerTime.week_index(), first_time)
	count_stats(player_id, {key: 1, "lessons_done": 1})
	if first_time:
		count_stats(player_id, {"lessons_learned": 1, LessonData.TOPIC_COUNTER + lesson.topic: 1})
	if exam and not lesson.sheet.is_empty():
		raise_stat(player_id, LessonData.EXAM_PREFIX + lesson.id, 1)
		_notify(player_id, tr("Prüfung bestanden: %s") % tr(lesson.display_name))
	else:
		_notify(player_id, tr("Kurs geschafft: %s") % tr(lesson.display_name))
	grant_xp(player_id, xp, lesson.reward_skills)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, key))
	return RequestResult.success()


## Ist ein Knoten lernbar? Er braucht nur, worauf er aufbaut (KnotData.needs). Was man schon kann, bleibt offen.
static func is_knot_unlocked(state: PlayerState, knot: KnotData) -> bool:
	if state.progression.get_stat("knot:" + knot.id) > 0:
		return true
	return knot.needs.all(func(needed: String) -> bool: return state.progression.get_stat("knot:" + needed) > 0)


## Pfadinamen wählen (Taufe bei der Eule). Nur Namen aus data/story/pfadinamen.tres, nur einmal.
func request_choose_pfadiname(player_id: int, pfadiname: String) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null or pfadiname not in GameData.pfadinamen.names:
		return RequestResult.failure("Diesen Namen gibt es nicht.")
	if not state.pfadiname.is_empty():
		return _fail(player_id, tr("Du hast schon einen Pfadinamen: %s.") % state.pfadiname)
	var objective: PfadinameObjective = _current_pfadiname_objective(state)
	if objective == null or not _is_near_npc(player_id, objective.npc_id):
		return _fail(player_id, "Den Pfadinamen bekommst du in der Taufe.")
	state.pfadiname = pfadiname
	quests_changed.emit(player_id)  # Pfadiname gehört zum gespeicherten Zustand
	raise_stat(player_id, "pfadiname", 1)
	_notify(player_id, tr("Dein Pfadiname: %s") % pfadiname)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.PFADINAME_CHOSEN, pfadiname))
	return RequestResult.success()


## Gute-Tat-Brett lesen: füllt das Brett des Spielers auf (neuer Tag?) und liefert die Aufgaben.
func request_use_board(player_id: int, board: DeedBoard) -> TalkResult:
	var state: PlayerState = get_state(player_id)
	if state == null or board == null \
			or not _is_near(player_id, board.global_position, GameData.rules.max_use_distance):
		return null
	state.deed_board.refill(ServerTime.day_index(), GameData.get_good_deed_pool().filter(
			func(quest: QuestData) -> bool: return state.quest_log.seconds_until_ready(quest.id) == 0),
		state.quest_log.get_active_ids(), GameData.good_deeds,
		hash(state.account_id) + ServerTime.day_index())
	var result := TalkResult.new()
	result.npc_name = "Gute-Tat-Brett"
	# Zettel mit Bedingung (z. B. «nur bei Regen») bleiben hängen, sind aber erst dann anzunehmen.
	var later: Array[String] = []
	for quest_id: String in state.deed_board.offered:
		var quest: QuestData = GameData.get_quest(quest_id)
		if is_quest_available_now(quest):
			result.offers.append(quest)
		else:
			later.append(tr("«%s» %s") % [quest.title, quest.conditions_text()])
	if result.offers.is_empty() and later.is_empty():
		result.text = "Im Moment hängt nichts am Brett. Morgen früh kommen neue Zettel dazu."
	elif result.offers.is_empty():
		result.text = tr("Die Zettel am Brett gelten erst später.")
	else:
		result.text = "«Jeden Tag eine gute Tat.» Such dir einen Zettel aus – nichts davon läuft ab."
	if not later.is_empty():
		result.text += tr("\n\n(Erst später: %s.)") % "; ".join(later)
	return result


## Ausruhen auf einer Bank oder einem Baumstamm: gibt Energie zurück.
func request_rest(player_id: int, spot: Node3D) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null or spot == null or not spot.is_in_group(RestSpot.GROUP):
		return RequestResult.failure("Hier kann man nicht rasten.")
	if not _is_near(player_id, spot.global_position, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var gained: float = 0.0
	for need: NeedData in GameData.get_all_needs():
		gained += state.needs.change(need.id, need.rest_amount)
	count_stat(player_id, "rests")
	if gained <= 0.0:
		_notify(player_id, "Du bist ausgeruht.")
	else:
		_notify(player_id, tr("Kurze Pause: +%d Energie") % roundi(gained))
	return RequestResult.success()


## Im Regen gesprungen (für das geheime Abzeichen «Im Regen getanzt»). Der Server prüft das Wetter selbst.
func request_rain_jump(player_id: int) -> RequestResult:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if get_state(player_id) == null or clock == null or clock.weather() == null or clock.weather().rain <= 0.0:
		return RequestResult.failure("Es regnet nicht.")
	count_stat(player_id, "rain_jumps")
	return RequestResult.success()


## Etwas aus dem Rucksack essen (ItemData.energy > 0).
func request_eat(player_id: int, item_id: String) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var item: ItemData = GameData.get_item(item_id)
	if state == null or item == null or item.energy <= 0:
		return RequestResult.failure("Das kann man nicht essen.")
	if state.inventory.count(item_id) <= 0:
		return _fail(player_id, "Davon hast du nichts mehr.")
	if state.needs.value("energy") >= GameData.get_need("energy").max_value:
		return _fail(player_id, "Du bist satt und voller Energie.")
	state.inventory.remove(item_id, 1)
	state.needs.change("energy", item.energy)
	_notify(player_id, tr("%s gegessen: +%d Energie") % [item.display_name, item.energy])
	count_stat(player_id, "meals")
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Im Laden kaufen. Preis = ItemData.buy_price × Menge.
func request_buy(player_id: int, shop_id: String, item_id: String, amount: int) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var shop: ShopData = GameData.get_shop(shop_id)
	var item: ItemData = GameData.get_item(item_id)
	if state == null or shop == null or item == null or amount <= 0 or amount > item.max_stack \
			or not shop.sells(item_id) or item.buy_price <= 0:
		return RequestResult.failure("Das gibt es hier nicht.")
	if not _is_near_npc(player_id, shop.npc_id):
		return _fail(player_id, "Du musst im Laden sein.")
	if not state.progression.is_unlocked(item):
		return _fail(player_id, tr(item.needs_text))
	var price: int = item.buy_price * amount
	if state.progression.batzen < price:
		return _fail(player_id, tr("Dafür reichen deine Batzen nicht (%d nötig).") % price)
	if not state.inventory.can_add(item_id, amount):
		return _fail(player_id, "Dein Rucksack ist voll.")
	state.progression.spend_batzen(price)
	state.inventory.add(item_id, amount)
	_notify(player_id, tr("Gekauft: %d %s für %d Batzen") % [amount, item.display_name, price])
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Ein Kleidungsstück kaufen. Es kommt in den Kleiderschrank, nicht in den Rucksack.
func request_buy_garment(player_id: int, shop_id: String, garment_id: String) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var shop: ShopData = GameData.get_shop(shop_id)
	var garment: GarmentData = GameData.get_garment(garment_id)
	if state == null or shop == null or garment == null or not garment in shop.garments_for_sale or garment.price <= 0:
		return RequestResult.failure("Das gibt es hier nicht.")
	if not _is_near_npc(player_id, shop.npc_id):
		return _fail(player_id, "Du musst im Laden sein.")
	if state.wardrobe.has(garment_id):
		return _fail(player_id, "Das hast du schon.")
	if state.progression.batzen < garment.price:
		return _fail(player_id, tr("Dafür reichen deine Batzen nicht (%d nötig).") % garment.price)
	state.wardrobe.add(garment_id)
	state.progression.spend_batzen(garment.price)  # meldet auch den neuen Kleiderschrank
	_notify(player_id, tr("Gekauft: %s für %d Batzen") % [tr(garment.display_name), garment.price])
	return RequestResult.success()


## Was die Figur wirklich trägt: das gewünschte Aussehen mit eigenen Kleidern und dem verdienten Abzeichen.
func dress(player_id: int, look: CharacterLook) -> CharacterLook:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return look
	if state.wardrobe.adopt(look):
		state.progression.changed.emit.call_deferred()
	return state.fit_look(look)


## Im Laden verkaufen. Erlös = ItemData.sell_price × Menge; was ein Dorf sucht, bringt mehr (Settlement).
func request_sell(player_id: int, shop_id: String, item_id: String, amount: int) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var shop: ShopData = GameData.get_shop(shop_id)
	var item: ItemData = GameData.get_item(item_id)
	if state == null or shop == null or item == null or amount <= 0 or not shop.buys(item):
		return RequestResult.failure("Das kauft dieser Laden nicht.")
	if not _is_near_npc(player_id, shop.npc_id):
		return _fail(player_id, "Du musst im Laden sein.")
	if state.inventory.count(item_id) < amount:
		return _fail(player_id, "So viel hast du nicht.")
	state.inventory.remove(item_id, amount)
	var earned: int = Settlement.sell_price(get_tree(), shop, item, get_player_node(player_id).global_position) * amount
	state.progression.add_batzen(earned)
	_notify(player_id, tr("Verkauft: %d %s für %d Batzen") % [amount, item.display_name, earned])
	count_stat(player_id, "sold", amount)  # prüft auch die Abzeichen
	return RequestResult.success()


## Ein Spieler hat einen Quest-Ort betreten.
func request_reach_location(player_id: int, location: QuestLocation) -> RequestResult:
	var player_node: Node3D = _player_nodes.get(player_id)
	if get_state(player_id) == null or player_node == null:
		return RequestResult.failure("Unbekannter Spieler.")
	# Der Server prüft selbst, ob die Figur wirklich im Bereich steht.
	if not location.overlaps_body(player_node):
		return RequestResult.failure("Nicht am Ort.")
	if not StoryWeaver.is_generated(location.location_id):  # erfundene Orte gibt es endlos viele
		raise_stat(player_id, "location:" + location.location_id, 1)
	endless.on_location_reached(player_id, location.location_id)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.LOCATION_REACHED, location.location_id))
	return RequestResult.success()



## Ein Spieler hat einen Entdeckungsort betreten. Beim ersten Mal: Erfahrung, Meldung, Banner.
func request_discover(player_id: int, spot: DiscoverySpot) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var player_node: Node3D = _player_nodes.get(player_id)
	if state == null or player_node == null:
		return RequestResult.failure("Unbekannter Spieler.")
	# Der Server prüft selbst, ob die Figur wirklich im Bereich steht.
	if not spot.overlaps_body(player_node):
		return RequestResult.failure("Nicht am Ort.")
	var discovery: DiscoveryData = spot.discovery
	if discovery.counter == Settlement.COUNTER and _last_villages.get(player_id, "") != discovery.id:
		_last_villages[player_id] = discovery.id  # hinaus und wieder hinein ist kein anderes Dorf
		_process_quest_event(player_id, QuestEvent.new(QuestEvent.VILLAGE_VISITED, discovery.id))
	return discover(player_id, discovery)


## Bucht eine Entdeckung, wenn sie für diese Person neu ist. Der Aufrufer hat geprüft, dass sie wirklich dort ist.
func discover(player_id: int, discovery: DiscoveryData) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var key: String = "discovery:" + discovery.id
	if state.progression.get_stat(key) > 0:
		return RequestResult.failure("Schon entdeckt.")  # still: kein Hinweis bei jedem Vorbeigehen
	state.progression.raise_stat(key, 1)
	_notify(player_id, tr("Entdeckt: %s") % discovery.display_name)
	place_discovered.emit(player_id, discovery)
	grant_xp(player_id, discovery.reward_xp, discovery.reward_skills)
	count_stat(player_id, discovery.counter)  # prüft auch die Abzeichen
	return RequestResult.success()


## Etwas an einer Werkstation herstellen.
func request_craft(player_id: int, recipe_id: String) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var recipe: RecipeData = GameData.get_recipe(recipe_id)
	if state == null or recipe == null:
		return RequestResult.failure("Unbekanntes Rezept.")
	if not _is_near_station(player_id, recipe.station_id):
		return _fail(player_id, "Dafür brauchst du eine Werkstation in der Nähe.")
	if not state.progression.has_skill(recipe.required_skill, recipe.required_level):
		return _fail(player_id, tr("Dafür brauchst du %s.") % GameData.skill_text(recipe.required_skill, recipe.required_level))
	if not state.inventory.has_all(recipe.ingredients):
		return _fail(player_id, "Dir fehlt Material.")
	if not state.inventory.can_add_all([recipe.result], recipe.ingredients):
		return _fail(player_id, "Dein Rucksack ist voll.")
	for ingredient: ItemAmount in recipe.ingredients:
		state.inventory.remove(ingredient.item.id, ingredient.amount)
	state.inventory.add(recipe.result.item.id, recipe.result.amount)
	_notify(player_id, tr("Hergestellt: %s") % recipe.result.describe())
	count_stats(player_id, {"crafted": recipe.result.amount, "crafted:" + recipe.result.item.id: recipe.result.amount,
		"crafted_at:" + recipe.station_id: 1})
	count_first(player_id, "recipe:" + recipe.id, "recipes_made")
	_spend_energy(player_id, "craft")
	_process_quest_event(player_id,
		QuestEvent.new(QuestEvent.ITEM_CRAFTED, recipe.result.item.id, recipe.result.amount))
	return RequestResult.success()


## Ein Gebäude an einer Stelle bauen. Wem es gehört, sagt der Boden darunter. moving: siehe HomeService.request_stake.
## place: die genaue Stelle, falls die Anfrage von einem Mitspieler weit weg kommt (sonst die aus placement).
func request_build(player_id: int, building_id: String, placement: Transform3D, place: WorldPosition = null,
		moving: String = "") -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var building: BuildingData = GameData.get_building(building_id)
	var container: Node3D = get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if state == null or building == null or container == null or not building.is_for_players():
		return RequestResult.failure("Bauen ist hier nicht möglich.")
	if building is HomePlotData:
		return homes.request_stake(player_id, building as HomePlotData, placement, moving)
	if building is HomeElementData:
		return homes.request_piece(player_id, building as HomeElementData, placement, place)
	if building.is_camp_site:
		return camps.ground.request_stake(player_id, building, placement)
	if not _is_near(player_id, placement.origin, GameData.rules.max_build_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var plot: HomePlot = BuildRules.plot_for(get_tree(), building, placement)
	var in_camp: bool = plot == null and CampGround.takes(state.camp, building, placement)
	var problem: String = BuildRules.check_placement(container, building, placement, state.account_id, null, in_camp)
	if problem.is_empty() and plot == null:
		problem = CampGround.build_problem(state.camp, building, placement)
	if not problem.is_empty():
		return _fail(player_id, problem)
	if not state.progression.has_skill(building.required_skill, building.required_level):
		return _fail(player_id, tr("Dafür brauchst du %s.") % GameData.skill_text(building.required_skill, building.required_level))
	var owner_text: String = Permissions.player_owner(state.account_id)
	var approved_for: String = ""  # Abteilung, deren Beschluss diesen Bau erlaubt (DepartmentLife)
	var zone: BuildZone = BuildRules.zone_for(get_tree(), building, placement)
	if in_camp:
		owner_text = Permissions.camp_owner(state.account_id)
	elif plot != null:
		owner_text = plot.owner_text()  # was auf dem Grundstück steht, gehört zum Heim
	elif zone != null:
		var department: Department = departments.owner_of_plot(zone.plot_id)
		var role: RoleData = GameData.get_role(department.role_of(state.account_id)) if department != null else null
		if role == null:
			return _fail(player_id, "Hier baut nur die Abteilung, der dieser Platz gehört.")
		if not role.can_build:
			if not departments.life.may_build(department, building.id):
				return _fail(player_id, tr("Als %s kannst du für die Abteilung noch nicht bauen – schlag den Bau zur Abstimmung vor.") % role.display_name)
			approved_for = department.id
		owner_text = Permissions.department_owner(department.id)
	if not in_camp and _count_buildings(owner_text) >= GameData.rules.max_buildings:
		return _fail(player_id, tr("Es stehen schon %d Bauten im Land, mehr geht nicht. Bau zuerst etwas ab.") % GameData.rules.max_buildings)
	if not state.inventory.has_all(building.costs):
		return _fail(player_id, "Dir fehlt Material.")
	for cost: ItemAmount in building.costs:
		state.inventory.remove(cost.item.id, cost.amount)
	if not approved_for.is_empty():
		departments.life.use_approval(approved_for, building.id)
	var instance: Node3D = _spawn_building(container, building, placement, Uuid.v4(), owner_text, place)
	if instance is BuildProject:
		(instance as BuildProject).set_project(ProjectService.new_project())
		building_spawned.emit(instance, building)
		_notify(player_id, tr("Baustelle eingerichtet: %s – bring Material für «%s».") % [building.display_name,
			building.stages[0].display_name])
		return RequestResult.success()
	if in_camp:
		camps.ground.on_built(player_id, instance)
	building_spawned.emit(instance, building)
	_notify(player_id, tr("Gebaut: %s") % building.display_name)
	count_stats(player_id, {"built": 1, "built:" + building.id: 1})
	_spend_energy(player_id, "build")
	var event := QuestEvent.new(QuestEvent.BUILDING_BUILT, building.id)
	event.in_camp = in_camp
	_process_quest_event(player_id, event)
	return RequestResult.success()


# Wie viele Bauten dieser Besitzer im Land hat (Heime zählen nicht).
func _count_buildings(owner_text: String) -> int:
	return get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP).get_children().filter(func(instance: Node) -> bool:
		return String(instance.get_meta(&"owner", "")) == owner_text and not instance is HomePlot and not instance is HomePiece).size()


## Ein Gebäude abbauen: nur mit Recht (Permissions), Material kommt zurück (dismantle_refund_ratio).
func request_dismantle(player_id: int, instance: Node3D) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null or instance == null or BuildRules.find_building(instance) != instance:
		return RequestResult.failure("Das kann man nicht abbauen.")
	var building: BuildingData = GameData.get_building(String(instance.get_meta(&"building_id", "")))
	if building == null:
		return _fail(player_id, "Das kann man nicht abbauen.")
	if instance is HomePlot or instance is HomePiece:
		return homes.request_dismantle(player_id, instance)
	if instance is CampSite:
		return _fail(player_id, "Der Lagerplatz wird am Schluss des Lagers geräumt.")
	if building.server_only:
		return _fail(player_id, "Das kann man nicht abbauen.")
	if not _is_near(player_id, instance.global_position, GameData.rules.max_build_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var owner_text: String = String(instance.get_meta(&"owner", Permissions.OWNER_WORLD))
	if not HomeService.may_remove(instance, building, state.account_id):
		return _fail(player_id, Permissions.explain_denial(owner_text))
	if instance is BuildProject and _has_other_helpers(instance as BuildProject, state.account_id):
		return _fail(player_id, tr("Hier haben andere mitgebaut – das reisst man nicht allein ab."))
	var refund: Array[ItemAmount] = _refund_for(building, instance.get_meta(&"project", {}))
	var is_camp_build: bool = CampGround.is_camp_owner(owner_text)
	if not is_camp_build and not state.inventory.can_add_all(refund):
		return _fail(player_id, "Dein Rucksack ist zu voll für das Material.")
	var object_id: String = String(instance.get_meta(&"object_id"))
	forget_building(object_id)
	building_removed.emit(object_id)
	_notify(player_id, tr("Abgebaut: %s – Material zurück im Rucksack") % building.display_name)
	if is_camp_build:
		camps.ground.on_dismantled(player_id, object_id, refund)  # ein voller Rucksack hält das Lager nicht auf
		return RequestResult.success()
	for entry: ItemAmount in refund:
		state.inventory.add(entry.item.id, entry.amount)
	return RequestResult.success()


# --------------------------------------------------------------------------------------------
# Fortschritt (nur vom Server selbst und von Server-Systemen wie Jobs oder Story aufgerufen)
# --------------------------------------------------------------------------------------------

## Erfahrung gutschreiben (Rang + Fähigkeiten) und Aufstiege melden.
func grant_xp(player_id: int, amount: int, skill_ids: Array[String] = []) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null or amount <= 0:
		return
	var result: Dictionary = state.progression.add_xp(amount, skill_ids)
	_notify(player_id, tr("+%d Erfahrung") % amount)
	for new_rank: int in result.ranks:
		_notify(player_id, tr("Pfadi-Rang %d erreicht!") % new_rank)
	for entry: Array in result.skills:
		var skill: SkillData = GameData.get_skill(entry[0])
		var skill_name: String = skill.display_name if skill != null else String(entry[0])
		var unlock: String = GameData.unlocks_at(entry[0], entry[1])
		_notify(player_id, tr("%s Stufe %d%s") % [skill_name, entry[1], (" – neu: " + unlock) if unlock != "" else ""])
	_check_badges(player_id)


func grant_batzen(player_id: int, amount: int) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null or amount <= 0:
		return
	state.progression.add_batzen(amount)
	_notify(player_id, tr("+%d Batzen") % amount)
	_check_badges(player_id)


## Einen Zähler erhöhen (für Abzeichen), z. B. «good_deeds».
func count_stat(player_id: int, key: String, amount: int = 1) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return
	state.progression.add_stat(key, amount)
	departments.life.record_stats(player_id, {key: amount})
	_check_badges(player_id)
	_tell_quests(player_id, {key: amount})


## Mehrere Zähler auf einmal erhöhen: {Zähler: Menge}.
func count_stats(player_id: int, amounts: Dictionary) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null or amounts.is_empty():
		return
	state.progression.add_stats(amounts)
	departments.life.record_stats(player_id, amounts)
	_check_badges(player_id)
	_tell_quests(player_id, amounts)


# Zählt eine laufende Aufgabe mit (CountObjective)?
func _tell_quests(player_id: int, amounts: Dictionary) -> void:
	for key: String in amounts:
		if get_state(player_id).quest_log.waits_for(key):
			_process_quest_event(player_id, QuestEvent.new(QuestEvent.COUNTED, key, int(amounts[key])))


## Etwas zum ersten Mal erlebt: merkt sich «key» und erhöht dann «counter» (z. B. «talked:npc_eule» → «people_met»).
func count_first(player_id: int, key: String, counter: String) -> void:
	var state: PlayerState = get_state(player_id)
	if state != null and state.progression.get_stat(key) == 0:
		count_stats(player_id, {key: 1, counter: 1})


## Einen Zähler auf mindestens diesen Wert setzen (z. B. erreichtes Story-Kapitel).
func raise_stat(player_id: int, key: String, value: int) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return
	state.progression.raise_stat(key, value)
	_check_badges(player_id)


## Hauptgeschichte: alle Hauptaufgaben beginnen, deren Vorbedingungen erfüllt sind (auto_start).
## Danach erzählt der Geschichtenweber endlos weiter (EndlessStory).
func start_story(player_id: int) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return
	var tasks: Array[QuestData] = []
	for quest: QuestData in GameData.get_all_quests():
		if not quest.auto_start or _is_story_past(state.quest_log, quest) or not HomeService.can_accept(get_tree(), state, quest) \
				or not state.quest_log.accept(quest):
			continue
		if quest.category == "main":
			_notify(player_id, tr("Neue Hauptaufgabe: %s") % quest.title)
			player_message.emit(player_id, quest.title, quest.offer_text)
		else:
			tasks.append(quest)
	_announce_tasks(player_id, tasks)
	if not tasks.is_empty():
		_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	endless.continue_for(player_id)


# Beginnen mehrere Aufgaben gleichzeitig (Start-Quests in Runden), steht alles in einer einzigen Meldung.
func _announce_tasks(player_id: int, tasks: Array[QuestData]) -> void:
	if tasks.size() == 1:
		_notify(player_id, tr("Neue Aufgabe: %s") % tasks[0].title)
		player_message.emit(player_id, tasks[0].title, tasks[0].offer_text)
	elif tasks.size() > 1:
		var lines: PackedStringArray = [tr("Im Tal kann man dich brauchen. Womit du anfängst, entscheidest du:")]
		for quest: QuestData in tasks:
			lines.append("• " + tr(quest.summary if not quest.summary.is_empty() else quest.title))
		player_message.emit(player_id, tr("%d neue Aufgaben") % tasks.size(), "\n".join(lines))


# Nachträglich eingefügte Aufgaben überspringen, wenn ein alter Spielstand schon weiter ist: Läuft irgendetwas, das
# erst danach kommt (auch über mehrere Aufgaben hinweg)?
func _is_story_past(quest_log: QuestLog, quest: QuestData) -> bool:
	return _story_after(quest.id).any(func(later_id: String) -> bool:
		return quest_log.is_active(later_id) or quest_log.is_completed(later_id))


# Alle Aufgaben, die von selbst beginnen und irgendwann auf diese folgen (einmal ausgerechnet).
func _story_after(quest_id: String) -> Array:
	if not _story_order.has(quest_id):
		var result: Array = []
		var open: Array[String] = [quest_id]
		while not open.is_empty():
			var current: String = open.pop_back()
			for later: QuestData in GameData.get_all_quests():
				if later.auto_start and current in later.required_quests and later.id not in result:
					result.append(later.id)
					open.append(later.id)
		_story_order[quest_id] = result
	return _story_order[quest_id]


## Figur an eine Stelle der Welt versetzen, egal wie weit weg. Der Server bestimmt; Mitspieler werden mitgeteilt.
func teleport_player(player_id: int, place: WorldPosition, yaw: float) -> void:
	var node: Node3D = _player_nodes.get(player_id)
	if node is Player:
		(node as Player).restore_at(place, yaw)
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	if sync != null and player_id != LOCAL_PLAYER_ID:
		sync.server_teleport(player_id, place, yaw)


## Wo die Figur gespeichert wird: in einer Instanz der Platz vor der Tür (die Instanz gibt es nach dem
## Laden nicht mehr).
func position_for_save(player_id: int) -> WorldPosition:
	var instances: StoryInstances = _instances()
	if instances != null and instances.get_instance_of(player_id) != null:
		return instances.get_return_position(player_id)
	var node: Node3D = _player_nodes.get(player_id)
	return WorldPosition.of(node.global_position) if node != null else WorldPosition.new()


## Gruppenquests: Einzelaktionen (ansprechen, benutzen) zählen auch für Gruppenmitglieder in der Nähe
## (Balancing 6) – aber nur für deren Gruppenquests.
func share_with_group(player_id: int, event: QuestEvent) -> bool:
	var anything_changed: bool = false
	for member: int in groups.nearby_members(player_id):
		var shared := QuestEvent.new(event.type, event.target_id, event.amount)
		shared.group_only = true
		var before: Dictionary = get_state(member).quest_log.to_dict()
		_process_quest_event(member, shared)
		if get_state(member).quest_log.to_dict() != before:
			anything_changed = true
	return anything_changed


## Die NPC-Begleiter der Welt (oder null, z. B. in Tests ohne Welt).
func harvest_field() -> HarvestField:
	return get_tree().get_first_node_in_group(HarvestField.GROUP) as HarvestField


func companion_manager() -> CompanionManager:
	return get_tree().get_first_node_in_group(CompanionManager.GROUP) as CompanionManager


func _instances() -> StoryInstances:
	return get_tree().get_first_node_in_group(StoryInstances.GROUP) as StoryInstances


func _current_pfadiname_objective(state: PlayerState) -> PfadinameObjective:
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as PfadinameObjective
		if objective != null:
			return objective
	return null


func _current_knot_exam(state: PlayerState) -> KnotExamObjective:
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as KnotExamObjective
		if objective != null:
			return objective
	return null


# Was die Figur sagt, wenn man gerade jetzt mit ihr sprechen sollte und die Aufgabe danach weitergeht (leer = nichts Besonderes).
func _answer_of(state: PlayerState, npc_id: String) -> String:
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as TalkObjective
		if objective != null and objective.npc_id == npc_id and not objective.done_text.is_empty():
			return tr(objective.done_text)
	return ""


# Was die Figur zu laufenden Aufgaben sagt, mit denen sie zu tun hat (leer = keine). Hauptaufgaben gehen vor; sonst spricht sie
# höchstens zwei Aufgaben auf einmal an.
func _reminder_of(state: PlayerState, npc_id: String) -> String:
	var involved: Array[QuestData] = []
	for quest_id: String in state.quest_log.get_active_ids():
		var quest: QuestData = GameData.get_quest(quest_id)
		if quest.involves(npc_id):
			involved.append(quest)
	var main: Array[QuestData] = involved.filter(func(quest: QuestData) -> bool: return quest.category == "main")
	var texts: PackedStringArray = []
	for quest: QuestData in (main if not main.is_empty() else involved).slice(0, 1 if not main.is_empty() else 2):
		texts.append(_reminder_for_quest(state, quest, npc_id))
	return "\n\n".join(texts)


func _reminder_for_quest(state: PlayerState, quest: QuestData, npc_id: String) -> String:
	var objective: QuestObjective = state.quest_log.get_current_objective(quest.id)
	var delivery: DeliverObjective = _next_delivery(quest, state.quest_log.get_step(quest.id))
	var is_for_me: bool = delivery != null and delivery.npc_id == npc_id
	if objective is KnotExamObjective and objective.involves(npc_id) and (objective as KnotExamObjective).needs_practice(state) \
			and not (objective as KnotExamObjective).practice_text.is_empty():
		return tr((objective as KnotExamObjective).practice_text)
	var status: String = objective.get_status(state)
	# Eigene Worte spricht nur, wer gemeint ist: «Bringst du mir …» passt nicht zu jemandem, der bloss auch beteiligt ist.
	if not objective.reminder.is_empty() and status.is_empty() and (delivery == null or is_for_me):
		return tr(objective.reminder)
	if is_for_me:
		var question: String = tr("Hast du schon %d × %s für mich?") % [delivery.amount, tr(delivery.item.display_name)]
		return question + ItemSources.hint(delivery.item)
	if status.is_empty() and objective.get_required_amount() > 1:
		status = "%d/%d" % [state.quest_log.get_progress(quest.id), objective.get_required_amount()]
	return tr("Wir sind noch an «%s». Als Nächstes: %s%s.") % [tr(quest.title), tr(objective.description),
		" (%s)" % status if not status.is_empty() else ""]


# Etwas abgeben: Ist das gerade dran, oder kommt es gleich nach dem Sammeln? (null = weder noch)
func _next_delivery(quest: QuestData, step: int) -> DeliverObjective:
	var objective: QuestObjective = quest.objectives[step]
	if objective is DeliverObjective:
		return objective
	var next := quest.objectives[step + 1] as DeliverObjective if step + 1 < quest.objectives.size() else null
	return next if objective is CollectObjective and next != null and next.item == (objective as CollectObjective).item else null


# Letzte Hauptaufgabe eines Kapitels erledigt → Kapitel abgeschlossen (Zähler, Abzeichen, Text).
func _check_chapter(player_id: int, quest: QuestData) -> void:
	var chapter: StoryChapterData = GameData.get_chapter_of_quest(quest.id)
	if chapter == null or chapter.quest_ids.is_empty() or chapter.quest_ids[-1] != quest.id:
		return
	raise_stat(player_id, "story_chapter", chapter.number)
	_notify(player_id, tr("Kapitel %d abgeschlossen: %s") % [chapter.number, chapter.title])
	player_message.emit(player_id, tr("Kapitel %d: %s") % [chapter.number, chapter.title], chapter.completion_text)


## Spielstunde (0–24) der Welt. Ohne Uhr (z. B. in Tests ohne Welt): Mittag.
func current_hour() -> float:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	return clock.hour() if clock != null else 12.0


## Kann man diese Quest jetzt annehmen? Prüft Wochentag, Tageszeit und Wetter (QuestData «Nur zu
## bestimmten Zeiten»). Quests ohne solche Bedingungen gehen immer.
func is_quest_available_now(quest: QuestData) -> bool:
	if not quest.has_time_conditions():
		return true
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock == null:
		return false
	var weather: WeatherData = clock.weather()
	return quest.is_available(clock.weekday(), clock.hour(), weather.id if weather != null else "")


# Eine Quest dieser Figur, die nur gerade nicht passt (falscher Tag, Zeit oder Wetter) – für den Hinweis.
func _waiting_quest_of(state: PlayerState, npc_id: String) -> QuestData:
	for quest: QuestData in GameData.get_all_quests():
		if quest.giver_npc_id == npc_id and quest.category != "daily" and quest.has_time_conditions() \
				and state.progression.has_skill(quest.required_skill, quest.required_level) \
				and HomeService.can_accept(get_tree(), state, quest) and not is_quest_available_now(quest):
			return quest
	return null


# Eine wiederholbare Quest dieser Figur, die es erst nach einer Wartezeit wieder gibt (QuestData.cooldown_minutes).
func _resting_quest_of(state: PlayerState, npc_id: String) -> QuestData:
	for quest: QuestData in GameData.get_all_quests():
		if quest.giver_npc_id == npc_id and state.quest_log.seconds_until_ready(quest.id) > 0:
			return quest
	return null


# Eine Quest dieser Figur, für die nur noch die Fähigkeitsstufe fehlt – für den Hinweis.
func _locked_quest_of(state: PlayerState, npc_id: String) -> QuestData:
	for quest: QuestData in GameData.get_all_quests():
		if quest.giver_npc_id == npc_id and HomeService.can_accept(get_tree(), state, quest) \
				and not state.progression.has_skill(quest.required_skill, quest.required_level):
			return quest
	return null


# Lohn nach Job-Stufe (Konzept 8.6: Stufe 1/3/5 = 40/50/60 Batzen) und Aufstieg melden.
func _pay_wage(player_id: int, job: JobData) -> void:
	var progression: Progression = get_state(player_id).progression
	var shifts_before: int = progression.get_stat("job:" + job.id)
	grant_batzen(player_id, job.wage_for(shifts_before))
	count_stat(player_id, "job:" + job.id)
	count_stat(player_id, "jobs_done")
	var new_level: int = job.level_for(shifts_before + 1)
	if new_level > job.level_for(shifts_before):
		_notify(player_id, tr("%s: neue Stufe «%s» – etwas mehr Lohn!") % [job.display_name, job.level_name(new_level)])


# Energie für eine Tätigkeit abziehen (data/needs/). Nie unter 0, nie mit Strafe – nur ein Hinweis.
func _spend_energy(player_id: int, activity: String) -> void:
	var state: PlayerState = get_state(player_id)
	if state != null and state.needs.spend_for(activity):
		_notify(player_id, "Du wirst müde – Zeit für eine Pause! (Bank, Essen)")


func _closed_job_of(npc_id: String) -> JobData:
	for job: JobData in GameData.get_all_jobs():
		if job.shift_quest != null and job.shift_quest.giver_npc_id == npc_id \
				and not job.is_open_at(current_hour()):
			return job
	return null


func _check_badges(player_id: int) -> void:
	for badge: BadgeData in get_state(player_id).progression.award_badges(GameData.get_all_badges()):
		var badge_name: String = tr(badge.display_name)
		if badge.stage != "":
			badge_name = "%s (%s)" % [badge_name, tr(BadgeData.stage_name(badge.stage))]
		_notify(player_id, tr("Abzeichen verdient: %s") % badge_name)
		badge_earned.emit(player_id, badge)


# --------------------------------------------------------------------------------------------
# Hilfsfunktionen
# --------------------------------------------------------------------------------------------

# Leitet ein Ereignis an das Quest-Tagebuch weiter und verteilt Belohnungen.
# Gibt die dadurch abgeschlossenen Quests zurück.
func _process_quest_event(player_id: int, event: QuestEvent) -> Array[QuestData]:
	var state: PlayerState = get_state(player_id)
	event.progression = state.progression
	var finished: Array[QuestData] = []
	var steps_before: Dictionary = {}
	for quest_id: String in state.quest_log.get_active_ids():
		steps_before[quest_id] = state.quest_log.get_step(quest_id)
	var finished_ids: Array[String] = state.quest_log.handle_event(event, state.inventory)
	_notify_objective_results(player_id, steps_before)
	for quest_id: String in finished_ids:
		var quest: QuestData = GameData.get_quest(quest_id)
		finished.append(quest)
		_grant_rewards(player_id, quest)
		_notify(player_id, tr("Aufgabe erledigt: %s") % quest.title)
		quest_completed.emit(player_id, quest)
		_check_chapter(player_id, quest)
		camps.on_quest_completed(player_id, quest)
		endless.on_quest_completed(player_id, quest)
	# Belohnungen verändern den Rucksack – das kann Sammelziele anderer Quests erfüllen.
	if not finished.is_empty():
		start_story(player_id)
		finished.append_array(_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED)))
	return finished


# Meldet, was gerade erfüllte Ziele gebracht haben (z. B. «+1 × Lagerbuch» im Estrich).
# steps_before: {quest_id: Ziel-Nummer vor dem Ereignis}.
func _notify_objective_results(player_id: int, steps_before: Dictionary) -> void:
	var quest_log: QuestLog = get_state(player_id).quest_log
	for quest_id: String in steps_before:
		var quest: QuestData = GameData.get_quest(quest_id)
		var step_now: int = quest_log.get_step(quest_id) if quest_log.is_active(quest_id) \
			else quest.objectives.size()
		for index: int in range(steps_before[quest_id], step_now):
			var objective: QuestObjective = quest.objectives[index]
			var notice: String = objective.get_completion_notice()
			if not notice.is_empty():
				_notify(player_id, notice)
			if not objective.done_text.is_empty() and not objective is TalkObjective:
				player_message.emit(player_id, tr(objective.done_title), objective.done_text)


func _grant_rewards(player_id: int, quest: QuestData) -> void:
	var state: PlayerState = get_state(player_id)
	var first_time: bool = state.progression.get_stat("quest:" + quest.id) == 0
	var xp: int = quest.reward_xp
	if quest.repeatable:
		xp = state.progression.repeat_xp(quest.id, quest.reward_xp, ServerTime.week_index(), first_time)
	var job: JobData = GameData.get_job_of_quest(quest.id)
	if job != null:
		_pay_wage(player_id, job)
	elif quest.category == "daily":
		grant_batzen(player_id, GameData.good_deeds.batzen_per_deed)
		count_stat(player_id, "good_deeds")
	else:
		grant_batzen(player_id, quest.reward_batzen)
	if quest.group_mode != QuestData.GROUP_SOLO:
		var bonus: float = groups.teamwork_bonus(player_id)
		if bonus > 0.0:
			xp += roundi(xp * bonus)
			_notify(player_id, tr("Teamwork-Bonus: +%d %%") % roundi(bonus * 100.0))
	grant_xp(player_id, xp, quest.reward_skills)
	if not quest.generated:  # erfundene Quests zählt der Faden der Geschichte (StoryThread)
		count_stat(player_id, "quest:" + quest.id)
	count_stat(player_id, "quests_completed")
	for reward: ItemAmount in quest.reward_items:
		_notify(player_id, "+%s" % reward.describe())
		state.inventory.add_or_overflow(reward.item.id, reward.amount)
	for garment: GarmentData in quest.reward_garments:
		if get_state(player_id).wardrobe.add(garment.id):
			_notify(player_id, tr("Neu im Kleiderschrank: %s") % tr(garment.display_name))
			get_state(player_id).progression.changed.emit()


func _get_offers(state: PlayerState, npc_id: String) -> Array[QuestData]:
	var offers: Array[QuestData] = []
	for quest: QuestData in GameData.get_all_quests():
		if quest.giver_npc_id != npc_id or quest.category == "daily" or not HomeService.can_accept(get_tree(), state, quest) \
				or not state.progression.has_skill(quest.required_skill, quest.required_level):
			continue
		var job: JobData = GameData.get_job_of_quest(quest.id)
		if (job == null or job.is_open_at(current_hour())) and is_quest_available_now(quest):
			offers.append(quest)
	# Neue Aufgaben zuerst, wiederholbare Schichten danach (die Figur erzählt zuerst das Neue).
	offers.sort_custom(func(a: QuestData, b: QuestData) -> bool: return not a.repeatable and b.repeatable)
	return offers


# Setzt ein Gebäude in die Welt. object_id (UUID) und owner («player:<id>», Persistenzmodell 3)
# kommen vom Server bzw. beim Laden aus dem Spielstand.
# place: die genaue Stelle; ohne Angabe die aus placement.
func _spawn_building(container: Node3D, building: BuildingData, placement: Transform3D,
		object_id: String, owner_text: String, place: WorldPosition = null) -> Node3D:
	var instance: Node3D = building.create_instance()
	instance.name = "%s_%s" % [building.id, object_id.substr(0, 8)]
	instance.set_meta(&"object_id", object_id)
	instance.set_meta(&"building_id", building.id)
	instance.set_meta(&"owner", owner_text)
	instance.transform = container.global_transform.affine_inverse() * placement
	WorldPosition.pin(instance, place if place != null else WorldPosition.of(placement.origin))
	container.add_child(instance)
	_buildings_by_id[object_id] = instance
	return instance


# Was man beim Abbauen zurückbekommt (Baukosten × dismantle_refund_ratio, abgerundet).
# Bei Bauprojekten zählt das Material der fertigen Etappen und das schon Gebrachte dazu.
func _refund_for(building: BuildingData, project: Dictionary = {}) -> Array[ItemAmount]:
	var used: Dictionary = {}
	for cost: ItemAmount in building.costs:
		used[cost.item.id] = int(used.get(cost.item.id, 0)) + cost.amount
	if building.is_project() and not project.is_empty():
		var finished: int = building.stages.size() if bool(project.get("done", false)) else int(project.get("stage", 0))
		for index: int in finished:
			for cost: ItemAmount in building.stages[index].costs:
				used[cost.item.id] = int(used.get(cost.item.id, 0)) + cost.amount
		var delivered: Dictionary = project.get("delivered", {})
		for item_id: String in delivered:
			used[item_id] = int(used.get(item_id, 0)) + int(delivered[item_id])
	var result: Array[ItemAmount] = []
	for item_id: String in used:
		var amount: int = floori(int(used[item_id]) * GameData.rules.dismantle_refund_ratio + 0.001)
		if amount > 0:
			var entry := ItemAmount.new()
			entry.item = GameData.get_item(item_id)
			entry.amount = amount
			result.append(entry)
	return result


func _has_other_helpers(site: BuildProject, account_id: String) -> bool:
	for helper: String in site.get_project().get("contributions", {}):
		if helper != account_id:
			return true
	return false


# Schläge kommen höchstens im Takt von hit_interval_seconds. Etwas Spielraum, weil Anfragen über das Netz
# nicht gleichmässig ankommen.
func _may_hit(player_id: int) -> bool:
	var now: int = Time.get_ticks_msec()
	if _last_hits.has(player_id) \
			and now - _last_hits[player_id] < GameData.rules.hit_interval_seconds * 1000.0 * HIT_INTERVAL_TOLERANCE:
		return false
	_last_hits[player_id] = now
	return true


func _is_near(player_id: int, position: Vector3, max_distance: float) -> bool:
	var player_node: Node3D = _player_nodes.get(player_id)
	return player_node != null and player_node.global_position.distance_to(position) <= max_distance


func _is_near_npc(player_id: int, npc_id: String) -> bool:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id and npc.is_visible_in_tree() \
				and _is_near(player_id, npc.global_position, GameData.rules.max_use_distance):
			return true
	return false


func _is_near_group(player_id: int, group: StringName) -> bool:
	for node: Node in get_tree().get_nodes_in_group(group):
		if node is Node3D and _is_near(player_id, (node as Node3D).global_position, GameData.rules.max_use_distance):
			return true
	return false


func _is_near_station(player_id: int, station_id: String) -> bool:
	for station: CraftingStation in get_tree().get_nodes_in_group(CraftingStation.GROUP):
		if station.station_id == station_id \
				and _is_near(player_id, station.global_position, GameData.rules.max_station_distance):
			return true
	return false


# Welche laufenden Quests warten gerade auf genau dieses Benutzen? quest_id → Text des Ziels.
func _interact_steps_due(player_id: int, interaction_id: String) -> Dictionary[String, String]:
	var state: PlayerState = get_state(player_id)
	var due: Dictionary[String, String] = {}
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as InteractObjective
		if objective != null and objective.interaction_id == interaction_id \
				and not objective.is_missing_tool(state.inventory):
			due[quest_id] = objective.description
	return due


# Stand jeder laufenden Aufgabe: {quest_id: [Ziel, Fortschritt]}.
func _progress_of_active(quest_log: QuestLog) -> Dictionary:
	var result: Dictionary = {}
	for quest_id: String in quest_log.get_active_ids():
		result[quest_id] = [quest_log.get_step(quest_id), quest_log.get_progress(quest_id)]
	return result


# Meldungen mitten in einem Ziel, z. B. «Der Stein rastet ein.» (QuestObjective.get_progress_notice).
func _notify_progress(player_id: int, before: Dictionary) -> void:
	var quest_log: QuestLog = get_state(player_id).quest_log
	for quest_id: String in before:
		if not quest_log.is_active(quest_id) or quest_log.get_step(quest_id) != before[quest_id][0]:
			continue
		var progress: int = quest_log.get_progress(quest_id)
		if progress != before[quest_id][1]:
			var notice: String = quest_log.get_current_objective(quest_id).get_progress_notice(before[quest_id][1], progress)
			if not notice.is_empty():
				_notify(player_id, notice)


# Erklärt, warum das Benutzen einer Arbeitsstelle keine Aufgabe weitergebracht hat.
# Reihenfolge: Werkzeug fehlt → anderes Ziel ist zuerst dran → schon erledigt → Aufgabe fehlt.
func _why_interaction_useless(player_id: int, interaction_id: String) -> String:
	var state: PlayerState = get_state(player_id)
	var earlier_step: String = ""
	var already_done: bool = false
	for quest_id: String in state.quest_log.get_active_ids():
		var quest: QuestData = GameData.get_quest(quest_id)
		var step: int = state.quest_log.get_step(quest_id)
		for index: int in quest.objectives.size():
			var riddle := quest.objectives[index] as SequenceObjective
			if riddle != null and index == step and interaction_id in riddle.interaction_ids:
				return tr("Nichts rührt sich. Vielleicht hilft die Inschrift.")
			var objective := quest.objectives[index] as InteractObjective
			if objective == null or objective.interaction_id != interaction_id:
				continue
			if index == step and objective.is_missing_tool(state.inventory):
				return tr("Werkzeug benötigt: %s") % objective.required_tool.display_name
			if index > step and earlier_step.is_empty():
				earlier_step = quest.objectives[step].description
			elif index < step:
				already_done = true
	if not earlier_step.is_empty():
		return tr("Zuerst: %s") % earlier_step
	if already_done:
		return tr("Hier hast du schon alles erledigt.")
	for quest: QuestData in GameData.get_all_quests():
		for objective: QuestObjective in quest.objectives:
			if objective is InteractObjective \
					and (objective as InteractObjective).interaction_id == interaction_id:
				if quest.giver_npc_id.is_empty():
					return tr("Dafür brauchst du zuerst die Aufgabe «%s».") % quest.title
				return tr("Dafür brauchst du zuerst die Aufgabe «%s» von %s.") % [quest.title,
					_npc_name(quest.giver_npc_id)]
	return tr("Hier gibt es gerade nichts zu tun.")


func _npc_name(npc_id: String) -> String:
	var npc: NpcData = GameData.get_npc(npc_id)
	return npc.display_name if npc != null else npc_id


func _notify(player_id: int, text: String) -> void:
	player_notified.emit(player_id, text)


func _fail(player_id: int, text: String) -> RequestResult:
	_notify(player_id, text)
	return RequestResult.failure(text)


## Was einer Person gehört (ItemData.is_personal), gibt sie nicht weg: weder als Geschenk noch in ein Lager der Abteilung.
func refuse_personal(player_id: int, item: ItemData) -> RequestResult:
	return _fail(player_id, tr("%s gehört zu dir. Das kannst du nicht weggeben.") % tr(item.display_name))
