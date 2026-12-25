# Gemeinsames Bauen auf dem Server (Konzept 6.6, Beispiel «Waldhütte»): Etappen, Mithelfen, Beitragsliste.
#   Material bringen  → request_donate (Punkte pro Gegenstand)
#   Mitarbeiten       → request_work   (Punkte pro Arbeitsschritt, kostet etwas Energie)
#   Wer helfen darf   → request_set_access (nur Besitzer: niemand / Abteilung / alle)
# Ist die letzte Etappe fertig: Baukunst-XP nach eigenem Beitrag + gleicher Bonus für alle mit mind. 5 %.
# Wer gerade nicht da ist, bekommt seine Belohnung beim nächsten Einloggen (nichts verfällt).
# Erreichbar über Server.projects; Anfragen vom Client über Client.project(…).
class_name ProjectService
extends RefCounted

var _server: Node


func _init(server: Node) -> void:
	_server = server


func config() -> ProjectConfig:
	return GameData.projects


## Neuer Stand für eine frisch platzierte Baustelle.
static func new_project() -> Dictionary:
	return {"stage": 0, "delivered": {}, "work": 0, "contributions": {}, "done": false, "pending_rewards": {}}


## Was der laufenden Etappe noch fehlt: {Gegenstand: Menge}.
static func missing_for(building: BuildingData, project: Dictionary) -> Dictionary:
	var missing: Dictionary = {}
	if bool(project.get("done", false)):
		return missing
	var stage: BuildStageData = building.stages[int(project.get("stage", 0))]
	var delivered: Dictionary = project.get("delivered", {})
	for cost: ItemAmount in stage.costs:
		var still: int = cost.amount - int(delivered.get(cost.item.id, 0))
		if still > 0:
			missing[cost.item.id] = still
	return missing


## Anteile in Prozent (0–1) je Konto.
static func shares(project: Dictionary) -> Dictionary:
	var contributions: Dictionary = project.get("contributions", {})
	var total: int = 0
	for account_id: String in contributions:
		total += int(contributions[account_id].get("points", 0))
	var result: Dictionary = {}
	for account_id: String in contributions:
		result[account_id] = float(contributions[account_id].get("points", 0)) / maxf(total, 1.0)
	return result


func request_donate(player_id: int, site: BuildProject, item_id: String, amount: int) -> RequestResult:
	var check: RequestResult = _check_helper(player_id, site)
	if not check.ok:
		return check
	var project: Dictionary = site.get_project().duplicate(true)
	var still: int = int(missing_for(site.get_building(), project).get(item_id, 0))
	if still <= 0:
		return _server._fail(player_id, TranslationServer.translate("Das braucht diese Etappe nicht (mehr)."))
	var state: PlayerState = _server.get_state(player_id)
	var given: int = mini(mini(amount, still), state.inventory.count(item_id))
	if given <= 0:
		return _server._fail(player_id, TranslationServer.translate("Das hast du nicht dabei."))
	state.inventory.remove(item_id, given)
	project["delivered"][item_id] = int(project["delivered"].get(item_id, 0)) + given
	_add_points(player_id, project, given * config().points_per_item)
	_server._notify(player_id, TranslationServer.translate("Gebracht: %d %s") % [given, GameData.get_item(item_id).display_name])
	_update(site, project)
	return RequestResult.success()


func request_work(player_id: int, site: BuildProject) -> RequestResult:
	var check: RequestResult = _check_helper(player_id, site)
	if not check.ok:
		return check
	var building: BuildingData = site.get_building()
	var project: Dictionary = site.get_project().duplicate(true)
	if not missing_for(building, project).is_empty():
		return _server._fail(player_id, TranslationServer.translate("Zuerst muss das Material für diese Etappe da sein."))
	var stage: BuildStageData = building.stages[int(project["stage"])]
	project["work"] = int(project["work"]) + 1
	_add_points(player_id, project, config().points_per_work)
	_server._spend_energy(player_id, config().work_activity)
	if int(project["work"]) >= stage.work_steps:
		_finish_stage(player_id, site, building, project, stage)
	else:
		_server._notify(player_id, TranslationServer.translate("%s: %d von %d") % [stage.work_text, int(project["work"]), stage.work_steps])
	_update(site, project)
	return RequestResult.success()


## Wer darf mithelfen? access: «owner» (niemand sonst), «department» (die eigene Abteilung), «all».
func request_set_access(player_id: int, site: BuildProject, access: String) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or site == null or not access in [Permissions.ACCESS_OWNER, Permissions.ACCESS_DEPARTMENT, Permissions.ACCESS_ALL]:
		return RequestResult.failure(TranslationServer.translate("Ungültige Anfrage."))
	if String(site.get_meta(&"owner", "")) != Permissions.player_owner(state.account_id):
		return _server._fail(player_id, TranslationServer.translate("Das entscheidet, wer die Baustelle angelegt hat."))
	site.set_meta(&"access", access)
	_update(site, site.get_project())
	return RequestResult.success()


## Belohnungen, die beim Fertigstellen offen blieben (Spieler war nicht da) – beim Einloggen.
func grant_pending(player_id: int) -> void:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or state.account_id.is_empty():
		return
	for site: BuildProject in _server.get_tree().get_nodes_in_group(BuildProject.GROUP):
		var project: Dictionary = site.get_project()
		var pending: Dictionary = project.get("pending_rewards", {})
		if not pending.has(state.account_id):
			continue
		project = project.duplicate(true)
		var xp: int = int(project["pending_rewards"][state.account_id])
		project["pending_rewards"].erase(state.account_id)
		_reward(player_id, site.get_building(), xp)
		_update(site, project)


# --- Hilfen -----------------------------------------------------------------------------------

func _check_helper(player_id: int, site: BuildProject) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or site == null or site.get_building() == null or not site.get_building().is_project():
		return RequestResult.failure(TranslationServer.translate("Hier ist keine Baustelle."))
	if site.is_done():
		return _server._fail(player_id, TranslationServer.translate("Das ist schon fertig gebaut."))
	if not _server._is_near(player_id, site.global_position, GameData.rules.max_build_distance):
		return _server._fail(player_id, TranslationServer.translate("Geh näher zur Baustelle."))
	if not Permissions.can_help(String(site.get_meta(&"owner", "")), String(site.get_meta(&"access", Permissions.ACCESS_OWNER)), state.account_id):
		return _server._fail(player_id, TranslationServer.translate("Hier darfst du (noch) nicht mithelfen."))
	return RequestResult.success()


func _add_points(player_id: int, project: Dictionary, points: int) -> void:
	var account_id: String = _server.get_state(player_id).account_id
	var entry: Dictionary = project["contributions"].get(account_id, {"name": "", "points": 0})
	entry["name"] = _server.display_name_of(player_id)
	entry["points"] = int(entry["points"]) + points
	project["contributions"][account_id] = entry
	_server.count_stat(player_id, "community_contributions")


func _finish_stage(player_id: int, site: BuildProject, building: BuildingData, project: Dictionary, stage: BuildStageData) -> void:
	var next: int = int(project["stage"]) + 1
	project["delivered"] = {}
	project["work"] = 0
	if next < building.stages.size():
		project["stage"] = next
		_tell_helpers(project, TranslationServer.translate("%s: Etappe «%s» fertig! Weiter mit «%s».") % [building.display_name,
			stage.display_name, building.stages[next].display_name])
		return
	project["stage"] = building.stages.size()
	project["done"] = true
	_tell_helpers(project, TranslationServer.translate("%s ist fertig gebaut – danke allen, die mitgeholfen haben!") % building.display_name)
	var cfg: ProjectConfig = config()
	var share_of: Dictionary = shares(project)
	for account_id: String in project["contributions"]:
		var xp: int = int(project["contributions"][account_id]["points"]) * cfg.xp_per_point
		if float(share_of[account_id]) >= cfg.min_share:
			xp += cfg.completion_bonus_xp
		var helper: int = _player_of(account_id)
		if helper >= 0:
			_reward(helper, building, xp)
		else:
			project["pending_rewards"][account_id] = xp
	_record_in_chronicle(site, building, project)
	# Ein Bau des ganzen Tals zählt für alle, die gerade da sind.
	var is_community: bool = String(site.get_meta(&"owner", "")) == Permissions.OWNER_WORLD
	for builder: int in (_server.get_player_ids() if is_community else [player_id]):
		_server._process_quest_event(builder, QuestEvent.new(QuestEvent.BUILDING_BUILT, building.id))


# Abteilungschronik (Block E): Bauten auf dem Abteilungsplatz oder für die Abteilung freigegeben.
func _record_in_chronicle(site: BuildProject, building: BuildingData, project: Dictionary) -> void:
	var owner_text: String = String(site.get_meta(&"owner", ""))
	var department: Department = null
	if owner_text.begins_with(Permissions.OWNER_DEPARTMENT_PREFIX):
		department = _server.departments.get_department(owner_text.trim_prefix(Permissions.OWNER_DEPARTMENT_PREFIX))
	elif owner_text.begins_with(Permissions.OWNER_PLAYER_PREFIX) \
			and String(site.get_meta(&"access", "")) == Permissions.ACCESS_DEPARTMENT:
		department = _server.departments.of_account(owner_text.trim_prefix(Permissions.OWNER_PLAYER_PREFIX))
	if department == null:
		return
	var names: Array[String] = []
	for account_id: String in project["contributions"]:
		names.append(String(project["contributions"][account_id]["name"]))
	_server.departments.record_building(department.id, building.display_name, names)


func _reward(player_id: int, building: BuildingData, xp: int) -> void:
	var skills: Array[String] = [config().skill_id]
	_server.grant_xp(player_id, xp, skills)
	_server.count_stat(player_id, "projects_built")
	_server._notify(player_id, TranslationServer.translate("Dein Beitrag zu %s: +%d XP Baukunst") % [building.display_name, xp])


func _tell_helpers(project: Dictionary, text: String) -> void:
	for account_id: String in project["contributions"]:
		var helper: int = _player_of(account_id)
		if helper >= 0:
			_server._notify(helper, text)


func _player_of(account_id: String) -> int:
	for player_id: int in _server.get_player_ids():
		if _server.get_state(player_id).account_id == account_id:
			return player_id
	return -1


func _update(site: BuildProject, project: Dictionary) -> void:
	site.set_project(project)
	_server.building_changed.emit(site)
