# Eine Lagervorlage (Konzept 10.8): im Format eines eCamp-Exports (JSON) unter data/camps/templates/.
# In Block E kommt dasselbe Format aus dem eCamp-Fork – dann wechselt nur die Datenquelle.
#
# Felder (Auszug): id, title, motto, location, periods[{days}], categories[{short, name}],
# activities[{id, title, category, activityType?}], scheduleEntries[{activity, day, slot}] (Vorschlag),
# materialItems[{activity, article, quantity, gameItemId}].
class_name CampTemplate
extends RefCounted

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
	for period: Dictionary in data.get("periods", []):
		template.days = maxi(template.days, int(period.get("days", 1)))
	for category: Dictionary in data.get("categories", []):
		template.categories[String(category.get("short", ""))] = String(category.get("name", ""))
	for activity: Dictionary in data.get("activities", []):
		var category: String = String(activity.get("category", ""))
		var type_id: String = String(activity.get("activityType", mapping.types.get(category, "")))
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
