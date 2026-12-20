# Zuordnung eCamp-Kategorie → Aktivitätstyp (Architektur eCamp-Integration, Abschnitt 4).
# Datei: data/camps/category_mapping.tres. Gilt, wenn eine Aktivität keinen eigenen «activityType» nennt.
class_name CampCategoryMapping
extends Resource

## Kategorie-Kürzel (LS, LA, LP, ES …) → Aktivitätstyp-ID.
@export var types: Dictionary[String, String] = {}
