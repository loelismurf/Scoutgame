# Netzwerk-Verbindung und Rolle dieses Programms (Technik-Kapitel 9.6). Autoload «Network».
#
# Arten zu spielen:
#   SOLO      – lokaler Server im selben Programm, niemand kann beitreten (Standard, auch in Tests)
#   HOST      – Server + eigene Figur; Freunde können über ENet (UDP) beitreten
#   CLIENT    – mit einem Host/Server verbunden; entscheidet nichts Wichtiges selbst
#   DEDICATED – nur Server, ohne eigene Figur (Start mit «-- --server», z. B. headless)
#
# Ablauf: Das Startmenü startet die gewünschte Art (start_…) und wechselt dann in die Hauptszene. Zu einem Server verbindet es sich
# schon vorher, um sich anzumelden: «login» ist die Seite des Spiels, «desk» die des Servers.
# Die Hauptszene merkt nichts davon – nur PlayerSync (scripts/multiplayer/player_sync.gd) tauscht
# Figuren aus. Lädt die Hauptszene ohne Startmenü (Editor-F6, Tests), gilt automatisch SOLO.
extends Node

enum Mode { NONE, SOLO, HOST, CLIENT, DEDICATED }

const CONFIG_PATH: String = "res://data/balancing/network.tres"

## Man ist auf dem Server drin (nur als Client).
signal connected_to_server
## Verbindung fehlgeschlagen oder abgebrochen – mit verständlichem Grund.
signal connection_lost(reason: String)
## Ein Mitspieler ist angemeldet und drin / wieder weg (nur auf dem Server). Wer erst am Schalter steht (LoginDesk), zählt nicht.
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)

var config: NetworkConfig
var mode: Mode = Mode.NONE
## Eigener Spielername: im Sologame und als Host frei gewählt (Startmenü oder «--name=…»), auf einem Server der Name des Kontos.
var player_name: String = ""
## Als Client: «Adresse:Port» des Servers (Anzeige und alte Profile; das Konto hängt an der Kennung, siehe ServerIdentity).
var server_address: String = ""
## Grund, den der Server vor dem Trennen geschickt hat (z. B. «schon verbunden»).
var disconnect_reason: String = ""
## Der letzte Verbindungsfehler als Text (das Startmenü zeigt ihn an).
var last_error: String = ""
## Anmeldung bei einem Server (als Client) und der Schalter dafür (auf dem Server).
var login: LoginClient
var desk: LoginDesk


func _ready() -> void:
	config = load(CONFIG_PATH) as NetworkConfig
	assert(config != null, "Network: %s fehlt." % CONFIG_PATH)
	multiplayer.peer_connected.connect(peer_connected.emit)
	# Mit auth_callback beginnt jede Verbindung mit einer Anmeldephase. 0 = Godot wirft niemanden hinaus, das macht LoginDesk.
	(multiplayer as SceneMultiplayer).auth_callback = _on_login_data
	(multiplayer as SceneMultiplayer).auth_timeout = 0.0
	multiplayer.peer_disconnected.connect(peer_disconnected.emit)
	multiplayer.connected_to_server.connect(connected_to_server.emit)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	login = LoginClient.new()
	login.name = "Login"
	add_child(login)
	desk = LoginDesk.new()
	desk.name = "Desk"
	add_child(desk)


# --------------------------------------------------------------------------------------------
# Starten (Startmenü) und beenden
# --------------------------------------------------------------------------------------------

## Allein spielen: lokaler Server ohne Netzwerk.
func start_solo() -> void:
	if is_online():
		login.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.SOLO


## Server mit eigener Figur (--host) oder reinen Server (--server) starten, nur über die Kommandozeile. "" = gut, sonst Fehlertext.
func start_host(port: int, dedicated: bool = false) -> String:
	close()
	var peer := ENetMultiplayerPeer.new()
	# Ein reiner Server hat keine eigene Figur: ein Platz mehr, damit die Instanz gleich gross bleibt.
	var error: Error = peer.create_server(port, config.max_clients + (1 if dedicated else 0) + config.login_slots)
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


## Zu einem Server verbinden. Weiter geht es mit der Anmeldung, darum ruft das nur LoginClient auf.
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
	desk.clear()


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


# Nachrichten der Anmeldephase. Absichtlich keine RPCs: Die verstehen sich nur, wenn beide Programme genau dieselben Funktionen
# haben – also gerade dann nicht, wenn zuerst die Version verglichen werden muss.
func _on_login_data(peer_id: int, bytes: PackedByteArray) -> void:
	if mode == Mode.CLIENT:
		login.receive(bytes)
	else:
		desk.receive(peer_id, bytes)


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
