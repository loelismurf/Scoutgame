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
## Ein anderes Programm hat sich verbunden / getrennt (nur auf dem Server).
signal peer_connected(peer_id: int)
signal peer_disconnected(peer_id: int)

var config: NetworkConfig
var mode: Mode = Mode.NONE
## Gewünschter Spielername (Startmenü oder «--name=…»). Der Server prüft und kürzt ihn.
var player_name: String = ""
## Als Client: «Adresse:Port» des Servers (Anzeige und alte Profile; das Konto hängt an der Kennung, siehe ServerIdentity).
var server_address: String = ""
## Grund, den der Server vor dem Trennen geschickt hat (z. B. «schon verbunden»).
var disconnect_reason: String = ""
## Der letzte Verbindungsfehler als Text (das Startmenü zeigt ihn an).
var last_error: String = ""


func _ready() -> void:
	config = load(CONFIG_PATH) as NetworkConfig
	assert(config != null, "Network: %s fehlt." % CONFIG_PATH)
	multiplayer.peer_connected.connect(peer_connected.emit)
	multiplayer.peer_disconnected.connect(peer_disconnected.emit)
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


## Spiel für andere öffnen (mit eigener Figur) oder reinen Server starten. "" = gut, sonst Fehlertext.
func start_host(port: int, dedicated: bool = false) -> String:
	close()
	var peer := ENetMultiplayerPeer.new()
	# Ein reiner Server hat keine eigene Figur: ein Platz mehr, damit die Instanz gleich gross bleibt.
	var error: Error = peer.create_server(port, config.max_clients + (1 if dedicated else 0))
	if error != OK:
		return _fail(tr("Port %d ist nicht verfügbar (%s).") % [port, error_string(error)])
	multiplayer.multiplayer_peer = peer
	mode = Mode.DEDICATED if dedicated else Mode.HOST
	print("Server läuft auf Port %d (%s)." % [port, mode_name()])
	return ""


## Einem Spiel beitreten. Die Verbindung steht erst, wenn connected_to_server kommt.
func start_client(address: String, port: int) -> String:
	close()
	var peer := ENetMultiplayerPeer.new()
	var error: Error = peer.create_client(address, port)
	if error != OK:
		return _fail(tr("Verbindung zu %s:%d nicht möglich (%s).") % [address, port, error_string(error)])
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

func _fail(text: String) -> String:
	close()
	last_error = text
	return text


func _on_connection_failed() -> void:
	_fail("Der Server antwortet nicht. Stimmen Adresse und Port?")
	connection_lost.emit(last_error)


func _on_server_disconnected() -> void:
	var reason: String = disconnect_reason if not disconnect_reason.is_empty() \
		else "Die Verbindung zum Server wurde getrennt."
	disconnect_reason = ""
	_fail(reason)
	connection_lost.emit(last_error)
