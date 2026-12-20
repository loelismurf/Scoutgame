# HTTP-Aufrufe an die Spiel-Brücke (server/camp-bridge/bridge.php) und über sie an die eCamp-API.
# Läuft NUR im Spielserver (Teil von EcampLink). Clients bekommen nie Adresse, Schlüssel oder Anmeldung.
#
# Alle Aufrufe sind asynchron: var result: Dictionary = await client.call_bridge(…)
# Ergebnis: {ok: bool, status: HTTP-Status, data: Dictionary (JSON-Antwort), error: Text für Meldungen}
#
# Wissen über die eCamp-API steht nur hier und in camp_mapper.gd (Architektur-Regel 2).
class_name EcampClient
extends Node

## So lange wartet eine Gesundheitsprüfung höchstens (Sekunden).
const HEALTH_TIMEOUT: float = 3.0

var _bridge_url: String = ""
var _bridge_key: String = ""
var _config: EcampConfig
# Spielkonto → {user, token, expires_at} (eCamp-Anmeldung, nur im Speicher des Servers)
var _accounts: Dictionary = {}
# Name des eCamp-Inhaltstyps → IRI (z. B. «Material» → /content_types/3ef17bd1df72)
var _content_types: Dictionary = {}


func setup(bridge_url: String, bridge_key: String, config: EcampConfig) -> void:
	_bridge_url = bridge_url.trim_suffix("/")
	_bridge_key = bridge_key
	_config = config
	_accounts.clear()
	_content_types.clear()


# --------------------------------------------------------------------------------------------
# Grundaufruf
# --------------------------------------------------------------------------------------------

## Eine Anfrage an die Brücke. Pfade unter «/api/…» reicht die Brücke an eCamp weiter.
## timeout: Sekunden (0 = aus den Einstellungen). quiet: Fehler nicht ins Protokoll schreiben.
func call_bridge(method: HTTPClient.Method, path: String, body: Variant = null, token: String = "",
		timeout: float = 0.0, quiet: bool = false) -> Dictionary:
	if _bridge_url.is_empty():
		return _result(false, 0, {}, "Lagerplaner nicht eingerichtet.")
	var http := HTTPRequest.new()
	http.timeout = timeout if timeout > 0.0 else (_config.request_timeout_seconds if _config != null else 20.0)
	add_child(http)
	var headers := PackedStringArray(["X-Scoutgame-Key: " + _bridge_key, "Accept: application/hal+json"])
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var payload: String = ""
	if body != null:
		headers.append("Content-Type: application/json")
		payload = JSON.stringify(body)
	var error: Error = http.request(_bridge_url + path, headers, method, payload)
	if error != OK:
		http.queue_free()
		return _result(false, 0, {}, "Anfrage nicht möglich (%s)." % error_string(error))
	var response: Array = await http.request_completed
	http.queue_free()
	var status: int = int(response[1])
	var text: String = (response[3] as PackedByteArray).get_string_from_utf8()
	var data: Variant = JSON.parse_string(text) if not text.is_empty() else {}
	if not data is Dictionary:
		data = {}
	var ok: bool = int(response[0]) == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300
	var message: String = ""
	if not ok:
		message = String(data.get("detail", data.get("error", "")))
		if int(response[0]) != HTTPRequest.RESULT_SUCCESS:
			message = "Lagerplaner antwortet nicht (HTTPRequest-Ergebnis %d)." % int(response[0])
		if not quiet:
			push_warning("EcampClient: %s %s → %d %s" % [_method_name(method), path, status, message])
	return _result(ok, status, data, message)


## Aufruf der eCamp-API (über die Brücke).
func api(method: HTTPClient.Method, path: String, body: Variant, token: String) -> Dictionary:
	return await call_bridge(method, "/api" + path, body, token)


# --------------------------------------------------------------------------------------------
# Brücke: Gesundheit, Konten, schneller Lesezugriff
# --------------------------------------------------------------------------------------------

## Antwortet die Brücke (und eCamp dahinter)? Kurze Wartezeit, keine Warnung – wird beim Start oft gefragt.
func health() -> bool:
	var result: Dictionary = await call_bridge(HTTPClient.METHOD_GET, "/health", null, "", HEALTH_TIMEOUT, true)
	return result["ok"] and bool(result["data"].get("ok", false))


## Pseudonymes eCamp-Konto zu einem Spielkonto: {user: "/users/<id>", token} oder {} bei Fehler.
## Die Anmeldung wird gemerkt und kurz vor Ablauf erneuert.
func account(account_key: String, display_name: String) -> Dictionary:
	var cached: Dictionary = _accounts.get(account_key, {})
	var margin: int = _config.token_refresh_margin_seconds if _config != null else 600
	if not cached.is_empty() and int(cached["expires_at"]) - margin > Time.get_unix_time_from_system():
		return cached
	var result: Dictionary = await call_bridge(HTTPClient.METHOD_POST, "/accounts/token",
		{"player": account_key, "name": display_name})
	if not result["ok"]:
		return {}
	var data: Dictionary = result["data"]
	var entry: Dictionary = {"user": String(data.get("user", "")), "token": String(data.get("token", "")),
		"expires_at": int(Time.get_unix_time_from_system()) + int(data.get("expires_in", 0))}
	_accounts[account_key] = entry
	return entry


## Lager, in denen ein eCamp-Konto mitplant: [{id, title, motto, updated}] (neueste zuerst).
func list_camps(user_iri: String) -> Array:
	var result: Dictionary = await call_bridge(HTTPClient.METHOD_GET, "/camps?user=" + user_iri.uri_encode())
	return result["data"].get("camps", []) if result["ok"] else []


## Ein ganzes Lager in einem Aufruf (schneller Zugang der Brücke) oder {} bei Fehler.
func snapshot(camp_id: String) -> Dictionary:
	var result: Dictionary = await call_bridge(HTTPClient.METHOD_GET, "/camps/%s/snapshot" % camp_id)
	return result["data"] if result["ok"] else {}


# --------------------------------------------------------------------------------------------
# eCamp-API: eine Spiel-Planung als eCamp-Lager schreiben
# --------------------------------------------------------------------------------------------

## Schreibt eine Planung (von EcampLink aus Lagervorlage + Programm gebaut) in eCamp.
## plan = {camp: camp_payload, days, categories: [{short, name, color}],
##         blocks: [{title, location, category, day, slot, material: {item_id: Menge}}]}
## existing = Snapshot eines früher gespeicherten Lagers derselben Vorlage: dann wird dieses Lager
## aktualisiert (alte Programmblöcke weg, neue rein) statt ein zweites anzulegen.
## Ergebnis: {ok, camp_id, error}
func write_camp(token: String, plan: Dictionary, rules: CampRules, existing: Dictionary = {}) -> Dictionary:
	var camp_iri: String = ""
	var period_iri: String = ""
	var category_iris: Dictionary = {}
	if not existing.is_empty():
		camp_iri = "/camps/" + String(existing["camp"]["id"])
		var periods: Array = existing.get("periods", [])
		if periods.is_empty() or CampMapper.days_between(String(periods[0]["start"]), String(periods[0]["end"])) < int(plan["days"]):
			existing = {}  # passt nicht mehr – neues Lager anlegen
		else:
			period_iri = "/periods/" + String(periods[0]["id"])
			for category: Dictionary in existing.get("categories", []):
				category_iris[String(category["short"])] = "/categories/" + String(category["id"])
			for activity: Dictionary in existing.get("activities", []):
				var removed: Dictionary = await api(HTTPClient.METHOD_DELETE, "/activities/" + String(activity["id"]), null, token)
				if not removed["ok"]:
					return _write_failed("Alten Programmblock löschen", removed)
	if existing.is_empty():
		var created: Dictionary = await api(HTTPClient.METHOD_POST, "/camps", plan["camp"], token)
		if not created["ok"]:
			return _write_failed("Lager anlegen", created)
		camp_iri = _self_link(created["data"])
		var periods: Dictionary = await api(HTTPClient.METHOD_GET, "/periods?camp=" + camp_iri.uri_encode(), null, token)
		var period_items: Array = periods["data"].get("_embedded", {}).get("items", []) if periods["ok"] else []
		if period_items.is_empty():
			return _write_failed("Lagerabschnitt lesen", periods)
		period_iri = _self_link(period_items[0])
	for category: Dictionary in plan["categories"]:
		if category_iris.has(category["short"]):
			continue
		var made: Dictionary = await api(HTTPClient.METHOD_POST, "/categories",
			CampMapper.category_payload(camp_iri, category["short"], category["name"], category["color"]), token)
		if not made["ok"]:
			return _write_failed("Kategorie anlegen", made)
		category_iris[category["short"]] = _self_link(made["data"])
	var material_list_iri: String = ""
	var material_type_iri: String = ""
	for block: Dictionary in plan["blocks"]:
		var activity: Dictionary = await api(HTTPClient.METHOD_POST, "/activities", CampMapper.activity_payload(
			block["title"], block["location"], category_iris.get(block["category"], ""), period_iri,
			block["day"], block["slot"], rules, _config), token)
		if not activity["ok"]:
			return _write_failed("Programmblock anlegen", activity)
		var material: Dictionary = block.get("material", {})
		if material.is_empty():
			continue
		if material_list_iri.is_empty():
			material_list_iri = await _first_material_list(camp_iri, token)
			material_type_iri = await _content_type_iri("Material", token)
			if material_list_iri.is_empty() or material_type_iri.is_empty():
				return {"ok": false, "camp_id": "", "error": "Materialliste in eCamp nicht gefunden."}
		var root_iri: String = String(activity["data"].get("_links", {}).get("rootContentNode", {}).get("href", ""))
		var node: Dictionary = await api(HTTPClient.METHOD_POST, "/content_node/material_nodes",
			CampMapper.material_node_payload(root_iri, material_type_iri), token)
		if not node["ok"]:
			return _write_failed("Materialbaustein anlegen", node)
		for item_id: String in material:
			var item: Dictionary = await api(HTTPClient.METHOD_POST, "/material_items", CampMapper.material_item_payload(
				item_id, int(material[item_id]), material_list_iri, _self_link(node["data"]), _config), token)
			if not item["ok"]:
				return _write_failed("Material eintragen", item)
	return {"ok": true, "camp_id": camp_iri.get_file(), "error": ""}


func _first_material_list(camp_iri: String, token: String) -> String:
	var lists: Dictionary = await api(HTTPClient.METHOD_GET, "/material_lists?camp=" + camp_iri.uri_encode(), null, token)
	var items: Array = lists["data"].get("_embedded", {}).get("items", []) if lists["ok"] else []
	return _self_link(items[0]) if not items.is_empty() else ""


func _content_type_iri(type_name: String, token: String) -> String:
	if _content_types.is_empty():
		var types: Dictionary = await api(HTTPClient.METHOD_GET, "/content_types", null, token)
		for item: Dictionary in types["data"].get("_embedded", {}).get("items", []) if types["ok"] else []:
			_content_types[String(item.get("name", ""))] = _self_link(item)
	return String(_content_types.get(type_name, ""))


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

static func _self_link(data: Dictionary) -> String:
	return String(data.get("_links", {}).get("self", {}).get("href", ""))


func _write_failed(step: String, result: Dictionary) -> Dictionary:
	return {"ok": false, "camp_id": "", "error": "%s: %s" % [step, result.get("error", "Fehler")]}


static func _result(ok: bool, status: int, data: Dictionary, error: String) -> Dictionary:
	return {"ok": ok, "status": status, "data": data, "error": error}


static func _method_name(method: HTTPClient.Method) -> String:
	return ["GET", "HEAD", "POST", "PUT", "DELETE", "OPTIONS", "TRACE", "CONNECT", "PATCH"][method]
