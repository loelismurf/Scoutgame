# Eine Quest (Aufgabe). Dateien in data/quests/<kategorie>/. Siehe Konzept Kapitel 6.
#
# Die Ziele werden der Reihe nach erledigt: erst Ziel 1, dann Ziel 2 usw.
# Neue Quests brauchen keinen Code, solange sie vorhandene Zieltypen benutzen
# (scripts/quests/objectives/). Regeln (geprüft durch tests/unit/test_game_data.gd):
# mindestens zwei verschiedene Zieltypen, höchstens ein Sammelziel.
class_name QuestData
extends Resource

## Eindeutiger Schlüssel, z. B. «side_feuerholz». Nie ändern.
@export var id: String = ""
@export var title: String = ""
## Kurzbeschreibung im Tagebuch.
@export_multiline var description: String = ""
## main, side, scout, daily, community, job, leader
@export_enum("main", "side", "scout", "daily", "community", "job", "leader") var category: String = "side"
## ID der Figur, die die Quest vergibt (NpcData.id).
@export var giver_npc_id: String = ""
## Was die Figur beim Anbieten sagt.
@export_multiline var offer_text: String = ""
## Was beim Abschluss angezeigt wird.
@export_multiline var completion_text: String = ""
## Diese Quests müssen vorher abgeschlossen sein (IDs).
@export var required_quests: Array[String] = []
## Die Ziele, der Reihe nach.
@export var objectives: Array[QuestObjective] = []
## Belohnung beim Abschluss.
@export var reward_items: Array[ItemAmount] = []
## Hauptgeschichte: beginnt von selbst, sobald die Vorbedingungen erfüllt sind (keine Figur nötig).
@export var auto_start: bool = false
## Wiederholbar (Jobs, gute Taten): taucht nach dem Abschluss wieder auf. Erfahrung nimmt bei häufiger
## Wiederholung in derselben Woche ab (Konzept 7.2, data/balancing/progression.tres).
@export var repeatable: bool = false
## Erfahrung beim Abschluss (zählt zum Pfadi-Rang und zu reward_skills, Konzept 8.2).
@export var reward_xp: int = 0
## 1–3 Fähigkeiten (SkillData.id), auf die sich die XP verteilen.
@export var reward_skills: Array[String] = []
## Batzen beim Abschluss (Konzept 8.6: Nebenquest kurz/mittel/gross = 10/20/35).
@export var reward_batzen: int = 0
## Gruppe (Konzept 6.2, Feld «group»): «solo» · «group_optional» (Gruppe möglich) · «group_needed»
## (zwei Personen nötig – solo mit NPC-Begleiter). Gruppenquests: Einzelaktionen zählen für alle in der
## Nähe, Teamwork-Bonus auf die XP (data/balancing/groups.tres).
@export_enum("solo", "group_optional", "group_needed") var group_mode: String = "solo"

## Vom Geschichtenweber erfunden (endlose Geschichte, Entdeckungsorte – scripts/story/endless/).
## Solche Quests stehen in keiner Datei; sie entstehen aus ihrer ID immer gleich neu.
var generated: bool = false

const GROUP_SOLO: String = "solo"
