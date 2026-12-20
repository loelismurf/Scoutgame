# Aktivitätstyp im Lager: Was aus einem Programmblock als Mission wird (Konzept 5, Lagerdurchführung).
# Dateien: data/camps/activity_types/*.tres. Ein Block der Lagervorlage (eCamp-Aktivität) nennt seinen
# Typ («activityType») oder bekommt ihn über die Kategorie (data/camps/category_mapping.tres).
class_name CampActivityType
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Die Ziele der Mission (wie bei einer Quest).
@export var objectives: Array[QuestObjective] = []
@export var reward_xp: int = 50
@export var reward_skills: Array[String] = []
