# Regeln für gemeinsame Bauprojekte (Konzept 6.6 und Balancing: Belohnung nach eigenem Beitrag).
# Datei: data/balancing/projects.tres.
class_name ProjectConfig
extends Resource

## Beitragspunkte pro gebrachtem Gegenstand.
@export var points_per_item: int = 1
## Beitragspunkte pro Arbeitsschritt.
@export var points_per_work: int = 3
## Baukunst-XP pro Beitragspunkt (bei Fertigstellung).
@export var xp_per_point: int = 2
## Fertigstellungs-Bonus für alle mit mindestens min_share Anteil – gleich gross für alle.
@export var completion_bonus_xp: int = 60
@export_range(0.0, 1.0) var min_share: float = 0.05
## Fähigkeit, die die XP bekommt.
@export var skill_id: String = "baukunst"
## Energie-Tätigkeit für einen Arbeitsschritt (data/needs → activity_costs).
@export var work_activity: String = "build_work"
