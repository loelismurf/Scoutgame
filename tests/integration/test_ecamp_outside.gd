# Der Spielserver auf dem NAS (server/nas/): Die Brücke läuft als eigener Container, ihre Adresse steht in Umgebungsvariablen.
# Hier spielt ein kleiner Webserver die Brücke; Docker braucht es nicht.
extends GutTest

const KEY: String = "test-schluessel"

var _link: EcampLink
var _bridge: TCPServer
var _port: int = 0
var _seen_keys: Array[String] = []


func before_each() -> void:
	# Einen freien Anschluss suchen und wieder freigeben: Die Brücke ist beim Start noch nicht da.
	_bridge = TCPServer.new()
	assert_eq(_bridge.listen(0, "127.0.0.1"), OK)
	_port = _bridge.get_local_port()
	_bridge.stop()
	_seen_keys.clear()
	OS.set_environment(EcampLink.BRIDGE_URL_VARIABLE, "http://127.0.0.1:%d" % _port)
	OS.set_environment(EcampLink.BRIDGE_KEY_VARIABLE, KEY)
	_link = EcampLink.new()
	add_child_autofree(_link)
	_link.config = _link.config.duplicate()  # nicht die geteilten Werte aus data/ verstellen
	_link.config.health_interval_seconds = 0.05


func after_each() -> void:
	OS.unset_environment(EcampLink.BRIDGE_URL_VARIABLE)
	OS.unset_environment(EcampLink.BRIDGE_KEY_VARIABLE)
	_bridge.stop()


func test_waits_for_a_late_bridge() -> void:
	_link.config.start_timeout_seconds = 0
	_link.start()
	assert_true(await _until(func() -> bool: return _link.status == EcampLink.Status.FAILED), "meldet einmal, dass eCamp fehlt")
	assert_false(_link.stack.started_by_us, "startet kein eigenes Docker")
	assert_eq(_bridge.listen(_port, "127.0.0.1"), OK)
	assert_true(await _until(_link.is_ready), "findet die Brücke auch später noch")
	assert_eq(_seen_keys[-1], KEY, "schickt den Schlüssel mit")


func test_switched_off_stays_off() -> void:
	_link.autostart(Network.Mode.DEDICATED, PackedStringArray([EcampLink.FLAG_OFF]))
	assert_eq(_link.status, EcampLink.Status.OFF)


# Wartet höchstens 10 Sekunden und beantwortet dabei die Anfragen an die Brücke.
func _until(done: Callable) -> bool:
	var end: int = Time.get_ticks_msec() + 10000
	while not done.call() and Time.get_ticks_msec() < end:
		if _bridge.is_listening() and _bridge.is_connection_available():
			await _answer(_bridge.take_connection())
		await get_tree().process_frame
	return done.call()


func _answer(peer: StreamPeerTCP) -> void:
	var request: String = ""
	while not request.contains("\r\n\r\n") and peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		peer.poll()
		if peer.get_available_bytes() > 0:
			request += peer.get_utf8_string(peer.get_available_bytes())
		else:
			await get_tree().process_frame
	for line: String in request.split("\r\n"):
		if line.to_lower().begins_with("x-scoutgame-key:"):
			_seen_keys.append(line.get_slice(":", 1).strip_edges())
	var body: String = '{"ok": true}'
	peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s"
		% [body.length(), body]).to_utf8_buffer())
