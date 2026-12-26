# Gemeinsames Ziel einer Kleingruppe (Konzept 5.4). Dateien: data/guilds/goals/*.tres.
# Gezählt wird, was die Mitglieder der Kleingruppe tun, solange das Ziel läuft. Kein Zeitlimit.
class_name SubgroupGoal
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Zähler aus dem Fortschritt der Spielfiguren, z. B. «good_deeds» oder «walked_m» (Server.count_stats).
@export var stat: String = ""
@export var amount: int = 0
## Batzen für die Abteilungskasse, wenn das Ziel erreicht ist.
@export var cash_reward: int = 0
