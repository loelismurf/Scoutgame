# Spielgruppen auf dem Server (Konzept 4: Gruppe für eine Spielsitzung). Gruppen sind vorübergehend:
# Sie werden nicht gespeichert und lösen sich auf, wenn alle gegangen sind.
#   Einladen → request_invite · Annehmen/Ablehnen → request_answer · Verlassen → request_leave
# Gruppenquests (QuestData.group_mode) nutzen die Gruppe: Einzelaktionen zählen für alle in der Nähe,
# und es gibt einen kleinen Teamwork-Bonus (data/balancing/groups.tres).
class_name GroupService
extends RefCounted

## Diese Spieler sehen eine geänderte Gruppe (Mitglieder, Einladungen).
signal changed(player_ids: Array[int])

var _server: Node
var _next_group_id: int = 1
# Gruppen-Nummer → Mitglieder (Spieler-IDs, Reihenfolge = Beitritt)
var _groups: Dictionary = {}
# Spieler-ID → Gruppen-Nummer
var _group_of: Dictionary = {}
# Eingeladene Spieler-ID → einladende Spieler-ID
var _invites: Dictionary = {}


func _init(server: Node) -> void:
	_server = server


func config() -> GroupConfig:
	return GameData.groups


func clear() -> void:
	_groups.clear()
	_group_of.clear()
	_invites.clear()


## Alle Mitglieder der Gruppe dieses Spielers (mit ihm selbst), oder nur er allein.
func members_of(player_id: int) -> Array[int]:
	var result: Array[int] = []
	if _group_of.has(player_id):
		for member: int in _groups[_group_of[player_id]]:
			result.append(member)
	else:
		result.append(player_id)
	return result


func is_grouped(player_id: int) -> bool:
	return _group_of.has(player_id)


## Andere Gruppenmitglieder in der Nähe (ohne den Spieler selbst).
func nearby_members(player_id: int, radius: float = -1.0) -> Array[int]:
	var result: Array[int] = []
	var node: Node3D = _server.get_player_node(player_id)
	if node == null:
		return result
	var distance: float = radius if radius > 0.0 else config().share_radius
	for member: int in members_of(player_id):
		if member != player_id and _server._is_near(member, node.global_position, distance):
			result.append(member)
	return result


## Wer hat diesen Spieler eingeladen? (−1 = niemand)
func invite_from(player_id: int) -> int:
	return int(_invites.get(player_id, -1))


## Was ein Spieler über seine Gruppe wissen darf: {members: [{id, name}], invite: {id, name} oder {}}.
func view_for(player_id: int) -> Dictionary:
	var members: Array = []
	if is_grouped(player_id):
		for member: int in members_of(player_id):
			members.append({"id": member, "name": _server.display_name_of(member)})
	var invite: Dictionary = {}
	if _invites.has(player_id):
		invite = {"id": _invites[player_id], "name": _server.display_name_of(_invites[player_id])}
	return {"members": members, "invite": invite}


func request_invite(player_id: int, target_id: int) -> RequestResult:
	if _server.get_state(player_id) == null or _server.get_state(target_id) == null or target_id == player_id:
		return RequestResult.failure(TranslationServer.translate("Diese Person ist nicht da."))
	var inviter: Node3D = _server.get_player_node(player_id)
	if inviter == null or not _server._is_near(target_id, inviter.global_position, config().invite_radius):
		return _server._fail(player_id, TranslationServer.translate("Einladen kannst du, wer in deiner Nähe ist."))
	if _server.chat.is_blocked_between(player_id, target_id):
		return _server._fail(player_id, TranslationServer.translate("Das geht nicht."))
	if is_grouped(target_id):
		return _server._fail(player_id, TranslationServer.translate("%s ist schon in einer Gruppe.") % _server.display_name_of(target_id))
	if members_of(player_id).size() >= config().max_size:
		return _server._fail(player_id, TranslationServer.translate("Die Gruppe ist voll."))
	_invites[target_id] = player_id
	_server._notify(target_id, TranslationServer.translate("%s lädt dich in die Gruppe ein ({key:toggle_group}).") % _server.display_name_of(player_id))
	_server._notify(player_id, TranslationServer.translate("Einladung an %s geschickt.") % _server.display_name_of(target_id))
	_changed([player_id, target_id])
	return RequestResult.success()


func request_answer(player_id: int, accept: bool) -> RequestResult:
	if not _invites.has(player_id):
		return RequestResult.failure(TranslationServer.translate("Keine Einladung offen."))
	var inviter: int = _invites[player_id]
	_invites.erase(player_id)
	if not accept or _server.get_state(inviter) == null:
		_changed([player_id, inviter])
		return RequestResult.success()
	if inviter in members_of(player_id):  # inzwischen schon zusammen
		_changed([player_id])
		return RequestResult.success()
	if members_of(inviter).size() >= config().max_size:
		_changed([player_id, inviter])
		return _server._fail(player_id, TranslationServer.translate("Die Gruppe ist inzwischen voll."))
	if is_grouped(player_id):  # erst jetzt: Eine volle Gruppe darf einen nicht die eigene kosten
		_leave(player_id)
	if not is_grouped(inviter):
		_groups[_next_group_id] = [inviter]
		_group_of[inviter] = _next_group_id
		_next_group_id += 1
	var group_id: int = _group_of[inviter]
	(_groups[group_id] as Array).append(player_id)
	_group_of[player_id] = group_id
	for member: int in members_of(player_id):
		if member != player_id:
			_server._notify(member, TranslationServer.translate("%s ist jetzt in deiner Gruppe.") % _server.display_name_of(player_id))
	_changed(members_of(player_id))
	return RequestResult.success()


func request_leave(player_id: int) -> RequestResult:
	if not is_grouped(player_id):
		return RequestResult.failure(TranslationServer.translate("Du bist in keiner Gruppe."))
	_leave(player_id)
	return RequestResult.success()


## Spieler ist gegangen: aus der Gruppe nehmen, Einladungen löschen.
func forget(player_id: int) -> void:
	if is_grouped(player_id):
		_leave(player_id)
	_invites.erase(player_id)
	for invitee: int in _invites.keys():
		if _invites[invitee] == player_id:
			_invites.erase(invitee)
			_changed([invitee])


## Teamwork-Bonus (z. B. 0.15) nach Anzahl anwesender Gruppenmitglieder (mit dem Spieler selbst).
func teamwork_bonus(player_id: int) -> float:
	var present: int = nearby_members(player_id).size() + 1
	var table: Array[float] = config().teamwork_bonus
	return table[mini(present, table.size()) - 1] if not table.is_empty() else 0.0


func _leave(player_id: int) -> void:
	var group_id: int = _group_of[player_id]
	var members: Array = _groups[group_id]
	members.erase(player_id)
	_group_of.erase(player_id)
	var informed: Array[int] = [player_id]
	for member: int in members:
		informed.append(member)
		_server._notify(member, TranslationServer.translate("%s hat die Gruppe verlassen.") % _server.display_name_of(player_id))
	if members.size() <= 1:  # allein ist keine Gruppe
		for member: int in members:
			_group_of.erase(member)
		_groups.erase(group_id)
	_changed(informed)


func _changed(player_ids: Array[int]) -> void:
	changed.emit(player_ids)
