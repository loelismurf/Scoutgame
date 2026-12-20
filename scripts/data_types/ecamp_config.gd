# Einstellungen für den Lagerplaner mit eCamp (Block E, E-036). Datei: data/balancing/ecamp.tres.
# Der Spielserver startet die Docker-Dienste (eCamp + Spiel-Brücke) selbst und spricht nur über die Brücke
# mit eCamp. Fehlt Docker oder eCamp, läuft das Spiel mit den Lagervorlagen weiter (offline).
class_name EcampConfig
extends Resource

@export_group("Dienste starten")
## Docker-Dienste beim Start automatisch hochfahren – je nach Spielart.
## Solo ist aus: Spieler-PCs haben meist kein Docker (Lagervorlagen reichen offline).
@export var autostart_solo: bool = false
@export var autostart_host: bool = true
@export var autostart_dedicated: bool = true
## Ordner mit docker-compose.yml und .env (res:// = Projektordner; exportiert: Ordner «server» neben dem Programm).
@export var stack_dir: String = "res://server"
## Docker-Compose-Projektname (Container heissen dann scoutgame-…).
@export var compose_project: String = "scoutgame"
## Beim Beenden des Spielservers die Dienste wieder anhalten.
@export var stop_on_exit: bool = false
## So lange wird auf eCamp gewartet (erster Start: Datenbank anlegen, Schlüssel erzeugen).
@export_range(10, 900, 5, "suffix:s") var start_timeout_seconds: int = 240
## Abstand zwischen zwei Prüfungen, ob die Brücke antwortet.
@export_range(0.5, 30.0, 0.5, "suffix:s") var health_interval_seconds: float = 2.0

@export_group("Anfragen")
## Brücke: nur auf diesem Rechner (127.0.0.1). Der Port steht in server/.env (BRIDGE_PORT).
@export var bridge_host: String = "127.0.0.1"
@export_range(1.0, 120.0, 1.0, "suffix:s") var request_timeout_seconds: float = 20.0
## Anmeldung so viele Sekunden vor Ablauf erneuern.
@export_range(0, 7200, 60, "suffix:s") var token_refresh_margin_seconds: int = 600

@export_group("Umwandlung Spiel → eCamp")
## eCamp braucht echte Kalenderdaten. Im Spiel zählen nur Lagertage – das Datum ist frei gewählt.
@export var period_start_date: String = "2027-06-05"
## Wie lange ein Programmblock im eCamp-Kalender dauert.
@export_range(0.5, 8.0, 0.5, "suffix:h") var block_duration_hours: float = 2.0
## Einheit für Materialartikel.
@export var material_unit: String = "Stk."
## Ort, wenn ein eCamp-Lager keinen nennt.
@export var default_location: String = "Lagerwiese Birkenried"
## Lager mit «isPrototype» sind Vorlagen für Leitende und werden im Spiel nicht angeboten.
@export var hide_prototypes: bool = true
## Höchstens so viele eCamp-Lager eines Spielers werden an der Tafel angeboten (neueste zuerst).
@export_range(1, 50) var max_offers: int = 8
