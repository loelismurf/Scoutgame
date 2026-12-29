# Eine Lagervorlage (Konzept 10.8): im Format eines eCamp-Exports (JSON).
# Herkunft:
#   «data»   – ausgeliefert unter data/camps/templates/ (offline spielbar)
#   «export» – selbst exportiert, liegt im Benutzerordner unter camp_templates/ (Block E)
#   «ecamp»  – vom Spielserver aus dem Lagerplaner (eCamp-Fork) gelesen, siehe camp_mapper.gd
# Für das Spiel sehen alle drei gleich aus – nur die Datenquelle wechselt (E-026).
#
# Felder (Auszug): id, title, motto, location, periods[{days}], categories[{short, name}],
# activities[{id, title, category, activityType?}], scheduleEntries[{activity, day, slot}] (Vorschlag),
# materialItems[{activity, article, quantity, gameItemId}], source, ecampCampId, host (offenes Lager eines Gastgebers, E-146).
class_name CampTemplate
extends RefCounted

const SOURCE_DATA: String = "data"
const SOURCE_EXPORT: String = "export"
const SOURCE_ECAMP: String = "ecamp"

var id: String = ""
var title: String = ""
var motto: String = ""
var location: String = ""
var days: int = 1
## Kategorie-Kürzel → Name
var categories: Dictionary = {}
## Aktivitäten in der Reihenfolge der Datei: {id, title, category, activity_type}
var activities: Array[Dictionary] = []
## Vorgeschlagenes Programm: {activity, day, slot}
var suggested_program: Array[Dictionary] = []
## Material: {activity, article, quantity, item_id}
var material_items: Array[Dictionary] = []
## Woher die Vorlage stammt (SOURCE_…).
var source: String = SOURCE_DATA
## Bei source = «ecamp»: ID des Lagers im Lagerplaner.
var ecamp_camp_id: String = ""
## Offenes Lager: der Gastgeber (CampHostData.id). Leer = ein Lager, das man selbst plant.
var host_id: String = ""


## Liest eine Vorlage aus einer JSON-Datei. Gibt null zurück (mit Fehlermeldung), wenn etwas fehlt.
static func load_from_file(path: String, mapping: CampCategoryMapping) -> CampTemplate:
	var text: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		push_error("CampTemplate: %s ist kein gültiges JSON." % path)
		return null
	return from_dict(data, mapping)


static func from_dict(data: Dictionary, mapping: CampCategoryMapping) -> CampTemplate:
	var template := CampTemplate.new()
	template.id = String(data.get("id", ""))
	template.title = String(data.get("title", ""))
	template.motto = String(data.get("motto", ""))
	template.location = String(data.get("location", ""))
	template.source = String(data.get("source", SOURCE_DATA))
	template.ecamp_camp_id = String(data.get("ecampCampId", ""))
	template.host_id = String(data.get("host", ""))
	var total_days: int = 0
	for period: Dictionary in data.get("periods", []):
		total_days += maxi(int(period.get("days", 1)), 1)
	template.days = maxi(total_days, 1)
	for category: Dictionary in data.get("categories", []):
		template.categories[String(category.get("short", ""))] = String(category.get("name", ""))
	for activity: Dictionary in data.get("activities", []):
		var category: String = String(activity.get("category", ""))
		var type_id: String = String(activity.get("activityType", mapping.type_for(category)))
		template.activities.append({"id": String(activity.get("id", "")), "title": String(activity.get("title", "")),
			"category": category, "activity_type": type_id})
	for entry: Dictionary in data.get("scheduleEntries", []):
		template.suggested_program.append({"activity": String(entry.get("activity", "")),
			"day": int(entry.get("day", 1)), "slot": int(entry.get("slot", 0))})
	for item: Dictionary in data.get("materialItems", []):
		template.material_items.append({"activity": String(item.get("activity", "")),
			"article": String(item.get("article", "")), "quantity": int(item.get("quantity", 1)),
			"item_id": String(item.get("gameItemId", ""))})
	return template


## Zurück ins JSON-Format (für Spielstand, Export und die Übertragung an Clients).
func to_dict() -> Dictionary:
	var category_list: Array = []
	for short: String in categories:
		category_list.append({"short": short, "name": categories[short]})
	var activity_list: Array = []
	for activity: Dictionary in activities:
		activity_list.append({"id": activity["id"], "title": activity["title"], "category": activity["category"],
			"activityType": activity["activity_type"]})
	var entries: Array = []
	for block: Dictionary in suggested_program:
		entries.append({"activity": block["activity"], "day": block["day"], "slot": block["slot"]})
	var items: Array = []
	for item: Dictionary in material_items:
		items.append({"activity": item["activity"], "article": item["article"], "quantity": item["quantity"],
			"gameItemId": item["item_id"]})
	return {"id": id, "title": title, "motto": motto, "location": location, "source": source,
		"ecampCampId": ecamp_camp_id, "host": host_id, "periods": [{"description": "Lager", "days": days}],
		"categories": category_list, "activities": activity_list, "scheduleEntries": entries, "materialItems": items}


func get_activity(activity_id: String) -> Dictionary:
	for activity: Dictionary in activities:
		if activity["id"] == activity_id:
			return activity
	return {}


## ID der Mission (Quest), die aus einer Aktivität wird.
func mission_id(activity_id: String) -> String:
	return "camp_%s_%s" % [id, activity_id]


## Material für ein Programm: Gegenstand-ID → Menge (Summe über alle geplanten Blöcke).
func material_for(program: Array) -> Dictionary:
	var needed: Dictionary = {}
	for block: Dictionary in program:
		for item: Dictionary in material_items:
			if item["activity"] == block["activity"] and not String(item["item_id"]).is_empty():
				needed[item["item_id"]] = int(needed.get(item["item_id"], 0)) + int(item["quantity"])
	return needed
