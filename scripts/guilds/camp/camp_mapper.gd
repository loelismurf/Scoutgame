# Umwandlung eCamp ↔ Spiel (Architektur eCamp-Integration, Abschnitt 4). Nur reine Funktionen ohne
# Netzwerk – dadurch ohne laufendes eCamp testbar (tests/unit/test_camp_mapper.gd).
#
#   eCamp → Spiel:  snapshot_to_template()  Lager aus der Brücke (GET /camps/<id>/snapshot) → Lagervorlage
#   Spiel → eCamp:  camp_payload(), category_payload(), activity_payload() …  Bausteine für die eCamp-API
#
# Ändert sich die eCamp-API, wird nur hier und in ecamp_client.gd angepasst (Regel 2 der Architektur).
#
# Wie Zeiten umgerechnet werden:
#   eCamp speichert einen Programmblock als Minuten ab Beginn des Lagerabschnitts (startOffset).
#   Spiel: Lagertag = ganze Tage + 1 (über alle Abschnitte gezählt), Block = der Tagesblock aus
#   camp_rules.slot_hours, der zu dieser Uhrzeit schon begonnen hat (Morgen / Nachmittag / Abend).
class_name CampMapper
extends RefCounted

const MINUTES_PER_DAY: int = 1440
## Feldlängen in eCamp (Assert\Length im eCamp-Code).
const MAX_CAMP_TITLE: int = 32
const MAX_MOTTO: int = 128
const MAX_ACTIVITY_TITLE: int = 32
const MAX_LOCATION: int = 64
const MAX_CATEGORY_SHORT: int = 16
const MAX_CATEGORY_NAME: int = 32
const MAX_ARTICLE: int = 64
const MAX_UNIT: int = 32


# --------------------------------------------------------------------------------------------
# eCamp → Spiel
# --------------------------------------------------------------------------------------------

## Ein ganzes eCamp-Lager (Antwort der Brücke) als Lagervorlage im JSON-Format von CampTemplate.
## Aktivitäten ohne Programmblock bleiben wählbar; pro Block und pro Aktivität zählt der erste Eintrag.
static func snapshot_to_template(snapshot: Dictionary, rules: CampRules, config: EcampConfig) -> Dictionary:
	var camp: Dictionary = snapshot.get("camp", {})
	var camp_id: String = String(camp.get("id", ""))
	# Abschnitte hintereinander: Abschnitt-ID → Lagertag, an dem er beginnt (0-basiert).
	var period_first_day: Dictionary = {}
	var periods: Array = []
	var total_days: int = 0
	for period: Dictionary in snapshot.get("periods", []):
		var period_days: int = days_between(String(period.get("start", "")), String(period.get("end", "")))
		period_first_day[String(period.get("id", ""))] = total_days
		periods.append({"description": String(period.get("description", "")), "days": period_days})
		total_days += period_days
	var short_of_category: Dictionary = {}
	var categories: Array = []
	for category: Dictionary in snapshot.get("categories", []):
		short_of_category[String(category.get("id", ""))] = String(category.get("short", ""))
		categories.append({"short": String(category.get("short", "")), "name": String(category.get("name", ""))})
	var activities: Array = []
	var known_activities: Dictionary = {}
	for activity: Dictionary in snapshot.get("activities", []):
		var category_id: String = String(activity.get("category", ""))
		if not short_of_category.has(category_id):
			continue
		known_activities[String(activity.get("id", ""))] = true
		activities.append({"id": String(activity.get("id", "")), "title": String(activity.get("title", "")),
			"category": short_of_category[category_id]})
	var entries: Array = []
	var used_blocks: Dictionary = {}
	var used_activities: Dictionary = {}
	for entry: Dictionary in snapshot.get("scheduleEntries", []):
		var activity_id: String = String(entry.get("activity", ""))
		var period_id: String = String(entry.get("period", ""))
		if not known_activities.has(activity_id) or not period_first_day.has(period_id) \
				or used_activities.has(activity_id):
			continue
		var offset: int = int(entry.get("startOffset", 0))
		var day: int = int(period_first_day[period_id]) + floori(offset / float(MINUTES_PER_DAY)) + 1
		var slot: int = slot_for_minutes(offset % MINUTES_PER_DAY, rules)
		var block_key: String = "%d/%d" % [day, slot]
		if day < 1 or day > total_days or used_blocks.has(block_key):
			continue
		used_blocks[block_key] = true
		used_activities[activity_id] = true
		entries.append({"activity": activity_id, "day": day, "slot": slot})
	var items: Array = []
	for item: Dictionary in snapshot.get("materialItems", []):
		var activity_id: String = String(item.get("activity", "")) if item.get("activity") != null else ""
		items.append({"activity": activity_id, "article": String(item.get("article", "")),
			"quantity": maxi(ceili(float(item.get("quantity", 1) if item.get("quantity") != null else 1)), 1),
			"gameItemId": item_for_article(String(item.get("article", "")))})
	var location: String = String(camp.get("addressName", ""))
	return {"id": template_id_for(camp_id), "title": String(camp.get("title", "")),
		"motto": String(camp.get("motto", "")), "location": location if not location.is_empty() else config.default_location,
		"source": CampTemplate.SOURCE_ECAMP, "ecampCampId": camp_id, "periods": periods, "categories": categories,
		"activities": activities, "scheduleEntries": entries, "materialItems": items}


## Vorlagen-ID eines eCamp-Lagers im Spiel.
static func template_id_for(camp_id: String) -> String:
	return "ecamp_" + camp_id


## Tagesblock zu einer Uhrzeit (Minuten seit Mitternacht): der letzte Block, der schon begonnen hat.
static func slot_for_minutes(minutes: int, rules: CampRules) -> int:
	var slot: int = 0
	for index: int in rules.slot_hours.size():
		if minutes >= roundi(rules.slot_hours[index] * 60.0):
			slot = index
	return slot


## Anzahl Lagertage zwischen zwei Daten «JJJJ-MM-TT» (beide mitgezählt), mindestens 1.
static func days_between(start: String, end: String) -> int:
	if start.is_empty() or end.is_empty():
		return 1
	var seconds: int = Time.get_unix_time_from_datetime_string(end) - Time.get_unix_time_from_datetime_string(start)
	return maxi(floori(seconds / 86400.0) + 1, 1)


## Spiel-Gegenstand zu einem Materialartikel (Freitext in eCamp): Name oder ID, Gross-/Kleinschreibung egal.
## Leer, wenn es den Gegenstand im Spiel nicht gibt (dann zählt der Artikel nicht für die Materialliste).
static func item_for_article(article: String) -> String:
	var wanted: String = article.strip_edges().to_lower()
	if wanted.is_empty():
		return ""
	for item: ItemData in GameData.get_all_items():
		if item.id == wanted or item.display_name.to_lower() == wanted:
			return item.id
	return ""


# --------------------------------------------------------------------------------------------
# Spiel → eCamp (Inhalte für die eCamp-API)
# --------------------------------------------------------------------------------------------

## POST /camps: Lager mit einem Abschnitt über alle Lagertage.
static func camp_payload(title: String, motto: String, location: String, days: int, config: EcampConfig) -> Dictionary:
	return {"title": shorten(title, MAX_CAMP_TITLE), "shortTitle": shorten(title, MAX_CAMP_TITLE),
		"motto": shorten(motto, MAX_MOTTO), "addressName": shorten(location, MAX_LOCATION),
		"periods": [{"description": "Lager", "start": config.period_start_date,
			"end": date_after(config.period_start_date, maxi(days, 1) - 1)}]}


## POST /categories (Zahlen-Nummerierung wie die eCamp-Standardkategorien).
static func category_payload(camp_iri: String, short: String, name: String, color: Color) -> Dictionary:
	return {"camp": camp_iri, "short": shorten(short, MAX_CATEGORY_SHORT), "name": shorten(name, MAX_CATEGORY_NAME),
		"color": "#" + color.to_html(false).to_upper(), "numberingStyle": "1"}


## POST /activities mit einem Programmblock am Lagertag «day» im Tagesblock «slot».
static func activity_payload(title: String, location: String, category_iri: String, period_iri: String,
		day: int, slot: int, rules: CampRules, config: EcampConfig) -> Dictionary:
	var start_hour: float = rules.slot_hours[clampi(slot, 0, rules.slot_hours.size() - 1)]
	return {"title": shorten(title, MAX_ACTIVITY_TITLE), "location": shorten(location, MAX_LOCATION),
		"category": category_iri, "scheduleEntries": [{"period": period_iri,
			"start": iso_time(config.period_start_date, day, start_hour),
			"end": iso_time(config.period_start_date, day, start_hour + config.block_duration_hours)}]}


## POST /content_node/material_nodes: Materialbaustein im Inhalt einer Aktivität.
static func material_node_payload(root_content_node_iri: String, content_type_iri: String) -> Dictionary:
	return {"parent": root_content_node_iri, "slot": "1", "position": 0, "contentType": content_type_iri}


## POST /material_items: ein Artikel (Spiel-Gegenstand) im Materialbaustein einer Aktivität.
static func material_item_payload(item_id: String, quantity: int, material_list_iri: String,
		material_node_iri: String, config: EcampConfig) -> Dictionary:
	var item: ItemData = GameData.get_item(item_id)
	var article: String = item.display_name if item != null else item_id
	return {"article": shorten(article, MAX_ARTICLE), "quantity": quantity, "unit": shorten(config.material_unit, MAX_UNIT),
		"materialList": material_list_iri, "materialNode": material_node_iri}


## Zeitpunkt im ISO-Format (UTC): Lagertag 1 = start_date, Stunde mit Nachkommastellen (14.5 = 14:30).
static func iso_time(start_date: String, day: int, hour: float) -> String:
	var seconds: int = Time.get_unix_time_from_datetime_string(start_date) + (day - 1) * 86400 + roundi(hour * 3600.0)
	return Time.get_datetime_string_from_unix_time(seconds) + "+00:00"


static func date_after(start_date: String, add_days: int) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(start_date) + add_days * 86400)


## Text auf eine Höchstlänge kürzen (mit «…» am Ende).
static func shorten(text: String, max_length: int) -> String:
	var clean: String = text.strip_edges()
	return clean if clean.length() <= max_length else clean.substr(0, max_length - 1) + "…"
