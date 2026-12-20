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
## Wer von der NPC-Abteilung Falkennest im Lager dabei ist (für die Lagerchronik).
@export var npc_participants: Array[String] = ["Luca", "Ayla", "Eule"]
