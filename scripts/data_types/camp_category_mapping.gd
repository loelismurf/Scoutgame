# Zuordnung eCamp-Kategorie → Aktivitätstyp (Architektur eCamp-Integration, Abschnitt 4).
# Datei: data/camps/category_mapping.tres. Gilt, wenn eine Aktivität keinen eigenen «activityType» nennt.
class_name CampCategoryMapping
extends Resource

## Kategorie-Kürzel (LS, LA, LP, ES …) → Aktivitätstyp-ID.
@export var types: Dictionary[String, String] = {}
## Typ für Kategorien, die oben fehlen (z. B. ein in eCamp neu angelegtes Kürzel) – so bleibt jedes
## eCamp-Lager spielbar.
@export var fallback_type: String = "gelaendespiel"
## Kategorie-Kürzel → Farbe im Lagerkalender und in eCamp (wie die eCamp-Standardkategorien).
@export var colors: Dictionary[String, Color] = {}


func type_for(category_short: String) -> String:
	return types.get(category_short, fallback_type)


func color_for(category_short: String) -> Color:
	return colors.get(category_short, Color(0.73, 0.73, 0.73))
