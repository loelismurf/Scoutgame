# Eine Rolle in einer Spielerabteilung (Konzept 5.5). Dateien: data/guilds/roles/*.tres.
# Rollen geben Werkzeuge für Aufgaben, keine spielerischen Vorteile.
class_name RoleData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Reihenfolge in Listen (Abteilungsleitung zuerst).
@export var order: int = 0
## Leitungsrolle? (zählt für Wahlen und die Regeln bei inaktiver Leitung)
@export var is_leader: bool = false
@export var can_accept_members: bool = false
@export var can_remove_members: bool = false
@export var can_assign_roles: bool = false
@export var can_choose_plot: bool = false
@export var can_edit_settings: bool = false
@export var can_lead_camp: bool = false
@export var can_build: bool = true
## Abteilungsbauten abreissen (später mit zweiter Zustimmung, Vier-Augen-Prinzip)
@export var can_dismantle: bool = false
## Materiallager ohne Tageslimit
@export var unlimited_withdraw: bool = false
## Kleingruppe gründen und die eigene leiten
@export var can_lead_subgroup: bool = false
## Alle Kleingruppen verwalten (Ziel, Tag, auflösen)
@export var can_manage_subgroups: bool = false
## Termine direkt eintragen und Vorschläge annehmen (alle anderen schlagen vor)
@export var can_add_events: bool = false
## Material aus der Abteilungskasse kaufen (mit zweiter Zustimmung, ausser im eigenen Budget)
@export var can_spend: bool = false
## Vorschlagen, ein Mitglied zu entfernen (die Abteilungsleitung entscheidet)
@export var can_propose_removal: bool = false
## Batzen pro Woche, die diese Rolle ohne zweite Zustimmung ausgeben darf
@export var weekly_budget: int = 0
