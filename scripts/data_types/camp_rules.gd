# Regeln für Lager (Lager-Durchstich, Konzept 10.8). Datei: data/camps/camp_rules.tres.
class_name CampRules
extends Resource

## Namen der Programmblöcke eines Lagertags (Reihenfolge = Tageszeit).
@export var slot_names: Array[String] = ["Morgen", "Nachmittag", "Abend"]
## Spielstunde, zu der ein Block beginnt (gleich viele wie slot_names).
@export var slot_hours: Array[float] = [9.0, 14.0, 19.0]
## Mindestens so viele Blöcke im Programm …
@export var min_blocks: int = 3
## … verteilt auf mindestens so viele Lagertage.
@export var min_days_used: int = 2
## Gegenstände dieser Kategorien werden beim Lagerstart in die Lagerküche gebracht (verbraucht).
@export var consumed_categories: Array[String] = ["food"]
## Belohnung beim Lagerabschluss.
@export var completion_xp: int = 150
@export var completion_batzen: int = 30
@export var completion_skills: Array[String] = ["team", "organisation"]
## Quest für den Abbau am Schluss.
@export var teardown_quest: String = "camp_abbau"
## Aufgabe, mit der ein Lager beginnt: einen Platz suchen.
@export var site_quest: String = "camp_platz"
## Bauplan des Lagerplatzes.
@export var site_building: String = "lagerplatz"
## So weit weg darf man den Lagerplatz setzen, und so uneben darf er sein (Höhenunterschied auf der ganzen Fläche).
@export var stake_reach: float = 25.0
@export var max_height_difference: float = 3.0
## So weit um die Mitte des Lagerplatzes stehen eigene Lagerbauten.
@export var build_reach: float = 40.0
## So viele Lagerbauten darf ein Lager haben.
@export var max_builds: int = 14
## --- Die Taufe am letzten Abend (E-144) ---
## Diese Aufgabe kommt nach dem letzten Programmpunkt, wenn jemand noch keinen Pfadinamen hat.
@export var baptism_quest: String = "camp_taufe"
## Bauplan des Taufplatzes für Lager mit der Falkennest (offene Lager: CampHostData.baptism_building).
@export var baptism_building: String = "taufplatz"
## So weit vom Lager entfernt liegt er. Zu diesem Abstand passen die Fackeln in den Szenen (make_story_places.py).
@export var baptism_distance: float = 45.0

## Bei wem das Lagermaterial wartet, das nach dem Abbau nicht in den Rucksack passt.
@export var depot_npc: String = "npc_luca"
## Wer von der NPC-Abteilung Falkennest im Lager dabei ist (für die Lagerchronik).
@export var npc_participants: Array[String] = ["Luca", "Ayla", "Eule"]

## --- Ämtli (Block E) ---
## So viele Ämtli darf eine Person höchstens haben.
@export var max_duties_per_person: int = 2
## So viele Ämtli muss man selbst übernehmen (Lagerleitung heisst mit anpacken).
@export var min_own_duties: int = 1

## --- Lagerbudget (Block E, in Batzen) ---
## Lagerbeitrag pro Person: kleinster, grösster Wert, Schrittweite, Startwert.
@export var contribution_min: int = 0
@export var contribution_max: int = 30
@export var contribution_step: int = 5
@export var contribution_default: int = 10
## Zustupf vom Dorf (fixe Einnahme).
@export var village_subsidy: int = 20
## Platzmiete pro Lagertag.
@export var rent_per_day: int = 10
## Bastel- und Spielmaterial pro geplantem Programmblock.
@export var program_cost_per_block: int = 2
## Faires Budget: Überschuss höchstens so gross → Bonus beim Lagerabschluss.
@export var fair_surplus_max: int = 15
@export var fair_budget_xp: int = 20
@export var fair_budget_skills: Array[String] = ["organisation"]
