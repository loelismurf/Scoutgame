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

## Der Rucksack eines Spielers hat sich verändert.
signal inventory_changed(player_id: int)
## Die Quests eines Spielers haben sich verändert.
signal quests_changed(player_id: int)
## Rang, Fähigkeiten, Batzen oder Abzeichen eines Spielers haben sich verändert.
signal progression_changed(player_id: int)
## Ein Spieler hat ein Abzeichen verdient (für eine grosse Anzeige).
signal badge_earned(player_id: int, badge: BadgeData)
## Eine kurze Meldung für einen Spieler, z. B. «+2 Holz» oder «Rucksack voll».
signal player_notified(player_id: int, text: String)
## Ein Spieler hat eine Quest abgeschlossen.
signal quest_completed(player_id: int, quest: QuestData)
## Ein Gebäude wurde in die Welt gesetzt (für Anzeige-Effekte; später auch für die Clients).
signal building_spawned(instance: Node3D, building: BuildingData)
## Ein Gebäude wurde abgebaut (Objekt-ID) – für Spielstand und Mitspieler.
signal building_removed(object_id: String)
## Ein Sammelpunkt wurde geleert (für Mitspieler: dort ist jetzt auch nichts mehr).
signal gather_point_depleted(point: GatherPoint)

# player_id → PlayerState
var _states: Dictionary = {}
# player_id → Spielerfigur in der Welt (für Entfernungsprüfungen)
var _player_nodes: Dictionary = {}


# --------------------------------------------------------------------------------------------
# Spieler an- und abmelden
# --------------------------------------------------------------------------------------------

func register_player(player_id: int, player_node: Node3D) -> void:
	_player_nodes[player_id] = player_node
	if _states.has(player_id):
		return  # Zustand bleibt erhalten, z. B. nach einem Szenenwechsel
	var state := PlayerState.new(player_id, GameData.rules.backpack_slots)
	state.inventory.changed.connect(func() -> void: inventory_changed.emit(player_id))
	state.quest_log.changed.connect(func() -> void: quests_changed.emit(player_id))
	state.progression.changed.connect(func() -> void: progression_changed.emit(player_id))
	_states[player_id] = state


func unregister_player(player_id: int) -> void:
	_player_nodes.erase(player_id)


## Spieler ist gegangen: Zustand vergessen (vorher speichern – das macht SaveSession.save_player).
func remove_player(player_id: int) -> void:
	_player_nodes.erase(player_id)
	_states.erase(player_id)


## Alle Spieler, deren Zustand der Server gerade kennt.
func get_player_ids() -> Array[int]:
	var result: Array[int] = []
	for player_id: int in _states:
		result.append(player_id)
	return result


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
	var position: Vector3 = instance.global_position
	return {
		"object_id": String(instance.get_meta(&"object_id")),
		"building_id": String(instance.get_meta(&"building_id")),
		"owner": String(instance.get_meta(&"owner", Permissions.OWNER_WORLD)),
		"access": String(instance.get_meta(&"access", Permissions.ACCESS_OWNER)),
		"position": [position.x, position.y, position.z],
		"rotation_y": instance.global_rotation.y,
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
	var saved_position: Array = data.get("position", [0, 0, 0])
	var placement := Transform3D(Basis(Vector3.UP, float(data.get("rotation_y", 0.0))),
		Vector3(saved_position[0], saved_position[1], saved_position[2]))
	var instance: Node3D = _spawn_building(container, building, placement, object_id,
		String(data.get("owner", Permissions.OWNER_WORLD)))
	instance.set_meta(&"access", String(data.get("access", Permissions.ACCESS_OWNER)))
	return instance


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
	for child: Node in container.get_children():
		if child.get_meta(&"object_id", "") == object_id:
			return child as Node3D
	return null


## Setzt alles zurück (für Tests).
func reset() -> void:
	_states.clear()
	_player_nodes.clear()


# --------------------------------------------------------------------------------------------
# Anfragen
# --------------------------------------------------------------------------------------------

## Sammeln an einem Sammelpunkt (Totholz, Steine …).
func request_gather(player_id: int, point: GatherPoint) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return RequestResult.failure("Unbekannter Spieler.")
	if not point.is_available():
		return _fail(player_id, "Hier ist gerade nichts mehr zu holen.")
	if not _is_near(player_id, point.global_position, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var source: GatherSourceData = point.source
	if not state.inventory.add(source.item.id, source.amount):
		return _fail(player_id, "Dein Rucksack ist voll.")
	point.deplete()
	gather_point_depleted.emit(point)
	_notify(player_id, "+%d %s" % [source.amount, source.item.display_name])
	count_stat(player_id, "gathered", source.amount)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Eine Figur ansprechen: erledigt passende Quest-Ziele und liefert, was die Figur sagt.
func request_talk(player_id: int, npc: Npc) -> TalkResult:
	var state: PlayerState = get_state(player_id)
	if state == null or not _is_near(player_id, npc.global_position, GameData.rules.max_use_distance):
		return null
	var npc_id: String = npc.data.id
	var finished: Array[QuestData] = _process_quest_event(player_id,
		QuestEvent.new(QuestEvent.NPC_TALKED, npc_id))

	var result := TalkResult.new()
	result.npc_id = npc_id
	result.npc_name = npc.data.display_name
	result.offers = _get_offers(state, npc_id)
	if not finished.is_empty():
		result.text = finished[-1].completion_text
	elif not result.offers.is_empty():
		result.text = result.offers[0].offer_text
	else:
		result.text = npc.data.greeting
	return result


## Eine Quest annehmen (nur bei der Figur, die sie vergibt).
func request_accept_quest(player_id: int, quest_id: String) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var quest: QuestData = GameData.get_quest(quest_id)
	if state == null or quest == null:
		return RequestResult.failure("Unbekannte Quest.")
	if not _is_near_npc(player_id, quest.giver_npc_id):
		return _fail(player_id, "Du musst bei %s sein." % _npc_name(quest.giver_npc_id))
	if not state.quest_log.accept(quest):
		return _fail(player_id, "Diese Aufgabe kannst du jetzt nicht annehmen.")
	_notify(player_id, "Neue Aufgabe: %s" % quest.title)
	# Vielleicht ist das erste Ziel schon erfüllt (z. B. Holz schon im Rucksack).
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	return RequestResult.success()


## Ein Objekt mit interaction_id wurde benutzt (für Quest-Ziele «interact»).
func request_interact(player_id: int, interactable: Interactable) -> RequestResult:
	if get_state(player_id) == null:
		return RequestResult.failure("Unbekannter Spieler.")
	if not _is_near(player_id, interactable.global_position, GameData.rules.max_use_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	_process_quest_event(player_id,
		QuestEvent.new(QuestEvent.OBJECT_INTERACTED, interactable.interaction_id))
	return RequestResult.success()


## Ein Spieler hat einen Quest-Ort betreten.
func request_reach_location(player_id: int, location: QuestLocation) -> RequestResult:
	var player_node: Node3D = _player_nodes.get(player_id)
	if get_state(player_id) == null or player_node == null:
		return RequestResult.failure("Unbekannter Spieler.")
	# Der Server prüft selbst, ob die Figur wirklich im Bereich steht.
	if not location.overlaps_body(player_node):
		return RequestResult.failure("Nicht am Ort.")
	raise_stat(player_id, "location:" + location.location_id, 1)
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.LOCATION_REACHED, location.location_id))
	return RequestResult.success()


## Etwas an einer Werkstation herstellen.
func request_craft(player_id: int, recipe_id: String) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var recipe: RecipeData = GameData.get_recipe(recipe_id)
	if state == null or recipe == null:
		return RequestResult.failure("Unbekanntes Rezept.")
	if not _is_near_station(player_id, recipe.station_id):
		return _fail(player_id, "Dafür brauchst du eine Werkstation in der Nähe.")
	if not state.inventory.has_all(recipe.ingredients):
		return _fail(player_id, "Dir fehlt Material.")
	if not state.inventory.can_add(recipe.result.item.id, recipe.result.amount):
		return _fail(player_id, "Dein Rucksack ist voll.")
	for ingredient: ItemAmount in recipe.ingredients:
		state.inventory.remove(ingredient.item.id, ingredient.amount)
	state.inventory.add(recipe.result.item.id, recipe.result.amount)
	_notify(player_id, "Hergestellt: %s" % recipe.result.describe())
	count_stat(player_id, "crafted", recipe.result.amount)
	_process_quest_event(player_id,
		QuestEvent.new(QuestEvent.ITEM_CRAFTED, recipe.result.item.id, recipe.result.amount))
	return RequestResult.success()


## Ein Gebäude an einer Stelle bauen.
func request_build(player_id: int, building_id: String, placement: Transform3D) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	var building: BuildingData = GameData.get_building(building_id)
	var container: Node3D = get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if state == null or building == null or container == null:
		return RequestResult.failure("Bauen ist hier nicht möglich.")
	if not _is_near(player_id, placement.origin, GameData.rules.max_build_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var problem: String = BuildRules.check_placement(container, building, placement)
	if not problem.is_empty():
		return _fail(player_id, problem)
	if not state.inventory.has_all(building.costs):
		return _fail(player_id, "Dir fehlt Material.")
	for cost: ItemAmount in building.costs:
		state.inventory.remove(cost.item.id, cost.amount)
	var instance: Node3D = _spawn_building(container, building, placement, Uuid.v4(),
		Permissions.player_owner(state.account_id))
	building_spawned.emit(instance, building)
	_notify(player_id, "Gebaut: %s" % building.display_name)
	count_stat(player_id, "built")
	_process_quest_event(player_id, QuestEvent.new(QuestEvent.BUILDING_BUILT, building.id))
	return RequestResult.success()


## Ein Gebäude abbauen: nur mit Recht (Permissions), Material kommt zurück (dismantle_refund_ratio).
func request_dismantle(player_id: int, instance: Node3D) -> RequestResult:
	var state: PlayerState = get_state(player_id)
	if state == null or instance == null or BuildRules.find_building(instance) != instance:
		return RequestResult.failure("Das kann man nicht abbauen.")
	var building: BuildingData = GameData.get_building(String(instance.get_meta(&"building_id", "")))
	if building == null:
		return _fail(player_id, "Das kann man nicht abbauen.")
	if not _is_near(player_id, instance.global_position, GameData.rules.max_build_distance):
		return _fail(player_id, "Das ist zu weit weg.")
	var owner_text: String = String(instance.get_meta(&"owner", Permissions.OWNER_WORLD))
	if not Permissions.can_modify(owner_text, String(instance.get_meta(&"access", "")), state.account_id):
		return _fail(player_id, Permissions.explain_denial(owner_text))
	var refund: Array[ItemAmount] = _refund_for(building)
	if not state.inventory.can_add_all(refund):
		return _fail(player_id, "Dein Rucksack ist zu voll für das Material.")
	var object_id: String = String(instance.get_meta(&"object_id"))
	forget_building(object_id)
	for entry: ItemAmount in refund:
		state.inventory.add(entry.item.id, entry.amount)
	building_removed.emit(object_id)
	_notify(player_id, "Abgebaut: %s – Material zurück im Rucksack" % building.display_name)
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
	_notify(player_id, "+%d Erfahrung" % amount)
	for new_rank: int in result.ranks:
		_notify(player_id, "Pfadi-Rang %d erreicht!" % new_rank)
	for entry: Array in result.skills:
		var skill: SkillData = GameData.get_skill(entry[0])
		var skill_name: String = skill.display_name if skill != null else String(entry[0])
		var unlock: String = skill.unlock_at(entry[1]) if skill != null else ""
		_notify(player_id, "%s Stufe %d%s" % [skill_name, entry[1], (" – neu: " + unlock) if unlock != "" else ""])
	_check_badges(player_id)


func grant_batzen(player_id: int, amount: int) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null or amount <= 0:
		return
	state.progression.add_batzen(amount)
	_notify(player_id, "+%d Batzen" % amount)
	_check_badges(player_id)


## Einen Zähler erhöhen (für Abzeichen), z. B. «good_deeds».
func count_stat(player_id: int, key: String, amount: int = 1) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return
	state.progression.add_stat(key, amount)
	_check_badges(player_id)


## Einen Zähler auf mindestens diesen Wert setzen (z. B. erreichtes Story-Kapitel).
func raise_stat(player_id: int, key: String, value: int) -> void:
	var state: PlayerState = get_state(player_id)
	if state == null:
		return
	state.progression.raise_stat(key, value)
	_check_badges(player_id)


func _check_badges(player_id: int) -> void:
	for badge: BadgeData in get_state(player_id).progression.award_badges(GameData.get_all_badges()):
		_notify(player_id, "Abzeichen verdient: %s" % badge.display_name)
		badge_earned.emit(player_id, badge)


# --------------------------------------------------------------------------------------------
# Hilfsfunktionen
# --------------------------------------------------------------------------------------------

# Leitet ein Ereignis an das Quest-Tagebuch weiter und verteilt Belohnungen.
# Gibt die dadurch abgeschlossenen Quests zurück.
func _process_quest_event(player_id: int, event: QuestEvent) -> Array[QuestData]:
	var state: PlayerState = get_state(player_id)
	var finished: Array[QuestData] = []
	for quest_id: String in state.quest_log.handle_event(event, state.inventory):
		var quest: QuestData = GameData.get_quest(quest_id)
		finished.append(quest)
		_grant_rewards(player_id, quest)
		_notify(player_id, "Aufgabe erledigt: %s" % quest.title)
		quest_completed.emit(player_id, quest)
	# Belohnungen verändern den Rucksack – das kann Sammelziele anderer Quests erfüllen.
	if not finished.is_empty():
		finished.append_array(_process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED)))
	return finished


func _grant_rewards(player_id: int, quest: QuestData) -> void:
	var inventory: Inventory = get_state(player_id).inventory
	grant_batzen(player_id, quest.reward_batzen)
	grant_xp(player_id, quest.reward_xp, quest.reward_skills)
	raise_stat(player_id, "quest:" + quest.id, 1)
	count_stat(player_id, "quests_completed")
	for reward: ItemAmount in quest.reward_items:
		if inventory.add(reward.item.id, reward.amount):
			_notify(player_id, "+%s" % reward.describe())
		else:
			# Bekannte Grenze im Prototyp: Ohne Truhe gibt es noch keinen Ausweichplatz.
			_notify(player_id, "Kein Platz im Rucksack für %s!" % reward.describe())


func _get_offers(state: PlayerState, npc_id: String) -> Array[QuestData]:
	var offers: Array[QuestData] = []
	for quest: QuestData in GameData.get_all_quests():
		if quest.giver_npc_id == npc_id and state.quest_log.can_accept(quest):
			offers.append(quest)
	return offers


# Setzt ein Gebäude in die Welt. object_id (UUID) und owner («player:<id>», Persistenzmodell 3)
# kommen vom Server bzw. beim Laden aus dem Spielstand.
func _spawn_building(container: Node3D, building: BuildingData, placement: Transform3D,
		object_id: String, owner_text: String) -> Node3D:
	var instance: Node3D = building.scene.instantiate()
	instance.name = "%s_%s" % [building.id, object_id.substr(0, 8)]
	instance.set_meta(&"object_id", object_id)
	instance.set_meta(&"building_id", building.id)
	instance.set_meta(&"owner", owner_text)
	container.add_child(instance)
	instance.global_transform = placement
	return instance


# Was man beim Abbauen zurückbekommt (Baukosten × dismantle_refund_ratio, abgerundet).
func _refund_for(building: BuildingData) -> Array[ItemAmount]:
	var result: Array[ItemAmount] = []
	for cost: ItemAmount in building.costs:
		var amount: int = floori(cost.amount * GameData.rules.dismantle_refund_ratio + 0.001)
		if amount > 0:
			var entry := ItemAmount.new()
			entry.item = cost.item
			entry.amount = amount
			result.append(entry)
	return result


func _is_near(player_id: int, position: Vector3, max_distance: float) -> bool:
	var player_node: Node3D = _player_nodes.get(player_id)
	return player_node != null and player_node.global_position.distance_to(position) <= max_distance


func _is_near_npc(player_id: int, npc_id: String) -> bool:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id and _is_near(player_id, npc.global_position, GameData.rules.max_use_distance):
			return true
	return false


func _is_near_station(player_id: int, station_id: String) -> bool:
	for station: CraftingStation in get_tree().get_nodes_in_group(CraftingStation.GROUP):
		if station.station_id == station_id \
				and _is_near(player_id, station.global_position, GameData.rules.max_station_distance):
			return true
	return false


func _npc_name(npc_id: String) -> String:
	var npc: NpcData = GameData.get_npc(npc_id)
	return npc.display_name if npc != null else npc_id


func _notify(player_id: int, text: String) -> void:
	player_notified.emit(player_id, text)


func _fail(player_id: int, text: String) -> RequestResult:
	_notify(player_id, text)
	return RequestResult.failure(text)
