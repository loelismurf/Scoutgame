# Netzwerk-Verbindung und Rolle dieses Programms (Technik-Kapitel 9.6). Autoload «Network».
#
# Arten zu spielen:
#   SOLO      – lokaler Server im selben Programm, niemand kann beitreten (Standard, auch in Tests)
#   HOST      – Server + eigene Figur; Freunde können über ENet (UDP) beitreten
#   CLIENT    – mit einem Host/Server verbunden; entscheidet nichts Wichtiges selbst
#   DEDICATED – nur Server, ohne eigene Figur (Start mit «-- --server», z. B. headless)
#
# Ablauf: Das Startmenü startet die gewünschte Art (start_…) und wechselt dann in die Hauptszene.
# Die Hauptszene merkt nichts davon – nur PlayerSync (scripts/multiplayer/player_sync.gd) tauscht
# Figuren aus. Lädt die Hauptszene ohne Startmenü (Editor-F6, Tests), gilt automatisch SOLO.
extends Node

enum Mode { NONE, SOLO, HOST, CLIENT, DEDICATED }

const CONFIG_PATH: String = "res://data/balancing/network.tres"

## Verbindung zum Server steht (nur als Client).
signal connected_to_server
## Verbindung fehlgeschlagen oder abgebrochen – mit verständlichem Grund.
signal connection_lost(reason: String)
## Der Server hat seine Spielversion gemeldet (nur als Client).
signal server_version_received
## Der Server hat die Einzelheiten seines Stands geschickt (nur als Client, nach ask_server_details).
signal server_details_received
## Ein anderes Programm hat sich verbunden / getrennt (nur auf dem Server).
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)

var config: NetworkConfig
var mode: Mode = Mode.NONE
## Gewünschter Spielername (Startmenü oder «--name=…»). Der Server prüft und kürzt ihn.
var player_name: String = ""
## Als Client: «Adresse:Port» des Servers (Anzeige und alte Profile; das Konto hängt an der Kennung, siehe ServerIdentity).
var server_address: String = ""
## Als Client: eingegebener Einladungscode (nur beim ersten Beitreten nötig, siehe ServerAccess).
var invite_code: String = ""
## Grund, den der Server vor dem Trennen geschickt hat (z. B. «schon verbunden»).
var disconnect_reason: String = ""
## Als Client: Spielversion des Servers (GameVersion), leer, solange er nichts gemeldet hat.
var server_version: Dictionary = {}
## Als Client: Einzelheiten dazu (GameVersion.details), leer, solange nicht gefragt wurde oder der Server sie nicht kennt.
var server_details: Dictionary = {}
## Der letzte Verbindungsfehler als Text (das Startmenü zeigt ihn an).
var last_error: String = ""

# Nur auf dem Server: wem er die Einzelheiten schon geschickt hat (einmal pro Verbindung genügt).
var _told_details: Dictionary[int, bool] = {}
# Wer schon gesagt hat, was sein Spiel alles kennt: höchstens einmal pro Verbindung, damit niemand das Protokoll füllt.
var _heard_details: Dictionary[int, bool] = {}


func _ready() -> void:
	config = load(CONFIG_PATH) as NetworkConfig
	assert(config != null, "Network: %s fehlt." % CONFIG_PATH)
	multiplayer.peer_connected.connect(peer_connected.emit)
	multiplayer.peer_connected.connect(_send_version)
	(multiplayer as SceneMultiplayer).peer_packet.connect(_on_packet)
	multiplayer.peer_disconnected.connect(peer_disconnected.emit)
	multiplayer.peer_disconnected.connect(func(peer_id: int) -> void:
		_told_details.erase(peer_id)
		_heard_details.erase(peer_id))
	multiplayer.connected_to_server.connect(connected_to_server.emit)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


# --------------------------------------------------------------------------------------------
# Starten (Startmenü) und beenden
# --------------------------------------------------------------------------------------------

## Allein spielen: lokaler Server ohne Netzwerk.
func start_solo() -> void:
	if is_online():
		close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.SOLO


## Server mit eigener Figur (--host) oder reinen Server (--server) starten, nur über die Kommandozeile. "" = gut, sonst Fehlertext.
func start_host(port: int, dedicated: bool = false) -> String:
	close()
	var peer := ENetMultiplayerPeer.new()
	# Ein reiner Server hat keine eigene Figur: ein Platz mehr, damit die Instanz gleich gross bleibt.
	var error: Error = peer.create_server(port, config.max_clients + (1 if dedicated else 0))
	if error != OK:
		return _fail(tr("Port %d ist nicht verfügbar (%s).") % [port, error_string(error)])
	error = peer.host.dtls_server_setup(_server_tls())
	if error != OK:
		peer.close()
		return _fail(tr("Die verschlüsselte Verbindung liess sich nicht einrichten (%s).") % error_string(error))
	multiplayer.multiplayer_peer = peer
	mode = Mode.DEDICATED if dedicated else Mode.HOST
	print("Server läuft auf Port %d (%s). %s." % [port, mode_name(), GameVersion.describe(GameVersion.own())])
	return ""


## Einem Spiel beitreten. Die Verbindung steht erst, wenn connected_to_server kommt.
func start_client(address: String, port: int) -> String:
	close()
	var peer := ENetMultiplayerPeer.new()
	var error: Error = peer.create_client(address, port)
	if error != OK:
		return _fail(tr("Verbindung zu %s:%d nicht möglich (%s).") % [address, port, error_string(error)])
	# «unsafe» heisst: verschlüsselt, aber ohne amtlich beglaubigtes Zertifikat (das hat ein Rechner zu Hause nicht).
	# Ob es der richtige Server ist, prüft danach sein Ausweis (ServerIdentity).
	error = peer.host.dtls_client_setup(address, TLSOptions.client_unsafe())
	if error != OK:
		peer.close()
		return _fail(tr("Die verschlüsselte Verbindung liess sich nicht einrichten (%s).") % error_string(error))
	multiplayer.multiplayer_peer = peer
	mode = Mode.CLIENT
	server_address = "%s:%d" % [address, port]
	disconnect_reason = ""
	server_version = {}
	server_details = {}
	return ""


## Wurde noch nichts gestartet (Hauptszene direkt geladen), gilt Solo.
func ensure_started() -> void:
	if mode == Mode.NONE:
		start_solo()


## Als Client die Verbindung von sich aus trennen und den Grund im Startmenü zeigen.
func drop(reason: String) -> void:
	_fail(reason)
	connection_lost.emit(last_error)


## Verbindung schliessen und zurück zum Solo-Zustand (z. B. zurück ins Startmenü).
func close() -> void:
	if multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.NONE


# --------------------------------------------------------------------------------------------
# Abfragen
# --------------------------------------------------------------------------------------------

## Läuft ein echtes Netzwerk (Host, Client oder Server)? Im Solo-Spiel false.
func is_online() -> bool:
	return multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer


## Entscheidet dieses Programm (Solo, Host oder reiner Server)? Ein Client nie.
func is_server() -> bool:
	return mode != Mode.CLIENT


## Hat dieses Programm eine eigene Figur? (Ein reiner Server nicht.)
func has_local_player() -> bool:
	return mode != Mode.DEDICATED


func mode_name() -> String:
	return Mode.keys()[mode]


# --------------------------------------------------------------------------------------------
# Intern
# --------------------------------------------------------------------------------------------

# Schlüssel für die Verschlüsselung (DTLS), bei jedem Start neu. Er wird nie gespeichert.
func _server_tls() -> TLSOptions:
	var crypto := Crypto.new()
	var key: CryptoKey = crypto.generate_rsa(ServerIdentity.KEY_BITS)
	return TLSOptions.server(key, crypto.generate_self_signed_certificate(key, "CN=scoutgame"))


func _fail(text: String) -> String:
	close()
	last_error = text
	return text


# Der Server meldet jedem, der sich verbindet, seine Version. Absichtlich als einfaches Datenpaket und nicht als RPC:
# RPCs verstehen sich nur, wenn beide Programme genau dieselben Funktionen haben – also gerade dann nicht, wenn es darauf ankommt.
func _send_version(peer_id: int) -> void:
	if mode == Mode.HOST or mode == Mode.DEDICATED:
		(multiplayer as SceneMultiplayer).send_bytes(GameVersion.to_bytes(GameVersion.own()), peer_id)


## Als Client: nach den Einzelheiten des Stands fragen und die eigenen nennen, damit auch im Protokoll des Servers steht, was verschieden
## ist. Ein Server von früher antwortet nicht darauf.
func ask_server_details() -> void:
	(multiplayer as SceneMultiplayer).send_bytes(GameVersion.DETAILS_QUESTION.to_utf8_buffer(), 1)
	(multiplayer as SceneMultiplayer).send_bytes(GameVersion.to_bytes(GameVersion.details()), 1)


func _on_packet(peer_id: int, bytes: PackedByteArray) -> void:
	if mode == Mode.HOST or mode == Mode.DEDICATED:
		if bytes == GameVersion.DETAILS_QUESTION.to_utf8_buffer() and not _told_details.has(peer_id):
			_told_details[peer_id] = true
			(multiplayer as SceneMultiplayer).send_bytes(GameVersion.to_bytes(GameVersion.details()), peer_id)
		elif _told_details.has(peer_id) and not _heard_details.has(peer_id):
			_heard_details[peer_id] = true
			var details: Dictionary = GameVersion.details_from_bytes(bytes)
			if not details.is_empty():
				print("Network: Jemand mit einem anderen Stand möchte beitreten (Verbindung %d)." % peer_id)
				log_differences(details, "beim Gast")
		return
	if mode != Mode.CLIENT or peer_id != 1:
		return
	if server_version.is_empty():
		server_version = GameVersion.from_bytes(bytes)
		if not server_version.is_empty():
			server_version_received.emit()
	elif server_details.is_empty():
		server_details = GameVersion.details_from_bytes(bytes)
		if not server_details.is_empty():
			server_details_received.emit()


## Schreibt ins Protokoll, was beim anderen Programm verschieden ist.
func log_differences(details: Dictionary, there: String) -> void:
	for line: String in GameVersion.differences(details, there):
		print("  %s" % line)


func _on_connection_failed() -> void:
	_fail("Der Server antwortet nicht. Stimmen Adresse und Port?")
	connection_lost.emit(last_error)


func _on_server_disconnected() -> void:
	var reason: String = disconnect_reason if not disconnect_reason.is_empty() \
		else "Die Verbindung zum Server wurde getrennt."
	disconnect_reason = ""
	_fail(reason)
	connection_lost.emit(last_error)
