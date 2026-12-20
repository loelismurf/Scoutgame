# Umwandlung eCamp ↔ Spiel (scripts/guilds/camp/camp_mapper.gd) – ohne laufendes eCamp.
# Das Gegenstück gegen das echte eCamp steht in tests/ecamp/test_ecamp_contract.gd.
extends GutTest

var _config: EcampConfig = load("res://data/balancing/ecamp.tres")


# Ein Lager, wie die Brücke es liefert (GET /camps/<id>/snapshot): 2 Abschnitte, 3 Lagertage.
func _snapshot() -> Dictionary:
	return {
		"camp": {"id": "aaaaaaaaaaaa", "title": "Pfingstlager", "motto": "Unter Piraten", "addressName": "",
			"isPrototype": false},
		"periods": [
			{"id": "p1", "start": "2027-06-05", "end": "2027-06-06"},
			{"id": "p2", "start": "2027-07-10", "end": "2027-07-10"},
		],
		"categories": [
			{"id": "k1", "short": "ES", "name": "Essen"},
			{"id": "k2", "short": "XY", "name": "Neu in eCamp"},
		],
		"activities": [
			{"id": "a1", "title": "Zmorge", "category": "k1"},
			{"id": "a2", "title": "Schatzsuche", "category": "k2"},
			{"id": "a3", "title": "Lagerfeuer", "category": "k2"},
			{"id": "a4", "title": "Ohne Kategorie", "category": "weg"},
		],
		"scheduleEntries": [
			{"activity": "a1", "period": "p1", "startOffset": 9 * 60},  # Tag 1, 09:00 → Morgen
			{"activity": "a1", "period": "p1", "startOffset": 1440 + 9 * 60},  # a1 schon geplant
			{"activity": "a2", "period": "p1", "startOffset": 1440 + 14 * 60 + 30},  # Tag 2, 14:30 → Nachmittag
			{"activity": "a3", "period": "p1", "startOffset": 1440 + 15 * 60},  # Block schon belegt
			{"activity": "a3", "period": "p2", "startOffset": 20 * 60},  # Tag 3, 20:00 → Abend
			{"activity": "a4", "period": "p1", "startOffset": 0},
		],
		"materialItems": [
			{"article": "Brot", "quantity": 1.5, "activity": "a1"},
			{"article": "seil", "quantity": null, "activity": "a2"},
			{"article": "Velo", "quantity": 1, "activity": null},
		],
	}


func test_snapshot_becomes_template() -> void:
	var data: Dictionary = CampMapper.snapshot_to_template(_snapshot(), GameData.camp_rules, _config)
	assert_eq(data["id"], "ecamp_aaaaaaaaaaaa")
	assert_eq(data["source"], CampTemplate.SOURCE_ECAMP)
	assert_eq(data["location"], _config.default_location, "ohne Ort: Lagerwiese")
	var template: CampTemplate = CampTemplate.from_dict(data, GameData.camp_mapping)
	assert_eq(template.days, 3, "2 + 1 Lagertage über beide Abschnitte")
	assert_eq(template.activities.size(), 3, "Aktivität ohne bekannte Kategorie fällt weg")
	assert_eq(template.get_activity("a1")["activity_type"], "kochen", "ES → Kochen")
	assert_eq(template.get_activity("a2")["activity_type"], GameData.camp_mapping.fallback_type,
		"unbekanntes Kürzel → Ersatztyp, damit das Lager spielbar bleibt")
	assert_eq(template.suggested_program, [
		{"activity": "a1", "day": 1, "slot": 0},
		{"activity": "a2", "day": 2, "slot": 1},
		{"activity": "a3", "day": 3, "slot": 2},
	] as Array[Dictionary])


func test_material_articles_become_items() -> void:
	var data: Dictionary = CampMapper.snapshot_to_template(_snapshot(), GameData.camp_rules, _config)
	var items: Array = data["materialItems"]
	assert_eq(items[0]["gameItemId"], "brot", "Name erkannt")
	assert_eq(items[0]["quantity"], 2, "1,5 wird aufgerundet")
	assert_eq(items[1]["gameItemId"], "seil", "ID erkannt, Gross-/Kleinschreibung egal")
	assert_eq(items[1]["quantity"], 1, "ohne Menge: 1")
	assert_eq(items[2]["gameItemId"], "", "Velo gibt es im Spiel nicht")
	var template: CampTemplate = CampTemplate.from_dict(data, GameData.camp_mapping)
	assert_eq(template.material_for(template.suggested_program), {"brot": 2, "seil": 1})


func test_times_and_slots() -> void:
	var rules: CampRules = GameData.camp_rules
	assert_eq(CampMapper.slot_for_minutes(0, rules), 0, "vor dem ersten Block: Morgen")
	assert_eq(CampMapper.slot_for_minutes(roundi(rules.slot_hours[1] * 60.0), rules), 1)
	assert_eq(CampMapper.slot_for_minutes(23 * 60, rules), rules.slot_hours.size() - 1)
	assert_eq(CampMapper.days_between("2027-06-05", "2027-06-09"), 5)
	assert_eq(CampMapper.iso_time("2027-06-05", 2, 14.5), "2027-06-06T14:30:00+00:00")
	assert_eq(CampMapper.date_after("2027-06-30", 2), "2027-07-02")


func test_payloads_respect_ecamp_limits() -> void:
	var camp: Dictionary = CampMapper.camp_payload("Ein sehr langer Lagertitel über 32 Zeichen", "Motto",
		"Lagerwiese", 3, _config)
	assert_eq((camp["title"] as String).length(), CampMapper.MAX_CAMP_TITLE)
	assert_eq(camp["periods"][0]["end"], CampMapper.date_after(_config.period_start_date, 2), "3 Lagertage")
	var category: Dictionary = CampMapper.category_payload("/camps/x", "ES", "Essen", Color(0.733, 0.733, 0.733))
	assert_eq(category["color"], "#BBBBBB")
	var activity: Dictionary = CampMapper.activity_payload("Geländespiel: Die Spur der Expedition", "Wiese",
		"/categories/k", "/periods/p", 2, 1, GameData.camp_rules, _config)
	assert_eq((activity["title"] as String).length(), CampMapper.MAX_ACTIVITY_TITLE)
	var entry: Dictionary = activity["scheduleEntries"][0]
	assert_eq(entry["start"], CampMapper.iso_time(_config.period_start_date, 2, GameData.camp_rules.slot_hours[1]))
	assert_eq(entry["end"], CampMapper.iso_time(_config.period_start_date, 2,
		GameData.camp_rules.slot_hours[1] + _config.block_duration_hours))
	var item: Dictionary = CampMapper.material_item_payload("brot", 2, "/material_lists/l", "/content_node/n", _config)
	assert_eq(item["article"], "Brot", "Artikel = Name des Gegenstands (so findet der Rückweg ihn wieder)")


func test_plan_contains_only_planned_blocks() -> void:
	var template: CampTemplate = GameData.get_camp_template("wochenendlager_falkennest")
	var program: Array[Dictionary] = [{"activity": "zmittag", "day": 1, "slot": 1},
		{"activity": "knotenkurs", "day": 2, "slot": 0}]
	var plan: Dictionary = Server.ecamp.build_plan(template, program)
	assert_eq((plan["blocks"] as Array).size(), 2)
	assert_eq((plan["categories"] as Array).size(), 2, "nur die gebrauchten Kategorien (ES, LS)")
	assert_eq(plan["blocks"][0]["material"], {"brot": 2, "apfel": 2})
	assert_eq(plan["days"], template.days)


func test_ecamp_camp_survives_saving_without_ecamp() -> void:
	var data: Dictionary = CampMapper.snapshot_to_template(_snapshot(), GameData.camp_rules, _config)
	var state := CampState.new()
	state.set_ecamp_view(true, [data] as Array[Dictionary])
	assert_true(state.has_offer("ecamp_aaaaaaaaaaaa"))
	var template: CampTemplate = GameData.get_camp_template("ecamp_aaaaaaaaaaaa")
	assert_not_null(template, "Angebot ist als Vorlage bekannt")
	state.start_planning(template)
	state.set_program(template.suggested_program)
	assert_false(state.template_data.is_empty(), "Kopie der Vorlage wird mitgespeichert")
	assert_not_null(GameData.get_quest(template.mission_id("a2")), "Missionen aus dem eCamp-Lager")
	var saved: Dictionary = state.to_dict()
	saved["ecamp"]["offers"] = []  # nach dem Neustart: Lagerplaner nicht erreichbar
	var restored := CampState.new()
	restored.load_from_dict(saved)
	assert_not_null(restored.template(), "Lager geht ohne eCamp weiter")
	assert_eq(restored.template().title, "Pfingstlager")
	assert_eq(restored.program.size(), 3)
