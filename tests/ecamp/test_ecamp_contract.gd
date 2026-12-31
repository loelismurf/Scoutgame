# API-Vertragstests (Block E): Funktionieren die Brücke und die eCamp-Endpunkte noch so, wie
# ecamp_client.gd und camp_mapper.gd es erwarten? Läuft gegen die echten Docker-Dienste.
#
# Nicht im normalen Testlauf (tests/unit, tests/integration), weil Docker nötig ist. Starten:
#   1. Dienste hochfahren:  docker compose -f server/docker-compose.yml -p scoutgame up -d
#   2. Tests:               Godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/ecamp/
# Eine andere Brücke prüfen: vorher SCOUTGAME_BRIDGE_URL und SCOUTGAME_BRIDGE_KEY setzen.
# Laufen die Dienste nicht, werden die Tests als «ausstehend» (pending) gemeldet, nicht als Fehler.
extends GutTest

const TEMPLATE_ID: String = "wochenendlager_falkennest"

var _link: EcampLink
var _ready_to_test: bool = false
# Zufälliges Testkonto pro Lauf: Tests stören sich nicht gegenseitig und keine echten Daten.
var _account_key: String = "vertragstest-%d" % randi()
var _camp_id: String = ""
var _bridge_url: String = OS.get_environment(EcampLink.BRIDGE_URL_VARIABLE)
var _bridge_key: String = OS.get_environment(EcampLink.BRIDGE_KEY_VARIABLE)


func before_all() -> void:
	_link = Server.ecamp
	if _bridge_url.is_empty():
		var env_path: String = _link.stack.stack_dir().path_join(EcampStack.ENV_FILE)
		if not FileAccess.file_exists(env_path):
			return
		var env: Dictionary = EcampStack.parse_env(FileAccess.get_file_as_string(env_path))
		_bridge_url = "http://%s:%s" % [_link.config.bridge_host, env.get("BRIDGE_PORT", "3180")]
		_bridge_key = env.get("BRIDGE_KEY", "")
	_link.client.setup(_bridge_url, _bridge_key, _link.config)
	_ready_to_test = await _link.client.health()
	if _ready_to_test:
		_link.status = EcampLink.Status.READY


func after_all() -> void:
	_link.status = EcampLink.Status.OFF


func _skip() -> bool:
	if not _ready_to_test:
		pending("Docker-Dienste laufen nicht (server/docker-compose.yml) – Vertragstest übersprungen.")
	return not _ready_to_test


func test_1_bridge_needs_key() -> void:
	if _skip():
		return
	var stranger := EcampClient.new()
	add_child(stranger)
	stranger.setup(_bridge_url, "falscher-schluessel", _link.config)
	var result: Dictionary = await stranger.call_bridge(HTTPClient.METHOD_GET, "/health")
	assert_eq(result["status"], 401, "ohne richtigen Schlüssel kein Zugang")
	var direct: Dictionary = await stranger.call_bridge(HTTPClient.METHOD_GET, "/api/camps")
	assert_eq(direct["status"], 401, "auch nicht zu eCamp durchgereicht")
	stranger.queue_free()


func test_2_pseudonymous_account() -> void:
	if _skip():
		return
	var account: Dictionary = await _link.client.account(_account_key, "Vertragstest")
	assert_false(account.is_empty(), "Konto angelegt und angemeldet")
	assert_true(String(account.get("user", "")).begins_with("/users/"), "Benutzer-IRI")
	assert_false(String(account.get("token", "")).is_empty(), "Anmeldung (JWT)")
	var me: Dictionary = await _link.client.api(HTTPClient.METHOD_GET, account["user"], null, account["token"])
	assert_true(me["ok"], "GET /users/<id> mit Bearer-Token")
	assert_eq(me["data"].get("displayName", ""), "Vertragstest", "Anzeigename ist der Spielname, keine echte Person")
	var again: Dictionary = await _link.client.account(_account_key, "Vertragstest")
	assert_eq(again["token"], account["token"], "Anmeldung wird wiederverwendet")


func test_3_write_plan_and_read_it_back() -> void:
	if _skip():
		return
	var template: CampTemplate = GameData.get_camp_template(TEMPLATE_ID)
	var plan: Dictionary = _link.build_plan(template, template.suggested_program)
	var account: Dictionary = await _link.client.account(_account_key, "Vertragstest")
	var result: Dictionary = await _link.client.write_camp(account["token"], plan, GameData.camp_rules)
	assert_true(result["ok"], "Lager in eCamp geschrieben: %s" % result.get("error", ""))
	_camp_id = result["camp_id"]
	var snapshot: Dictionary = await _link.client.snapshot(_camp_id)
	for key: String in ["camp", "periods", "categories", "activities", "scheduleEntries", "materialItems"]:
		assert_true(snapshot.has(key), "Snapshot hat «%s»" % key)
	assert_eq((snapshot["activities"] as Array).size(), template.suggested_program.size())
	# Rückweg: dieselben Tage, Blöcke und dasselbe Material wie geplant.
	var back: CampTemplate = CampTemplate.from_dict(
		CampMapper.snapshot_to_template(snapshot, GameData.camp_rules, _link.config), GameData.camp_mapping)
	assert_eq(back.days, template.days)
	var planned: Array = template.suggested_program.map(func(b: Dictionary) -> String: return "%d/%d" % [b["day"], b["slot"]])
	var read: Array = back.suggested_program.map(func(b: Dictionary) -> String: return "%d/%d" % [b["day"], b["slot"]])
	planned.sort()
	read.sort()
	assert_eq(read, planned, "Programmblöcke an denselben Stellen")
	assert_eq(back.material_for(back.suggested_program), template.material_for(template.suggested_program),
		"Material kommt als Spiel-Gegenstände zurück")


func test_4_camp_list_and_update_in_place() -> void:
	if _skip() or _camp_id.is_empty():
		return
	var account: Dictionary = await _link.client.account(_account_key, "Vertragstest")
	var camps: Array = await _link.client.list_camps(account["user"])
	assert_true(camps.any(func(c: Dictionary) -> bool: return c.get("id") == _camp_id), "Lager in der Liste des Kontos")
	var template: CampTemplate = GameData.get_camp_template(TEMPLATE_ID)
	var shorter: Array[Dictionary] = template.suggested_program.slice(0, 3)
	var existing: Dictionary = await _link.client.snapshot(_camp_id)
	var result: Dictionary = await _link.client.write_camp(account["token"], _link.build_plan(template, shorter),
		GameData.camp_rules, existing)
	assert_true(result["ok"], result.get("error", ""))
	assert_eq(result["camp_id"], _camp_id, "dasselbe Lager aktualisiert, kein zweites")
	var snapshot: Dictionary = await _link.client.snapshot(_camp_id)
	assert_eq((snapshot["activities"] as Array).size(), 3, "alte Blöcke ersetzt")


func test_5_player_flow_through_link() -> void:
	if _skip():
		return
	# Ein Spieler plant, speichert im Lagerplaner und sieht das Lager danach als Angebot an der Tafel.
	var player_id: int = 4242
	Server.register_player(player_id, null)
	var state: PlayerState = Server.get_state(player_id)
	state.account_id = _account_key + "-spieler"
	var template: CampTemplate = GameData.get_camp_template(TEMPLATE_ID)
	state.camp.start_planning(template)
	state.camp.set_program(template.suggested_program)
	await _link.save_plan(player_id)
	assert_false(state.camp.ecamp_camp_id.is_empty(), "Planung im Lagerplaner gespeichert")
	await _link.refresh_offers(player_id)
	assert_true(state.camp.ecamp_online)
	assert_eq(state.camp.ecamp_offers.size(), 1, "eigenes eCamp-Lager wird angeboten")
	var offer_id: String = CampMapper.template_id_for(state.camp.ecamp_camp_id)
	assert_true(state.camp.has_offer(offer_id))
	assert_not_null(GameData.get_camp_template(offer_id), "als Vorlage spielbar")
	Server.remove_player(player_id)
