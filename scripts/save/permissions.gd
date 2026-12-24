# Rechteprüfung – die EINE Stelle, die entscheidet, wer ein gespeichertes Objekt ändern darf
# (Persistenzmodell, Abschnitt 3). Jede Server-Anfrage, die fremde Objekte betrifft, fragt hier.
#
# Besitzer (Feld «owner» jedes Objekts):
#   player:<Spieler-ID>     – der Besitzer; andere nur nach Freigabe (Feld «access»)
#   department:<Abteilung>  – nach Rollenrechten der Abteilung (Vereinssystem 5.5, data/guilds/roles/)
#   camp:<Spieler-ID>       – das laufende Lager dieser Person (Lagerbauten auf einem Lagerfeld)
#   world                   – nur der Server selbst (Gemeinschaftsprojekte, Story)
#
# Freigabe (Feld «access»): «owner» = nur der Besitzer (Standard) · «department» = die Abteilung des
# Besitzers · «all» = alle Spieler. Die Freigabe gilt fürs Mithelfen (Bauprojekte), nicht fürs Abbauen.
class_name Permissions
extends RefCounted

const OWNER_PLAYER_PREFIX: String = "player:"
const OWNER_DEPARTMENT_PREFIX: String = "department:"
const OWNER_CAMP_PREFIX: String = "camp:"
const OWNER_WORLD: String = "world"

const ACCESS_OWNER: String = "owner"
const ACCESS_ALL: String = "all"
const ACCESS_DEPARTMENT: String = "department"


## Besitzer-Text für einen Spieler (so steht er im Spielstand).
static func player_owner(account_id: String) -> String:
	return OWNER_PLAYER_PREFIX + account_id


## Darf der Spieler mit dieser Spieler-ID das Objekt ändern (z. B. abbauen)?
static func can_modify(owner_text: String, account_id: String) -> bool:
	if account_id.is_empty():
		return false
	if owner_text.begins_with(OWNER_PLAYER_PREFIX):
		return owner_text == player_owner(account_id)
	if owner_text.begins_with(OWNER_CAMP_PREFIX):
		return owner_text == camp_owner(account_id)
	if owner_text.begins_with(OWNER_DEPARTMENT_PREFIX):
		# Abreissen nur mit diesem Rollenrecht (heute die Abteilungsleitung; Vier-Augen-Prinzip folgt).
		var role: RoleData = _role_in(owner_text, account_id)
		return role != null and role.can_dismantle
	return false  # «world» und Unbekanntes: nur der Server selbst


## Darf dieses Konto an einem Bauprojekt mithelfen (Material bringen, mitarbeiten)?
static func can_help(owner_text: String, access: String, account_id: String) -> bool:
	if account_id.is_empty():
		return false
	if access == ACCESS_ALL:
		return true
	if owner_text.begins_with(OWNER_DEPARTMENT_PREFIX):
		return _role_in(owner_text, account_id) != null  # alle Mitglieder der Abteilung
	if owner_text == player_owner(account_id):
		return true
	if access == ACCESS_DEPARTMENT and owner_text.begins_with(OWNER_PLAYER_PREFIX):
		var own: Department = Server.departments.of_account(account_id)
		return own != null and own.has_member(owner_text.trim_prefix(OWNER_PLAYER_PREFIX))
	return false


## Besitzer-Text für das Lager dieser Person.
static func camp_owner(account_id: String) -> String:
	return OWNER_CAMP_PREFIX + account_id


## Besitzer-Text für eine Abteilung.
static func department_owner(department_id: String) -> String:
	return OWNER_DEPARTMENT_PREFIX + department_id


# Rolle des Kontos in der besitzenden Abteilung (null = kein Mitglied).
static func _role_in(owner_text: String, account_id: String) -> RoleData:
	var department: Department = Server.departments.get_department(owner_text.trim_prefix(OWNER_DEPARTMENT_PREFIX))
	if department == null or not department.has_member(account_id):
		return null
	return GameData.get_role(department.role_of(account_id))


## Kurzer Grund für eine Absage, verständlich für die Spielerin oder den Spieler.
static func explain_denial(owner_text: String) -> String:
	if owner_text.begins_with(OWNER_PLAYER_PREFIX):
		return "Das gehört jemand anderem."
	if owner_text.begins_with(OWNER_DEPARTMENT_PREFIX):
		return "Das gehört einer Abteilung."
	if owner_text.begins_with(OWNER_CAMP_PREFIX):
		return "Das gehört zu einem anderen Lager."
	return "Das gehört allen – das kann man nicht abbauen."
