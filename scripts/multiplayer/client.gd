# Die Sicht dieses Programms auf den EIGENEN Spieler – und der einzige Weg, auf dem Fenster und
# Welt-Objekte Anfragen stellen (Block B, Woche 7). Autoload «Client».
#
#   Solo / Host: Anfragen gehen direkt an den Server-Autoload im selben Programm.
#   Client:      Anfragen gehen als RPC an den Server. Der prüft wie immer (Server.request_…) und
#                schickt danach den neuen Zustand zurück. Der Client ändert nie selbst etwas.
#
# Fenster lesen den eigenen Zustand mit Client.get_state() und hören auf die Signale hier –
# ob Solo oder Netzwerk, macht für sie keinen Unterschied.
#
# Welt-Objekte werden über ihren Pfad in der Hauptszene benannt (z. B. «World/Totholz1»);
# der Server prüft, ob am Pfad wirklich ein passendes Objekt liegt.
extends Node

## Rucksack bzw. Quests des eigenen Spielers haben sich geändert.
signal inventory_changed
signal quests_changed
## Rang, Fähigkeiten, Batzen oder Abzeichen des eigenen Spielers haben sich geändert.
signal progression_changed
## Energie oder Gute-Tat-Brett des eigenen Spielers haben sich geändert.
signal needs_changed
## Kurze Meldung an den eigenen Spieler («+2 Holz», «Dir fehlt Material.»).
signal notified(text: String)
## Eigene Quest abgeschlossen.
signal quest_completed(quest: QuestData)
## Einen Ort zum ersten Mal entdeckt (Banner «Entdeckt!»).
signal discovered(discovery: DiscoveryData)
## Eine eigene Anfrage ist beantwortet. action: &"gather", &"accept_quest", &"craft", &"build" …
## target: das betroffene Objekt (Sammelpunkt, Rezept-ID …) oder null.
signal request_finished(action: StringName, ok: bool, target: Variant)
## Beim eigenen Angeln ist etwas passiert (Namen und Angaben: LeisureService.fishing_event)
signal fishing_event(event: StringName, data: Dictionary)
## Eigene Abteilung, Verzeichnis, Lagerplätze oder Krawattenfarben haben sich geändert
signal department_changed
## Eigene Spielgruppe oder Einladung hat sich geändert
signal group_changed
## Eine Chatnachricht ist angekommen: {channel, kind, from, name, text, repeat, time}
signal chat_received(entry: Dictionary)
## Wen man stummgeschaltet/blockiert hat, hat sich geändert
signal safety_changed
## Eigene Pferde, Beteiligungen oder Inserate haben sich verändert
signal horses_changed
## Pferde draussen (wartend oder unter einer Figur) haben sich verändert
signal horse_world_changed
## Kanus auf dem Wasser oder ihre Besatzung haben sich geändert.
signal boat_world_changed
## Was von Streichen an Türen und Figuren zu sehen ist, hat sich geändert (get_prank_world).
signal prank_world_changed
## Der eigene Stand bei den Streichen hat sich geändert (get_pranks).
signal pranks_changed
## Ein Feuer brennt, ist aus oder hat eine andere Wache.
signal fires_changed
## Jemand fragt etwas, oder die Anfrage ist erledigt (get_ask).
signal ask_changed
## Ein Tausch hat begonnen, sich geändert oder ist zu Ende (get_trade).
signal trade_changed
## Ein Stück der Karte ist aus dem Nebel aufgetaucht.
signal explored_changed

# Nur als Client: Kopie des eigenen Zustands, wie der Server ihn zuletzt geschickt hat.
# Zuletzt gewünschtes Rezept: Die Antwort des Servers nennt es nicht.
var _asked_recipe: String = ""
var _mirror: PlayerState = null
# Nur auf dem Server: Mitspieler, deren Zustand am Ende des Bildes an ihren Client geht.
var _dirty_peers: Dictionary = {}
var _push_queued: bool = false
# Abteilungen als Client: letzte Kopie vom Server (eigene Abteilung ganz, sonst nur das Öffentliche)
var _department_data: Dictionary = {}
var _department_public: Dictionary = {}
var _department_push_queued: bool = false
var _group_view: Dictionary = {"members": [], "invite": {}}
var _safety_view: Dictionary = {"muted": [], "blocked": []}
var _horse_view: Dictionary = {"mine": [], "offers": [], "riding": ""}
var _horse_world: Array = []
var _boat_world: Array = []
var _prank_world: Dictionary = {}
var _prank_view: Dictionary = {}
var _fires: Dictionary = {}
var _ask: Dictionary = {}
var _trade: Dictionary = {}
var _explored: ExploredMap = ExploredMap.new()


func _ready() -> void:
	Server.inventory_changed.connect(_on_server_state_changed.bind(true))
	Server.quests_changed.connect(_on_server_state_changed.bind(false))
	Server.progression_changed.connect(_on_server_progression_changed.bind(false))
	Server.needs_changed.connect(_on_server_progression_changed.bind(true))
	Server.player_notified.connect(_on_server_notified)
	Server.quest_completed.connect(_on_server_quest_completed)
	Server.place_discovered.connect(_on_server_place_discovered)
	Server.player_message.connect(_on_server_message)
	Server.leisure.fishing_event.connect(_on_server_fishing_event)
	Server.department_changed.connect(_on_server_department_changed)
	Server.groups.changed.connect(_on_server_group_changed)
	Server.chat.delivered.connect(_on_server_chat)
	Server.chat.safety_changed.connect(_on_server_safety_changed)
	Server.horses.changed.connect(_on_server_horses_changed)
	Server.horses.world_changed.connect(_on_server_horse_world_changed)
	Server.boats.world_changed.connect(_on_server_boat_world_changed)
	Server.pranks.world_changed.connect(_on_server_prank_world_changed)
	Server.pranks.changed.connect(_on_server_pranks_changed)
	Server.exploration.revealed.connect(_on_server_revealed)
	Server.exploration.replaced.connect(push_explored)
	Server.talks.held_changed.connect(_on_server_npc_held)
	Server.fires.changed.connect(_on_server_fires_changed)
	Server.asks.changed.connect(_on_server_ask_changed)
	Server.trades.changed.connect(_on_server_trade_changed)
	Network.connected_to_server.connect(func() -> void: _mirror = null)


## Vergisst alles, was der letzte Server geschickt hat (nach «Spiel verlassen»).
func reset() -> void:
	_mirror = null
	_dirty_peers.clear()
	_department_data = {}
	_department_public = {}
	_group_view = {"members": [], "invite": {}}
	_safety_view = {"muted": [], "blocked": []}
	_horse_view = {"mine": [], "offers": [], "riding": ""}
	_horse_world = []
	_boat_world = []
	_prank_world = {}
	_prank_view = {}
	_fires = {}
	_ask = {}
	_trade = {}
	_explored = ExploredMap.new()


# --------------------------------------------------------------------------------------------
# Eigener Zustand
# --------------------------------------------------------------------------------------------

## Läuft dieses Programm als Client (Anfragen über das Netz)?
func is_remote() -> bool:
	return Network.mode == Network.Mode.CLIENT


## Hat dieses Programm schon einen eigenen Zustand? (Als Client erst, wenn der Server ihn geschickt hat.)
func has_state() -> bool:
	return not is_remote() or _mirror != null


## Der eigene Spielerzustand (nur lesen). Als Client: die letzte Kopie vom Server.
func get_state() -> PlayerState:
	if not is_remote():
		return Server.get_state(Server.LOCAL_PLAYER_ID)
	if _mirror == null:
		_mirror = PlayerState.new(multiplayer.get_unique_id(), GameData.rules.backpack_slots)
		_mirror.inventory.changed.connect(inventory_changed.emit)  # wird nach der Truhe geladen, zeigt also beides
		_mirror.quest_log.changed.connect(quests_changed.emit)
		_mirror.progression.changed.connect(progression_changed.emit)
		_mirror.needs.changed.connect(needs_changed.emit)
		_mirror.deed_board.changed.connect(needs_changed.emit)
		_mirror.camp.changed.connect(needs_changed.emit)
		_mirror.story_thread.changed.connect(quests_changed.emit)  # neue Entdeckungsorte
	return _mirror


# --------------------------------------------------------------------------------------------
# Anfragen (von Fenstern und Welt-Objekten)
# --------------------------------------------------------------------------------------------

## Ein Schlag oder Griff an einem Sammelpunkt. quality (0–1): wie gut er war, tool_id: womit (WorkGame).
func gather(point: GatherPoint, quality: float = 1.0, tool_id: String = "") -> void:
	if is_remote():
		_rpc_gather.rpc_id(1, _path_of(point), quality, tool_id, _own_position())
	else:
		_finish(&"gather", Server.request_gather(Server.LOCAL_PLAYER_ID, point, quality, tool_id).ok, point)


## Ein Schlag auf einen Baum oder Stein der Landschaft (Kennung aus HarvestField).
func harvest(spot_id: String, quality: float = 1.0, tool_id: String = "") -> void:
	_simple_action(&"harvest", [spot_id, quality, tool_id])


func talk(npc: Npc) -> void:
	if is_remote():
		_rpc_talk.rpc_id(1, _path_of(npc), _own_position())
		return
	var talk_result: TalkResult = Server.request_talk(Server.LOCAL_PLAYER_ID, npc)
	if talk_result != null:
		Events.dialog_requested.emit(talk_result)


## Das Gespräch ist zu Ende (Fenster geschlossen): Die Figur darf weitergehen.
func end_talk() -> void:
	_simple_action(&"end_talk", [])


func accept_quest(quest_id: String) -> void:
	if is_remote():
		_rpc_accept_quest.rpc_id(1, quest_id, _own_position())
	else:
		_finish(&"accept_quest", Server.request_accept_quest(Server.LOCAL_PLAYER_ID, quest_id).ok, quest_id)


func interact(interactable: Interactable) -> void:
	if is_remote():
		_rpc_interact.rpc_id(1, _path_of(interactable), _own_position())
	else:
		_finish(&"interact", Server.request_interact(Server.LOCAL_PLAYER_ID, interactable).ok, interactable)


func craft(recipe_id: String) -> void:
	_asked_recipe = recipe_id
	if is_remote():
		_rpc_craft.rpc_id(1, recipe_id, _own_position())
	else:
		_finish(&"craft", Server.request_craft(Server.LOCAL_PLAYER_ID, recipe_id).ok, recipe_id)


## moving: Objekt-ID des Grundstücks, das umziehen soll (leer = nichts zieht um, oder der Server findet es selbst).
func build(building_id: String, placement: Transform3D, moving: String = "") -> void:
	if is_remote():
		_rpc_build.rpc_id(1, building_id, placement.basis, WorldPosition.of(placement.origin).pack(), _own_position(), moving)
	else:
		_finish(&"build", Server.request_build(Server.LOCAL_PLAYER_ID, building_id, placement, null, moving).ok,
			building_id)


func dismantle(building: Node3D) -> void:
	if is_remote():
		_rpc_dismantle.rpc_id(1, _path_of(building), _own_position())
	else:
		_finish(&"dismantle", Server.request_dismantle(Server.LOCAL_PLAYER_ID, building).ok, null)


## Gute-Tat-Brett lesen (öffnet das Dialogfenster mit den Aufgaben).
func use_board(board: DeedBoard) -> void:
	if is_remote():
		_rpc_action.rpc_id(1, &"use_board", [_path_of(board)], _own_position())
		return
	var talk_result: TalkResult = Server.request_use_board(Server.LOCAL_PLAYER_ID, board)
	if talk_result != null:
		Events.dialog_requested.emit(talk_result)


## Durch eine Tür in eine Story-Instanz oder hinaus.
func use_door(door: InstanceDoor) -> void:
	_simple_action(&"door", [_path_of(door)])


## Kurs am Übungsposten fertig: alle Antworten an den Server. exam = im Prüfungsmodus gelöst.
func finish_lesson(lesson_id: String, answers: PackedStringArray, exam: bool = false) -> void:
	_simple_action(&"lesson", [lesson_id, answers, exam])


## Knoten geknüpft: die geführte Reihenfolge an den Server.
func tie_knot(knot_id: String, sequence: PackedInt32Array) -> void:
	_simple_action(&"knot", [knot_id, sequence])


## Einer Figur einen Knoten zeigen (KnotPanel als Prüfung): die gewählten Punkte, auch wenn einer falsch war.
func show_knot(knot_id: String, sequence: PackedInt32Array) -> void:
	_simple_action(&"show_knot", [knot_id, sequence])


## Feuer gemacht (FirePanel): die Handgriffe in ihrer Reihenfolge an den Server.
func light_fire(fire: Campfire, sequence: PackedInt32Array) -> void:
	_simple_action(&"fire", [_path_of(fire), sequence])


## Feuer und Feuerwache (scripts/fire/fire_watch.gd): "light" anzünden · "douse" löschen · "npc" an diese Figur übergeben ·
## "ask" diesen Mitspieler bitten.
func fire_watch(what: String, fire: Campfire, helper: Variant = null) -> void:
	_simple_action(&"fire_watch", [what, _path_of(fire), _path_of(helper) if helper is Node else helper])


## Brennt dieses Feuer? {keeper: Spieler oder 0, name}, leer = es ist aus.
func fire_at(fire: Campfire) -> Dictionary:
	var burning: Dictionary = Server.fires.world_view() if not is_remote() else _fires
	return burning.get(String(_path_of(fire)), {})


## Offene Anfrage an diese Person: {text, seconds}, leer = keine (scripts/coop/ask_service.gd).
func get_ask() -> Dictionary:
	return Server.asks.view_of(Server.LOCAL_PLAYER_ID) if not is_remote() else _ask


func answer_ask(is_yes: bool) -> void:
	_simple_action(&"ask", [is_yes])


## Laufender Tausch: {partner, partner_name, mine, theirs, i_confirmed, they_confirmed, revision}, leer = keiner
## (scripts/coop/trade_service.gd).
func get_trade() -> Dictionary:
	return Server.trades.view_for(Server.LOCAL_PLAYER_ID) if not is_remote() else _trade


## Schenken und Tauschen: trade("gift", [Spieler, "holz", 5]) · trade("invite", [Spieler]) · trade("offer", ["holz", 5]) ·
## trade("confirm", [revision]) · trade("cancel").
func trade(action: String, args: Array = []) -> void:
	_simple_action(&"trade", [action, args])


## Reisen (scripts/coop/travel_service.gd): "home" nach Hause · "village" nach Lindwil · "visit" zu dieser Person ·
## "back" dorthin, wo man zuletzt heimgereist ist.
func travel(where: String, person: String = "") -> void:
	_simple_action(&"travel", [where, person])


## Eine Stelle auf der Karte angeklickt (x = Osten, y = Süden, in der Szene).
func mark_map(place: Vector2) -> void:
	_simple_action(&"map_mark", [WorldPosition.of_flat(place).pack()])


## In die nächste Stufe aufsteigen (Knopf im Pfadi-Pass).
func rise_stage() -> void:
	_simple_action(&"rise_stage", [])


## Wissensfrage bei der Figur beantworten, die sie abnimmt: Nummer der gewählten Antwort.
func answer(question_id: String, choice: int) -> void:
	_simple_action(&"answer", [question_id, choice])


## Angeln: fish("cast", Stelle im Wasser) · fish("hook") beim Biss · fish("land") · fish("stop").
func fish(action: String, spot: Vector3 = Vector3.ZERO) -> void:
	_simple_action(&"fish", [action, WorldPosition.of(spot).pack()])


## Eine Runde Bogenschiessen: alle Treffer als Abstand von der Scheibenmitte.
func archery(hits: PackedVector2Array) -> void:
	_simple_action(&"archery", [hits])


## Ein Lied gespielt: so viele Töne getroffen. with_chords = mit Griffen aus dem Rondo.
## Die Antwort aus dem Profil, ob man das gedruckte Rondo besitzt, geht jedes Mal mit. Der Server speichert sie nicht.
func song(song_id: String, hit_count: int, with_chords: bool = false) -> void:
	_simple_action(&"song", [song_id, hit_count, with_chords, ClientProfile.owns_rondo()])


## Lager planen und starten (Lagerplanungs-Tafel): action = select, block, suggest, start, cancel,
## ecamp («refresh» / «save»: Lagerplaner), duty (Ämtli, Person), contribution (Lagerbeitrag),
## join (offenes Lager: Vorlage) und quit (es verlassen).
func camp(action: String, args: Array = []) -> void:
	_simple_action(&"camp", [action, args])


## Abteilungs-Anfragen (scripts/guilds/department_registry.gd), z. B. guild("join", [id]).
func guild(action: String, args: Array = []) -> void:
	_simple_action(&"guild", [action, args])


## Bauprojekt-Anfragen (scripts/building/project_service.gd):
##   project("donate", site, [item_id, amount]) · project("work", site) · project("access", site, ["all"])
func project(action: String, site: BuildProject, args: Array = []) -> void:
	_simple_action(&"project", [action, _path_of(site), args])


## Heim-Anfragen (scripts/building/home/home_service.gd): home("lamp", Lampe) · home("stage", Grundstück) ·
## home("blueprint", Grundstück, "pfadiheim") · home("deposit", Grundstück, "holz") · home("leave", Grundstück).
func home(action: String, instance: Node3D, value: String = "") -> void:
	_simple_action(&"home", [action, _path_of(instance), value])


## Persönliche Truhe: chest("deposit", "holz", 12) · chest("withdraw", "holz", 12) · chest("deposit_same").
func chest(action: String, item_id: String = "", amount: int = 0) -> void:
	_simple_action(&"chest", [action, item_id, amount])


## Pferde (scripts/horses/horse_service.gd): horse("mount", [Pferde-ID]) · horse("care", [Pferde-ID, "food"]) · horse("dismount").
func horse(action: String, args: Array = []) -> void:
	_simple_action(&"horse", [action, args])


## Rückmeldung an den Server; details: {profile, fps, place}.
func feedback(kind: String, text: String, details: Dictionary) -> void:
	_simple_action(&"feedback", [kind, text, details])


## Diese Tierarten sind auf einem Bild. Das Bild selbst bleibt auf diesem Computer.
func photo(animals: Array[String]) -> void:
	_simple_action(&"photo", [animals])


## Kanus (scripts/boats/boat_service.gd): boat("rent", [Verleih-ID]) · boat("board", [Kanu-ID]) · boat("leave").
func boat(action: String, args: Array = []) -> void:
	_simple_action(&"boat", [action, args])


## Alle Kanus auf dem Wasser: [{id, dock, owner, driver, passenger, position, yaw, next}].
func get_boat_world() -> Array:
	return Server.boats.world_view() if not is_remote() else _boat_world


## Streiche (scripts/pranks/prank_service.gd): prank("play", [Tür (NodePath), Streich-ID]) · prank("make_good", [Tür]) ·
## prank("friend", [Spieler, Streich-ID]) · prank("take_off") · prank("allow", [true/false]).
func prank(action: String, args: Array = []) -> void:
	_simple_action(&"prank", [action, args])


## Was alle von den Streichen sehen: {doors, worn} – siehe PrankService.world_view.
func get_prank_world() -> Dictionary:
	return Server.pranks.world_view() if not is_remote() else _prank_world


## Was einen selbst angeht: {allows, danger, debt, debt_prank, knows} – siehe PrankService.view_for.
func get_pranks() -> Dictionary:
	return Server.pranks.view_for(Server.LOCAL_PLAYER_ID) if not is_remote() else _prank_view


## Was man auf der Karte sieht: eigene Entdeckungen und die des Vereins.
func get_explored() -> ExploredMap:
	return Server.exploration.view_of(Server.LOCAL_PLAYER_ID) if not is_remote() else _explored


## Das Kanu, in dem man gerade sitzt (leer = in keinem).
func get_own_boat() -> Dictionary:
	for entry: Dictionary in get_boat_world():
		if my_id() in [entry["driver"], entry["passenger"]]:
			return entry
	return {}


## Eigene Pferde, Miete, Beteiligungen und Inserate: {mine, offers, riding} – siehe HorseService.view_for.
func get_horses() -> Dictionary:
	return Server.horses.view_for(Server.LOCAL_PLAYER_ID) if not is_remote() else _horse_view


## Eines meiner Pferde (null = keines mit dieser ID).
func get_horse(horse_id: String) -> HorseRecord:
	for data: Dictionary in get_horses()["mine"]:
		if data["id"] == horse_id:
			return HorseRecord.from_dict(data)
	return null


## Alle Pferde, die draussen stehen oder geritten werden – siehe HorseService.world_view.
func get_horse_world() -> Array:
	return Server.horses.world_view() if not is_remote() else _horse_world


## Spielgruppe: group("invite", [Spieler-ID]) · group("answer", [true]) · group("leave").
func group(action: String, args: Array = []) -> void:
	_simple_action(&"group", [action, args])


## NPC-Begleiter: companion("come", npc_id) oder companion("dismiss").
func companion(action: String, npc_id: String = "") -> void:
	_simple_action(&"companion", [action, npc_id])


## Seilbrücke (Koop-Mission): coop(brücke, "tie") am Westufer, coop(brücke, "hold") am Ostufer.
func coop(bridge: RopeBridge, action: String) -> void:
	_simple_action(&"coop", [_path_of(bridge), action])


## Chat: chat("text", Kanal, "Hallo") · chat("quick", Kanal, 2) · chat("emote", "", "winken").
## Kanäle: «local», «group», «department», «subgroup».
func chat(kind: String, channel: String, payload: Variant) -> void:
	_simple_action(&"chat", [kind, channel, payload])


## Melden, stummschalten, blockieren: safety("mute"/"block", Spieler-ID, true/false) · safety("report", ID, Grund).
func safety(action: String, target_id: int, value: Variant) -> void:
	_simple_action(&"safety", [action, target_id, value])


## Anwesende, die man stummgeschaltet oder blockiert hat: {muted: [IDs], blocked: [IDs]}.
func get_safety() -> Dictionary:
	return Server.chat.safety_view(Server.LOCAL_PLAYER_ID) if not is_remote() else _safety_view


## Die eigene Spieler-ID (Solo: 1, im Netz die Verbindungsnummer).
func my_id() -> int:
	return multiplayer.get_unique_id() if is_remote() else Server.LOCAL_PLAYER_ID


## Eigene Spielgruppe: {members: [{id, name}], invite: {id, name} oder {}}.
func get_group() -> Dictionary:
	return Server.groups.view_for(Server.LOCAL_PLAYER_ID) if not is_remote() else _group_view


## Die eigene Abteilung (oder null). Nur lesen.
func get_department() -> Department:
	if not is_remote():
		var state: PlayerState = get_state()
		return Server.departments.of_account(state.account_id) if state != null else null
	return Department.from_dict(_department_data) if not _department_data.is_empty() else null


## Öffentliches über alle Abteilungen: {directory: [Kurzinfo], plots: {Platz: Kurzinfo}, ties: {Spieler: Krawattenmuster}}
func get_department_public() -> Dictionary:
	return Server.departments.public_view() if not is_remote() else _department_public


## Pfadinamen in der Taufe wählen.
func choose_pfadiname(pfadiname: String) -> void:
	_simple_action(&"pfadiname", [pfadiname])


## Auf einer Bank rasten.
func rest(spot: Node3D) -> void:
	_simple_action(&"rest", [_path_of(spot)])


## Etwas aus dem Rucksack essen.
func eat(item_id: String) -> void:
	_simple_action(&"eat", [item_id])


## Die eigene Figur ist im Regen gesprungen (nur melden, wenn es gerade regnet).
func rain_jump() -> void:
	_simple_action(&"rain_jump", [])


func buy(shop_id: String, item_id: String, amount: int) -> void:
	_simple_action(&"buy", [shop_id, item_id, amount])


## Ein Kleidungsstück kaufen.
func buy_garment(shop_id: String, garment_id: String) -> void:
	_simple_action(&"buy_garment", [shop_id, garment_id])


## So sieht die eigene Figur aus: wie gewählt, mit eigenen Kleidern, der Uniform der Stufe und dem verdienten Abzeichen.
## Ein neuer Spielstand auf diesem Gerät übernimmt beim ersten Mal die Figur, die das Startmenü hat gestalten lassen.
func wearable_look() -> CharacterLook:
	var state: PlayerState = get_state()
	if state == null:
		return ClientProfile.get_look()
	if state.look == null and not is_remote():
		Server.choose_look(Server.LOCAL_PLAYER_ID, ClientProfile.get_look())
	return state.worn_look()


## Neues Aussehen für die eigene Figur. Gespeichert wird es beim Spielstand, als Mitspieler also auf dem Server.
func choose_look(look: CharacterLook) -> void:
	if is_remote():
		get_state().look = look.duplicate(true) as CharacterLook  # sofort zeigen; PlayerSync schickt es dem Server
	else:
		Server.choose_look(Server.LOCAL_PLAYER_ID, look)
	Events.look_changed.emit()


func sell(shop_id: String, item_id: String, amount: int) -> void:
	_simple_action(&"sell", [shop_id, item_id, amount])


## Darf der eigene Spieler dieses Gebäude ändern? (Nur für die Anzeige – der Server prüft selbst.)
func may_modify(building: Node3D) -> bool:
	if building is HomePlot:
		return false  # Grundstücke verwaltet das Heim-Fenster
	if building is HomePiece:
		return HomeService.may_build((building as HomePiece).plot, get_state().account_id)
	return building != null and HomeService.may_remove(
		building, GameData.get_building(String(building.get_meta(&"building_id", ""))), get_state().account_id)


# --------------------------------------------------------------------------------------------
# Server: Anfragen von Mitspielern annehmen
# Jede RPC-Funktion holt nur den Absender und ruft die passende handle_…-Funktion auf.
# Die handle_…-Funktionen sind öffentlich, damit Tests sie ohne Netzwerk prüfen können.
# --------------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _rpc_gather(point_path: NodePath, quality: float, tool_id: String, reported_position: PackedFloat64Array) -> void:
	handle_gather(_sender(), point_path, WorldPosition.from_list(reported_position), quality, tool_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_talk(npc_path: NodePath, reported_position: PackedFloat64Array) -> void:
	handle_talk(_sender(), npc_path, WorldPosition.from_list(reported_position))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_accept_quest(quest_id: String, reported_position: PackedFloat64Array) -> void:
	handle_accept_quest(_sender(), quest_id, WorldPosition.from_list(reported_position))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_interact(interactable_path: NodePath, reported_position: PackedFloat64Array) -> void:
	handle_interact(_sender(), interactable_path, WorldPosition.from_list(reported_position))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_craft(recipe_id: String, reported_position: PackedFloat64Array) -> void:
	handle_craft(_sender(), recipe_id, WorldPosition.from_list(reported_position))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_build(building_id: String, turn: Basis, place: PackedFloat64Array, reported_position: PackedFloat64Array, moving: String) -> void:
	handle_build(_sender(), building_id, turn, WorldPosition.from_list(place), WorldPosition.from_list(reported_position), moving)


## Kleinere Anfragen (Rasten, Essen, Laden, Brett) teilen sich einen RPC. Der Server prüft die Werte
## in handle_action genau – sie kommen von einem fremden Programm.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_action(action: StringName, args: Array, reported_position: PackedFloat64Array) -> void:
	handle_action(_sender(), action, args, WorldPosition.from_list(reported_position))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_dismantle(building_path: NodePath, reported_position: PackedFloat64Array) -> void:
	handle_dismantle(_sender(), building_path, WorldPosition.from_list(reported_position))


func handle_dismantle(peer_id: int, building_path: NodePath, reported_position: WorldPosition) -> bool:
	if not _accept_request(peer_id, reported_position):
		_answer(peer_id, &"dismantle", false, NodePath())
		return false
	var building := resolve(building_path) as Node3D
	var ok: bool = building != null and Server.request_dismantle(peer_id, building).ok
	_answer(peer_id, &"dismantle", ok, NodePath())
	return ok


func handle_action(peer_id: int, action: StringName, args: Array, reported_position: WorldPosition) -> bool:
	if not _accept_request(peer_id, reported_position):
		_answer(peer_id, action, false, NodePath())
		return false
	var result: RequestResult = _run_action(peer_id, action, args)
	if result == null:  # Brett: Antwort ist ein Dialog, kein Ja/Nein
		return true
	_answer(peer_id, action, result.ok, NodePath())
	return result.ok


# Führt eine kleinere Anfrage aus. Falsche Werte (Typ, Anzahl) → abgelehnt.
# Lager-Anfragen prüfen (Typen) und an Server.camps weitergeben.
func _run_camp_action(player_id: int, action: String, args: Array) -> RequestResult:
	var refused := RequestResult.failure("Ungültige Anfrage.")
	match action:
		"select":
			if args.size() == 1 and args[0] is String:
				return Server.camps.request_select(player_id, args[0])
		"block":
			if args.size() == 3 and args[0] is String and args[1] is int and args[2] is int:
				return Server.camps.request_set_block(player_id, args[0], args[1], args[2])
		"suggest":
			return Server.camps.request_suggest(player_id)
		"start":
			return Server.camps.request_start(player_id)
		"cancel":
			return Server.camps.request_cancel(player_id)
		"join":
			if args.size() == 1 and args[0] is String:
				return Server.camps.request_join(player_id, args[0])
		"quit":
			return Server.camps.request_quit(player_id)
		"ecamp":
			if args.size() == 1 and args[0] is String:
				return Server.camps.request_ecamp(player_id, args[0])
		"duty":
			if args.size() == 2 and args[0] is String and args[1] is String:
				return Server.camps.request_duty(player_id, args[0], args[1])
		"contribution":
			if args.size() == 1 and args[0] is int:
				return Server.camps.request_contribution(player_id, args[0])
	return refused


# Abteilungs-Anfragen prüfen (Typen) und an Server.departments weitergeben.
func _run_guild_action(player_id: int, action: String, args: Array) -> RequestResult:
	var refused := RequestResult.failure("Ungültige Anfrage.")
	var registry: DepartmentRegistry = Server.departments
	var types: Dictionary = {
		"found": [TYPE_DICTIONARY], "join": [TYPE_STRING], "answer": [TYPE_STRING, TYPE_BOOL], "leave": [],
		"remove": [TYPE_STRING, TYPE_STRING], "role": [TYPE_INT, TYPE_STRING, TYPE_STRING],
		"settings": [TYPE_INT, TYPE_DICTIONARY], "deposit": [TYPE_STRING, TYPE_INT], "donate": [TYPE_INT],
		"withdraw": [TYPE_STRING, TYPE_INT], "plot": [TYPE_STRING], "election": [], "vote": [TYPE_STRING],
		"sub_found": [TYPE_DICTIONARY], "sub_join": [TYPE_STRING], "sub_leave": [], "sub_goal": [TYPE_STRING, TYPE_STRING],
		"sub_day": [TYPE_STRING, TYPE_INT], "sub_chest": [TYPE_STRING, TYPE_INT], "sub_dissolve": [TYPE_STRING],
		"event": [TYPE_STRING, TYPE_INT], "event_answer": [TYPE_STRING, TYPE_BOOL], "event_going": [TYPE_STRING, TYPE_BOOL],
		"event_remove": [TYPE_STRING], "poll": [TYPE_STRING, TYPE_ARRAY], "poll_build": [TYPE_STRING], "poll_dissolve": [],
		"poll_vote": [TYPE_STRING, TYPE_INT], "spend": [TYPE_STRING, TYPE_INT], "consent": [TYPE_STRING, TYPE_BOOL],
	}
	if not types.has(action) or args.size() != (types[action] as Array).size():
		return refused
	for index: int in args.size():
		if typeof(args[index]) != types[action][index]:
			return refused
	match action:
		"found": return registry.request_found(player_id, args[0])
		"join": return registry.request_join(player_id, args[0])
		"answer": return registry.request_answer_join(player_id, args[0], args[1])
		"leave": return registry.request_leave(player_id)
		"remove": return registry.request_remove(player_id, args[0], args[1])
		"role": return registry.request_set_role(player_id, args[0], args[1], args[2])
		"settings": return registry.request_update_settings(player_id, args[0], args[1])
		"deposit": return registry.request_deposit(player_id, args[0], args[1])
		"donate": return registry.request_donate(player_id, args[0])
		"withdraw": return registry.request_withdraw(player_id, args[0], args[1])
		"plot": return registry.request_choose_plot(player_id, args[0])
		"election": return registry.request_start_election(player_id)
		"vote": return registry.request_vote(player_id, args[0])
		"sub_found": return registry.life.request_found_subgroup(player_id, args[0])
		"sub_join": return registry.life.request_join_subgroup(player_id, args[0])
		"sub_leave": return registry.life.request_leave_subgroup(player_id)
		"sub_goal": return registry.life.request_goal(player_id, args[0], args[1])
		"sub_day": return registry.life.request_weekday(player_id, args[0], args[1])
		"sub_chest": return registry.life.request_chest(player_id, args[0], args[1])
		"sub_dissolve": return registry.life.request_dissolve_subgroup(player_id, args[0])
		"event": return registry.life.request_event(player_id, args[0], args[1])
		"event_answer": return registry.life.request_answer_event(player_id, args[0], args[1])
		"event_going": return registry.life.request_going(player_id, args[0], args[1])
		"event_remove": return registry.life.request_remove_event(player_id, args[0])
		"poll": return registry.life.request_poll(player_id, args[0], args[1])
		"poll_build": return registry.life.request_build_poll(player_id, args[0])
		"poll_dissolve": return registry.life.request_dissolve_poll(player_id)
		"poll_vote": return registry.life.request_poll_vote(player_id, args[0], args[1])
		"spend": return registry.life.request_spend(player_id, args[0], args[1])
		"consent": return registry.life.request_consent(player_id, args[0], args[1])
	return refused


# Anfragen rund ums Pferd prüfen (Typen) und an Server.horses weitergeben.
func _run_horse_action(player_id: int, action: String, args: Array) -> RequestResult:
	var refused := RequestResult.failure("Ungültige Anfrage.")
	var horses: HorseService = Server.horses
	var types: Dictionary = {
		"buy": [TYPE_STRING], "rent": [TYPE_STRING], "take_share": [TYPE_STRING], "join_share": [TYPE_STRING],
		"sell": [TYPE_STRING], "rename": [TYPE_STRING, TYPE_STRING], "offer": [TYPE_STRING, TYPE_ARRAY, TYPE_INT],
		"withdraw_offer": [TYPE_STRING], "end": [TYPE_STRING], "care": [TYPE_STRING, TYPE_STRING], "buy_tack": [TYPE_STRING],
		"equip": [TYPE_STRING, TYPE_STRING], "unequip": [TYPE_STRING, TYPE_STRING], "mount": [TYPE_STRING], "dismount": [],
		"stable": [TYPE_STRING], "call": [TYPE_PACKED_FLOAT64_ARRAY],
	}
	if not types.has(action) or args.size() != (types[action] as Array).size() or Server.get_state(player_id) == null:
		return refused
	for index: int in args.size():
		if typeof(args[index]) != types[action][index]:
			return refused
	match action:
		"buy": return horses.request_buy(player_id, args[0])
		"rent": return horses.request_rent(player_id, args[0])
		"take_share": return horses.request_take_share(player_id, args[0])
		"join_share": return horses.request_join_share(player_id, args[0])
		"sell": return horses.request_sell(player_id, args[0])
		"rename": return horses.request_rename(player_id, args[0], args[1])
		"offer": return horses.request_offer(player_id, args[0], args[1], args[2])
		"withdraw_offer": return horses.request_withdraw_offer(player_id, args[0])
		"end": return horses.request_end(player_id, args[0])
		"care": return horses.request_care(player_id, args[0], args[1])
		"buy_tack": return horses.request_buy_tack(player_id, args[0])
		"equip": return horses.request_equip(player_id, args[0], args[1])
		"unequip": return horses.request_unequip(player_id, args[0], args[1])
		"mount": return horses.request_mount(player_id, args[0])
		"dismount": return horses.request_dismount(player_id)
		"stable": return horses.request_stable(player_id, args[0])
		"call":
			var place: WorldPosition = WorldPosition.from_list(args[0])
			return horses.request_call(player_id, place.scene()) if place != null else refused
	return refused


func _run_trade_action(player_id: int, action: String, args: Array) -> RequestResult:
	match action:
		"gift" when args.size() == 3 and args[0] is int and args[1] is String and args[2] is int:
			return Server.trades.request_gift(player_id, args[0], args[1], args[2])
		"invite" when args.size() == 1 and args[0] is int:
			return Server.trades.request_invite(player_id, args[0])
		"offer" when args.size() == 2 and args[0] is String and args[1] is int:
			return Server.trades.request_offer(player_id, args[0], args[1])
		"confirm" when args.size() == 1 and args[0] is int:
			return Server.trades.request_confirm(player_id, args[0])
		"cancel" when args.is_empty():
			return Server.trades.request_cancel(player_id)
	return RequestResult.failure("Ungültige Anfrage.")


func _run_prank_action(player_id: int, action: String, args: Array) -> RequestResult:
	match action:
		"play" when args.size() == 2 and args[0] is NodePath and args[1] is String:
			return Server.pranks.request_play(player_id, resolve(args[0]) as PrankDoor, args[1])
		"make_good" when args.size() == 1 and args[0] is NodePath:
			return Server.pranks.request_make_good(player_id, resolve(args[0]) as PrankDoor)
		"friend" when args.size() == 2 and args[0] is int and args[1] is String:
			return Server.pranks.request_friend(player_id, args[0], args[1])
		"take_off" when args.is_empty():
			return Server.pranks.request_take_off(player_id)
		"allow" when args.size() == 1 and args[0] is bool:
			return Server.pranks.request_allow(player_id, args[0])
	return RequestResult.failure("Ungültige Anfrage.")


func _run_action(player_id: int, action: StringName, args: Array) -> RequestResult:
	var refused := RequestResult.failure("Ungültige Anfrage.")
	match action:
		&"feedback":
			if args.size() == 3 and args[0] is String and args[1] is String and args[2] is Dictionary:
				return Server.feedback.request_send(player_id, args[0], args[1], args[2])
			return refused
		&"photo":
			return Server.photos.request_photo(player_id, args[0]) if args.size() == 1 and args[0] is Array else refused
		&"boat":
			if args.size() != 2 or not args[0] is String or not args[1] is Array:
				return refused
			var details: Array = args[1]
			var has_id: bool = details.size() == 1 and details[0] is String
			match String(args[0]):
				"rent" when has_id: return Server.boats.request_rent(player_id, details[0])
				"board" when has_id: return Server.boats.request_board(player_id, details[0])
				"leave" when details.is_empty(): return Server.boats.request_leave(player_id)
			return refused
		&"prank":
			if args.size() != 2 or not args[0] is String or not args[1] is Array:
				return refused
			return _run_prank_action(player_id, args[0], args[1])
		&"horse":
			if args.size() != 2 or not args[0] is String or not args[1] is Array:
				return refused
			return _run_horse_action(player_id, args[0], args[1])
		&"end_talk":
			Server.talks.end(player_id)
			return null
		&"harvest":
			if args.size() != 3 or not args[0] is String or not args[1] is float or not is_finite(args[1]) or not args[2] is String:
				return refused
			return Server.request_harvest(player_id, args[0], args[1], args[2])
		&"use_board":
			if args.size() != 1 or not args[0] is NodePath:
				return refused
			var talk_result: TalkResult = Server.request_use_board(player_id, resolve(args[0]) as DeedBoard)
			if talk_result != null:
				_send_talk(player_id, talk_result)
			return null
		&"rest":
			if args.size() != 1 or not args[0] is NodePath:
				return refused
			return Server.request_rest(player_id, resolve(args[0]) as Node3D)
		&"eat":
			if args.size() != 1 or not args[0] is String:
				return refused
			return Server.request_eat(player_id, args[0])
		&"door":
			if args.size() != 1 or not args[0] is NodePath:
				return refused
			return Server.request_use_door(player_id, resolve(args[0]) as InstanceDoor)
		&"lesson":
			if args.size() != 3 or not args[0] is String or not args[1] is PackedStringArray \
					or (args[1] as PackedStringArray).size() > 32 or not args[2] is bool:
				return refused
			return Server.request_lesson(player_id, args[0], args[1], args[2])
		&"knot", &"show_knot":
			if args.size() != 2 or not args[0] is String or not args[1] is PackedInt32Array \
					or (args[1] as PackedInt32Array).size() > 32:
				return refused
			return Server.request_tie_knot(player_id, args[0], args[1]) if action == &"knot" \
				else Server.request_show_knot(player_id, args[0], args[1])
		&"fire":
			if args.size() != 2 or not args[0] is NodePath or not args[1] is PackedInt32Array \
					or (args[1] as PackedInt32Array).size() > 32:
				return refused
			return Server.request_light_fire(player_id, resolve(args[0]) as Campfire, args[1])
		&"fire_watch":
			if args.size() != 3 or not args[0] is String or not args[1] is NodePath:
				return refused
			var fire := resolve(args[1]) as Campfire
			match String(args[0]):
				"light": return Server.fires.request_light(player_id, fire)
				"douse": return Server.fires.request_douse(player_id, fire)
				"npc" when args[2] is NodePath: return Server.fires.request_hand_to_npc(player_id, fire, resolve(args[2]) as Npc)
				"ask" when args[2] is int: return Server.fires.request_ask_player(player_id, fire, args[2])
			return refused
		&"ask":
			return Server.asks.request_answer(player_id, args[0]) if args.size() == 1 and args[0] is bool else refused
		&"trade":
			if args.size() != 2 or not args[0] is String or not args[1] is Array:
				return refused
			return _run_trade_action(player_id, args[0], args[1])
		&"travel":
			if args.size() != 2 or not args[0] is String or not args[1] is String or (args[1] as String).length() > GameData.chat.max_length:
				return refused
			match String(args[0]):
				"home": return Server.travel.request_home(player_id, (args[1] as String).to_int())
				"village": return Server.travel.request_village(player_id)
				"visit": return Server.travel.request_visit(player_id, args[1])
				"back": return Server.travel.request_back(player_id)
			return refused
		&"map_mark":
			var marked: WorldPosition = WorldPosition.from_list(args[0]) if args.size() == 1 else null
			return Server.request_mark_map(player_id, Vector2(marked.x, marked.z)) if marked != null else refused
		&"rise_stage":
			return Server.request_rise_stage(player_id)
		&"answer":
			if args.size() != 2 or not args[0] is String or not args[1] is int:
				return refused
			return Server.request_answer(player_id, args[0], args[1])
		&"fish":
			var spot: WorldPosition = WorldPosition.from_list(args[1]) if args.size() == 2 and args[0] is String else null
			return Server.leisure.request_fish(player_id, args[0], spot.scene()) if spot != null else refused
		&"archery":
			if args.size() != 1 or not args[0] is PackedVector2Array or (args[0] as PackedVector2Array).size() > 20:
				return refused
			return Server.leisure.request_archery(player_id, args[0])
		&"song":
			if args.size() != 4 or not args[0] is String or not args[1] is int or not args[2] is bool or not args[3] is bool:
				return refused
			return Server.leisure.request_song(player_id, args[0], args[1], args[2], args[3])
		&"camp":
			if args.size() != 2 or not args[0] is String or not args[1] is Array:
				return refused
			return _run_camp_action(player_id, args[0], args[1])
		&"guild":
			if args.size() != 2 or not args[0] is String or not args[1] is Array:
				return refused
			return _run_guild_action(player_id, args[0], args[1])
		&"group":
			if args.size() != 2 or not args[0] is String or not args[1] is Array:
				return refused
			var group_args: Array = args[1]
			match args[0]:
				"invite":
					if group_args.size() == 1 and group_args[0] is int:
						return Server.groups.request_invite(player_id, group_args[0])
				"answer":
					if group_args.size() == 1 and group_args[0] is bool:
						return Server.groups.request_answer(player_id, group_args[0])
				"leave":
					return Server.groups.request_leave(player_id)
			return refused
		&"chat":
			if args.size() != 3 or not args[0] is String or not args[1] is String:
				return refused
			match args[0]:
				"text":
					if args[2] is String:
						return Server.chat.request_send(player_id, args[1], args[2])
				"quick":
					if args[2] is int:
						return Server.chat.request_quick(player_id, args[1], args[2])
				"emote":
					if args[2] is String:
						return Server.chat.request_emote(player_id, args[2])
			return refused
		&"safety":
			if args.size() != 3 or not args[0] is String or not args[1] is int:
				return refused
			match args[0]:
				"mute":
					if args[2] is bool:
						return Server.chat.request_mute(player_id, args[1], args[2])
				"block":
					if args[2] is bool:
						return Server.chat.request_block(player_id, args[1], args[2])
				"report":
					if args[2] is String:
						return Server.chat.request_report(player_id, args[1], args[2])
			return refused
		&"companion":
			var companions: CompanionManager = Server.companion_manager()
			if args.size() != 2 or not args[0] is String or not args[1] is String or companions == null:
				return refused
			if args[0] == "come":
				return companions.request_come(player_id, args[1])
			if args[0] == "dismiss":
				return companions.request_dismiss(player_id)
			return refused
		&"coop":
			if args.size() != 2 or not args[0] is NodePath or not args[1] is String:
				return refused
			var bridge: RopeBridge = resolve(args[0]) as RopeBridge
			if bridge == null:
				return refused
			if args[1] == "tie":
				return bridge.request_tie(player_id)
			if args[1] == "hold":
				return bridge.request_hold(player_id)
			return refused
		&"project":
			if args.size() != 3 or not args[0] is String or not args[1] is NodePath or not args[2] is Array:
				return refused
			var site: BuildProject = resolve(args[1]) as BuildProject
			var extra: Array = args[2]
			match args[0]:
				"donate":
					if extra.size() == 2 and extra[0] is String and extra[1] is int:
						return Server.projects.request_donate(player_id, site, extra[0], extra[1])
				"work":
					return Server.projects.request_work(player_id, site)
				"access":
					if extra.size() == 1 and extra[0] is String:
						return Server.projects.request_set_access(player_id, site, extra[0])
			return refused
		&"home":
			if args.size() != 3 or not args[0] is String or not args[1] is NodePath or not args[2] is String:
				return refused
			return Server.homes.request_action(player_id, args[0], resolve(args[1]) as Node3D, args[2])
		&"chest":
			if args.size() != 3 or not args[0] is String or not args[1] is String or not args[2] is int:
				return refused
			match args[0]:
				"deposit": return Server.chests.request_deposit(player_id, args[1], args[2])
				"withdraw": return Server.chests.request_withdraw(player_id, args[1], args[2])
				"deposit_same": return Server.chests.request_deposit_same(player_id)
			return refused
		&"pfadiname":
			if args.size() != 1 or not args[0] is String:
				return refused
			return Server.request_choose_pfadiname(player_id, args[0])
		&"rain_jump":
			return Server.request_rain_jump(player_id) if args.is_empty() else refused
		&"buy_garment":
			if args.size() != 2 or not args[0] is String or not args[1] is String:
				return refused
			return Server.request_buy_garment(player_id, args[0], args[1])
		&"buy", &"sell":
			if args.size() != 3 or not args[0] is String or not args[1] is String or not args[2] is int:
				return refused
			if action == &"buy":
				return Server.request_buy(player_id, args[0], args[1], args[2])
			return Server.request_sell(player_id, args[0], args[1], args[2])
	return refused


func _simple_action(action: StringName, args: Array) -> void:
	if is_remote():
		_rpc_action.rpc_id(1, action, args, _own_position())
	else:
		var result: RequestResult = _run_action(Server.LOCAL_PLAYER_ID, action, args)
		if result != null:
			_finish(action, result.ok, null)


func handle_gather(peer_id: int, point_path: NodePath, reported_position: WorldPosition, quality: float = 1.0, tool_id: String = "") -> bool:
	if not _accept_request(peer_id, reported_position):
		_answer(peer_id, &"gather", false, point_path)
		return false
	var point := resolve(point_path) as GatherPoint
	var ok: bool = point != null and is_finite(quality) and Server.request_gather(peer_id, point, quality, tool_id).ok
	_answer(peer_id, &"gather", ok, point_path)
	return ok


func handle_talk(peer_id: int, npc_path: NodePath, reported_position: WorldPosition) -> bool:
	if not _accept_request(peer_id, reported_position):
		return false
	var npc := resolve(npc_path) as Npc
	var talk_result: TalkResult = Server.request_talk(peer_id, npc) if npc != null else null
	if talk_result == null:
		return false
	_send_talk(peer_id, talk_result)
	return true


func _send_talk(peer_id: int, talk_result: TalkResult) -> void:
	if peer_id == Server.LOCAL_PLAYER_ID and not is_remote():
		Events.dialog_requested.emit(talk_result)
		return
	var offer_ids := PackedStringArray()
	for quest: QuestData in talk_result.offers:
		offer_ids.append(quest.id)
	if peer_id in multiplayer.get_peers():
		_receive_talk.rpc_id(peer_id, talk_result.npc_id, talk_result.npc_name, talk_result.text, offer_ids,
			talk_result.shop_id, talk_result.choose_pfadiname, talk_result.companion, talk_result.knot_exam, talk_result.host_id, talk_result.signs_pass)


func handle_accept_quest(peer_id: int, quest_id: String, reported_position: WorldPosition) -> bool:
	if not _accept_request(peer_id, reported_position):
		_answer(peer_id, &"accept_quest", false, NodePath())
		return false
	var ok: bool = Server.request_accept_quest(peer_id, quest_id).ok
	_answer(peer_id, &"accept_quest", ok, NodePath())
	return ok


func handle_interact(peer_id: int, interactable_path: NodePath, reported_position: WorldPosition) -> bool:
	if not _accept_request(peer_id, reported_position):
		_answer(peer_id, &"interact", false, interactable_path)
		return false
	var interactable := resolve(interactable_path) as Interactable
	var ok: bool = interactable != null and not interactable.interaction_id.is_empty() \
		and Server.request_interact(peer_id, interactable).ok
	_answer(peer_id, &"interact", ok, interactable_path)
	return ok


func handle_craft(peer_id: int, recipe_id: String, reported_position: WorldPosition) -> bool:
	if not _accept_request(peer_id, reported_position):
		_answer(peer_id, &"craft", false, NodePath())
		return false
	var ok: bool = Server.request_craft(peer_id, recipe_id).ok
	_answer(peer_id, &"craft", ok, NodePath())
	return ok


func handle_build(peer_id: int, building_id: String, turn: Basis, place: WorldPosition,
		reported_position: WorldPosition, moving: String = "") -> bool:
	if not _accept_request(peer_id, reported_position):
		_answer(peer_id, &"build", false, NodePath())
		return false
	var ok: bool = place != null and Server.request_build(peer_id, building_id, Transform3D(turn, place.scene()), place, moving).ok
	_answer(peer_id, &"build", ok, NodePath())
	return ok


## Objekt in der Hauptszene zu einem Pfad, den ein Client geschickt hat (oder null).
## Pfade, die aus der Hauptszene hinausführen, gelten nicht.
func path_of(node: Node) -> NodePath:
	return _path_of(node)


## Knoten zu einem Pfad aus path_of (null = gibt es hier nicht). Fremde Pfade führen nie aus der Spielszene hinaus.
func resolve(path: NodePath) -> Node:
	var scene_root: Node = _scene_root()
	if scene_root == null or path.is_empty() or path.is_absolute() or ".." in String(path):
		return null
	return scene_root.get_node_or_null(path)


## Server: den ganzen Zustand sofort an einen Mitspieler schicken (beim Beitreten).
func push_state(peer_id: int) -> void:
	var state: PlayerState = Server.get_state(peer_id)
	if state != null and peer_id in multiplayer.get_peers():
		_receive_state.rpc_id(peer_id, state.to_dict(), state.account_id)
		_queue_department_push()


# Gilt die Anfrage? Nur von bekannten Mitspielern, und die mitgeschickte Position muss plausibel sein.
# Abgelehnte Anfragen bekommen trotzdem eine Antwort (ok = false), damit kein Fenster ewig wartet.
func _accept_request(peer_id: int, reported_position: WorldPosition) -> bool:
	if peer_id <= 1 or Server.get_state(peer_id) == null:
		return false
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP)
	return sync == null or sync.accept_position(peer_id, reported_position)


func _answer(peer_id: int, action: StringName, ok: bool, target_path: NodePath) -> void:
	if peer_id in multiplayer.get_peers():
		_receive_result.rpc_id(peer_id, action, ok, target_path)


func _sender() -> int:
	return multiplayer.get_remote_sender_id() if multiplayer.is_server() else 0


# Server-Signale: eigener Spieler → Signale hier; Mitspieler → am Ende des Bildes an ihren Client.
func _on_server_state_changed(player_id: int, is_inventory: bool) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		if is_inventory:
			inventory_changed.emit()
		else:
			quests_changed.emit()
	elif _is_remote_peer(player_id):
		_dirty_peers[player_id] = true
		if not _push_queued:
			_push_queued = true
			_push_dirty_states.call_deferred()


func _on_server_progression_changed(player_id: int, is_needs: bool) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		if is_needs:
			needs_changed.emit()
		else:
			progression_changed.emit()
	elif _is_remote_peer(player_id):
		_dirty_peers[player_id] = true
		if not _push_queued:
			_push_queued = true
			_push_dirty_states.call_deferred()


func _push_dirty_states() -> void:
	_push_queued = false
	for peer_id: int in _dirty_peers:
		push_state(peer_id)
	_dirty_peers.clear()


func _on_server_notified(player_id: int, text: String) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		notified.emit(text)
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_notification.rpc_id(player_id, text)


func _on_server_quest_completed(player_id: int, quest: QuestData) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		quest_completed.emit(quest)
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_quest_completed.rpc_id(player_id, quest.id)



func _on_server_place_discovered(player_id: int, discovery: DiscoveryData) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		discovered.emit(discovery)
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_discovery.rpc_id(player_id, discovery.id)


func _on_server_message(player_id: int, title: String, text: String) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		Events.message_requested.emit(title, text)
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_message.rpc_id(player_id, title, text)


func _on_server_fishing_event(player_id: int, event: StringName, data: Dictionary) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		fishing_event.emit(event, data)
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_fishing_event.rpc_id(player_id, event, data)


func _on_server_chat(recipients: Array[int], entry: Dictionary) -> void:
	for player_id: int in recipients:
		if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
			chat_received.emit(entry)
		elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
			_receive_chat.rpc_id(player_id, entry)


func _on_server_safety_changed(player_id: int) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		safety_changed.emit()
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_safety.rpc_id(player_id, Server.chat.safety_view(player_id))


@rpc("authority", "call_remote", "reliable")
func _receive_chat(entry: Dictionary) -> void:
	chat_received.emit(entry)


@rpc("authority", "call_remote", "reliable")
func _receive_safety(view: Dictionary) -> void:
	_safety_view = view
	safety_changed.emit()


func _on_server_group_changed(player_ids: Array[int]) -> void:
	for player_id: int in player_ids:
		if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
			group_changed.emit()
		elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
			_receive_group.rpc_id(player_id, Server.groups.view_for(player_id))


func _on_server_horses_changed(player_ids: Array[int]) -> void:
	for player_id: int in player_ids:
		if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
			horses_changed.emit()
		elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
			_receive_horses.rpc_id(player_id, Server.horses.view_for(player_id))


func _on_server_horse_world_changed() -> void:
	horse_world_changed.emit()
	if Network.is_online() and Network.is_server():
		_receive_horse_world.rpc(Server.horses.world_view())


func _on_server_boat_world_changed() -> void:
	boat_world_changed.emit()
	if Network.is_online() and Network.is_server():
		_receive_boat_world.rpc(Server.boats.world_view())


func _on_server_fires_changed() -> void:
	fires_changed.emit()
	if Network.is_online() and Network.is_server():
		_receive_fires.rpc(Server.fires.world_view())


func _on_server_ask_changed(player_id: int) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		ask_changed.emit()
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_ask.rpc_id(player_id, Server.asks.view_of(player_id))


func _on_server_trade_changed(player_id: int) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		trade_changed.emit()
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_trade.rpc_id(player_id, Server.trades.view_for(player_id))


## Server: brennende Feuer an einen neuen Mitspieler schicken.
func push_fires(peer_id: int) -> void:
	if peer_id in multiplayer.get_peers():
		_receive_fires.rpc_id(peer_id, Server.fires.world_view())


func _on_server_npc_held(npc: Npc, held: bool) -> void:
	if Network.is_online() and Network.is_server():
		_receive_npc_held.rpc(_path_of(npc), held)


func _on_server_prank_world_changed() -> void:
	prank_world_changed.emit()
	if Network.is_online() and Network.is_server():
		_receive_prank_world.rpc(Server.pranks.world_view())


func _on_server_pranks_changed(player_ids: Array[int]) -> void:
	for player_id: int in player_ids:
		if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
			pranks_changed.emit()
		elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
			_receive_pranks.rpc_id(player_id, Server.pranks.view_for(player_id))


## Server: Streiche an einen neuen Mitspieler schicken.
func push_pranks(peer_id: int) -> void:
	if peer_id in multiplayer.get_peers():
		_receive_prank_world.rpc_id(peer_id, Server.pranks.world_view())
		_receive_pranks.rpc_id(peer_id, Server.pranks.view_for(peer_id))


## Server: Kanus an einen neuen Mitspieler schicken.
func push_boats(peer_id: int) -> void:
	if peer_id in multiplayer.get_peers():
		_receive_boat_world.rpc_id(peer_id, Server.boats.world_view())


func _on_server_revealed(player_id: int, place: Vector2, radius: float) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		explored_changed.emit()
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_revealed.rpc_id(player_id, WorldPosition.of_flat(place).pack(), radius)


## Server: Die ganze Karte dieser Person ist neu. Danach kommen nur noch einzelne Stellen (_receive_revealed).
func push_explored(player_id: int) -> void:
	if not is_remote() and player_id == Server.LOCAL_PLAYER_ID:
		explored_changed.emit()
	elif _is_remote_peer(player_id) and player_id in multiplayer.get_peers():
		_receive_explored.rpc_id(player_id, Server.exploration.view_of(player_id).to_dict())


## Server: Pferde an einen neuen Mitspieler schicken.
func push_horses(peer_id: int) -> void:
	if peer_id in multiplayer.get_peers():
		_receive_horses.rpc_id(peer_id, Server.horses.view_for(peer_id))
		_receive_horse_world.rpc_id(peer_id, Server.horses.world_view())


func _on_server_department_changed(_department_id: String) -> void:
	if not is_remote():
		department_changed.emit()
	_queue_department_push()


func _queue_department_push() -> void:
	if Network.is_online() and Network.is_server() and not _department_push_queued:
		_department_push_queued = true
		_push_departments.call_deferred()


# Server: jedem Mitspieler seine Abteilung und das Öffentliche schicken (gesammelt am Ende des Bildes).
func _push_departments() -> void:
	_department_push_queued = false
	var public_view: Dictionary = Server.departments.public_view()
	for peer_id: int in multiplayer.get_peers():
		var state: PlayerState = Server.get_state(peer_id)
		if state == null:
			continue
		var department: Department = Server.departments.of_account(state.account_id)
		_receive_departments.rpc_id(peer_id, department.to_dict() if department != null else {}, public_view)
	department_changed.emit()  # Krawatten der Mitspieler auch beim Gastgeber neu färben


func _is_remote_peer(player_id: int) -> bool:
	return Network.is_online() and Network.is_server() and player_id != Server.LOCAL_PLAYER_ID


# --------------------------------------------------------------------------------------------
# Client: Antworten des Servers
# --------------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _receive_state(data: Dictionary, account_id: String) -> void:
	var first: bool = get_state().account_id.is_empty()
	get_state().account_id = account_id
	get_state().load_from_dict(data)
	if first:
		print("Client: Zustand vom Server erhalten (%d Quests aktiv)." % get_state().quest_log.get_active_ids().size())


@rpc("authority", "call_remote", "reliable")
func _receive_horses(view: Dictionary) -> void:
	_horse_view = view
	horses_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_horse_world(world: Array) -> void:
	_horse_world = world
	horse_world_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_npc_held(npc_path: NodePath, held: bool) -> void:
	var npc := resolve(npc_path) as Npc  # null = weit weg, hier nicht geladen
	if npc != null:
		npc.is_held = held


@rpc("authority", "call_remote", "reliable")
func _receive_fires(burning: Dictionary) -> void:
	_fires = burning
	fires_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_ask(ask: Dictionary) -> void:
	_ask = ask
	ask_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_trade(view: Dictionary) -> void:
	_trade = view
	trade_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_boat_world(world: Array) -> void:
	_boat_world = world
	boat_world_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_prank_world(world: Dictionary) -> void:
	_prank_world = world
	prank_world_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_pranks(view: Dictionary) -> void:
	_prank_view = view
	pranks_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_explored(data: Dictionary) -> void:
	_explored.load_from_dict(data)
	explored_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_revealed(place: PackedFloat64Array, radius: float) -> void:
	_explored.mark(WorldPosition.from_list(place).flat_scene(), radius)
	explored_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_group(view: Dictionary) -> void:
	_group_view = view
	group_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_departments(own: Dictionary, public_view: Dictionary) -> void:
	_department_data = own
	_department_public = public_view
	department_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_notification(text: String) -> void:
	notified.emit(text)


@rpc("authority", "call_remote", "reliable")
func _receive_message(title: String, text: String) -> void:
	Events.message_requested.emit(title, text)


@rpc("authority", "call_remote", "reliable")
func _receive_fishing_event(event: StringName, data: Dictionary) -> void:
	fishing_event.emit(event, data)


@rpc("authority", "call_remote", "reliable")
func _receive_discovery(discovery_id: String) -> void:
	var discovery: DiscoveryData = GameData.get_discovery(discovery_id)
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	if discovery == null and world != null:  # ein Dorf im offenen Land steht in keiner Datei
		discovery = world.village_discovery(discovery_id)
		if discovery == null:
			discovery = world.region_discovery(discovery_id)
	if discovery != null:
		discovered.emit(discovery)


@rpc("authority", "call_remote", "reliable")
func _receive_quest_completed(quest_id: String) -> void:
	var quest: QuestData = GameData.get_quest(quest_id)
	if quest != null:
		quest_completed.emit(quest)


@rpc("authority", "call_remote", "reliable")
func _receive_talk(npc_id: String, npc_name: String, text: String, offer_ids: PackedStringArray,
		shop_id: String, choose_pfadiname: bool, companion: String, knot_exam: String, host_id: String, signs_pass: bool) -> void:
	var talk_result := TalkResult.new()
	talk_result.knot_exam = knot_exam if GameData.get_knot(knot_exam) != null else ""
	talk_result.companion = companion
	talk_result.host_id = host_id
	talk_result.signs_pass = signs_pass
	talk_result.shop_id = shop_id
	talk_result.choose_pfadiname = choose_pfadiname
	talk_result.npc_id = npc_id
	talk_result.npc_name = npc_name
	talk_result.text = text
	for quest_id: String in offer_ids:
		var quest: QuestData = GameData.get_quest(quest_id)
		if quest != null:
			talk_result.offers.append(quest)
	Events.dialog_requested.emit(talk_result)


@rpc("authority", "call_remote", "reliable")
func _receive_result(action: StringName, ok: bool, target_path: NodePath) -> void:
	var target: Variant = resolve(target_path) if not target_path.is_empty() else null
	_finish(action, ok, _asked_recipe if action == &"craft" else target)


# --------------------------------------------------------------------------------------------
# Hilfsfunktionen
# --------------------------------------------------------------------------------------------

func _finish(action: StringName, ok: bool, target: Variant) -> void:
	request_finished.emit(action, ok, target)


func _scene_root() -> Node:
	return get_tree().get_first_node_in_group(&"main_scene")  # siehe scripts/main/main.gd


func _path_of(node: Node) -> NodePath:
	var scene_root: Node = _scene_root()
	return scene_root.get_path_to(node) if scene_root != null else NodePath()


# Genaue Stelle der eigenen Figur, verpackt für den Server.
func _own_position() -> PackedFloat64Array:
	var own_player: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP)
	return (WorldPosition.of(own_player.global_position) if own_player != null else WorldPosition.new()).pack()
