# Rechteprüfung – die EINE Stelle, die entscheidet, wer ein gespeichertes Objekt ändern darf
# (Persistenzmodell, Abschnitt 3). Jede Server-Anfrage, die fremde Objekte betrifft, fragt hier.
#
# Besitzer (Feld «owner» jedes Objekts):
#   player:<Spieler-ID>     – der Besitzer; andere nur nach Freigabe (Feld «access»)
#   department:<Abteilung>  – nach Rollenrechten der Abteilung (kommt mit dem Vereinssystem, Block D)
#   world                   – nur der Server selbst (Gemeinschaftsprojekte, Story)
#
# Freigabe (Feld «access»): «owner» = nur der Besitzer (Standard) · «all» = alle Spieler.
# Gruppe und Abteilung als Freigabe folgen mit dem Vereinssystem.
class_name Permissions
extends RefCounted

const OWNER_PLAYER_PREFIX: String = "player:"
const OWNER_DEPARTMENT_PREFIX: String = "department:"
const OWNER_WORLD: String = "world"

const ACCESS_OWNER: String = "owner"
const ACCESS_ALL: String = "all"


## Besitzer-Text für einen Spieler (so steht er im Spielstand).
static func player_owner(account_id: String) -> String:
	return OWNER_PLAYER_PREFIX + account_id


## Darf der Spieler mit dieser Spieler-ID das Objekt ändern (z. B. abbauen)?
static func can_modify(owner_text: String, access: String, account_id: String) -> bool:
	if account_id.is_empty():
		return false
	if owner_text.begins_with(OWNER_PLAYER_PREFIX):
		return owner_text == player_owner(account_id) or access == ACCESS_ALL
	if owner_text.begins_with(OWNER_DEPARTMENT_PREFIX):
		return false  # Rollenrechte der Abteilung: Block D (Vereinssystem 5.5)
	return false  # «world» und Unbekanntes: nur der Server selbst


## Kurzer Grund für eine Absage, verständlich für die Spielerin oder den Spieler.
static func explain_denial(owner_text: String) -> String:
	if owner_text.begins_with(OWNER_PLAYER_PREFIX):
		return "Das gehört jemand anderem."
	if owner_text.begins_with(OWNER_DEPARTMENT_PREFIX):
		return "Das gehört einer Abteilung."
	return "Das gehört allen – das kann man nicht abbauen."
