# Erkundung (Block B, Woche 9): Kann Godot – später der Spielserver – mit eCamp sprechen?
# Kein Adapter (der kommt in Block E als scripts/guilds/camp/ecamp_client.gd), nur ein Nachweis:
#   1. Anmelden (POST /authentication_token)
#   2. Aus den zwei Cookie-Hälften (…jwt_hp + …jwt_s) ein Bearer-Token bauen
#   3. Eigene Lager lesen (GET /camps?campCollaborator=/users/<id>)
#
# Start (lokale eCamp-Instanz, siehe documentation/architecture/ecamp-integration.md, Abschnitt 10):
#   godot --headless --path . -s tests/ecamp/ecamp_probe.gd
# Optionen: -- --ecamp-url=http://127.0.0.1:3101 --ecamp-user=… --ecamp-password=…
# Standard ist das Testkonto der eCamp-ENTWICKLUNGSDATEN (gibt es nur in lokalen Instanzen).
extends SceneTree

const DEFAULT_URL: String = "http://127.0.0.1:3101"
const DEFAULT_USER: String = "test@example.com"
const DEFAULT_PASSWORD: String = "test"

var _http: HTTPRequest


func _initialize() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 30.0
	root.add_child(_http)
	_run.call_deferred()


func _run() -> void:
	var url: String = _option("--ecamp-url", DEFAULT_URL)
	var login_body: String = JSON.stringify({
		"identifier": _option("--ecamp-user", DEFAULT_USER),
		"password": _option("--ecamp-password", DEFAULT_PASSWORD),
	})
	var login: Array = await _request(url + "/authentication_token", HTTPClient.METHOD_POST,
		["Content-Type: application/json"], login_body)
	if login[0] != 204:
		_finish("ECAMP: Anmeldung fehlgeschlagen (HTTP %d)." % login[0], 1)
		return
	var token: String = _token_from_cookies(login[1])
	if token.is_empty():
		_finish("ECAMP: Kein Token in den Cookies gefunden.", 1)
		return
	print("ECAMP: Angemeldet, Token aus zwei Cookie-Hälften gebaut.")

	var user_id: String = _user_from_token(token)
	var camps: Array = await _request(url + "/camps?campCollaborator=" + user_id, HTTPClient.METHOD_GET,
		["Authorization: Bearer " + token, "Accept: application/hal+json"], "")
	if camps[0] != 200:
		_finish("ECAMP: Lager lesen fehlgeschlagen (HTTP %d)." % camps[0], 1)
		return
	var data: Variant = JSON.parse_string(camps[2])
	var items: Array = data.get("_embedded", {}).get("items", []) if data is Dictionary else []
	for camp: Dictionary in items:
		print("ECAMP:   - %s (%s)" % [camp.get("title", "?"), camp.get("_links", {}).get("self", {}).get("href", "")])
	_finish("ECAMP: %d Lager gelesen – FERTIG" % items.size(), 0)


# [Status, Kopfzeilen, Text]
func _request(url: String, method: HTTPClient.Method, headers: PackedStringArray, body: String) -> Array:
	var error: Error = _http.request(url, headers, method, body)
	if error != OK:
		return [0, PackedStringArray(), ""]
	var result: Array = await _http.request_completed
	return [result[1], result[2], (result[3] as PackedByteArray).get_string_from_utf8()]


# eCamp teilt das JWT auf zwei Cookies auf: <prefix>jwt_hp (Kopf + Inhalt) und <prefix>jwt_s (Signatur).
func _token_from_cookies(headers: PackedStringArray) -> String:
	var head_payload: String = ""
	var signature: String = ""
	for header: String in headers:
		if not header.to_lower().begins_with("set-cookie:"):
			continue
		var pair: String = header.substr(header.find(":") + 1).strip_edges().split(";")[0]
		var name: String = pair.get_slice("=", 0)
		var value: String = pair.substr(pair.find("=") + 1)
		if name.ends_with("jwt_hp"):
			head_payload = value
		elif name.ends_with("jwt_s"):
			signature = value
	return "" if head_payload.is_empty() or signature.is_empty() else head_payload + "." + signature


# Der Inhalt des Tokens nennt die Benutzer-IRI (z. B. /users/9145944210a7).
func _user_from_token(token: String) -> String:
	var payload: String = token.get_slice(".", 1).replace("-", "+").replace("_", "/")
	while payload.length() % 4 != 0:
		payload += "="
	var data: Variant = JSON.parse_string(Marshalls.base64_to_utf8(payload))
	return String(data.get("user", "")) if data is Dictionary else ""


func _option(flag: String, fallback: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(flag + "="):
			return argument.trim_prefix(flag + "=")
	return fallback


func _finish(text: String, code: int) -> void:
	print(text)
	quit(code)
