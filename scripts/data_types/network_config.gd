# Netzwerk-Einstellungen. Werte in data/balancing/network.tres (E-014: neutrale Standardwerte).
class_name NetworkConfig
extends Resource

## UDP-Port, auf dem ein Host/Server auf Verbindungen wartet (am Router freigeben für Internet-Spiele).
@export_range(0, 65535) var default_port: int = 0
## Wie viele andere Spieler sich höchstens verbinden dürfen (Host selbst nicht mitgezählt).
@export_range(0, 64) var max_clients: int = 0
## So oft pro Sekunde wird die Position jeder Figur verschickt (Technik 9.6: 10–20).
@export_range(0.0, 60.0, 1.0, "suffix:/s") var position_updates_per_second: float = 0.0
## Wie schnell entfernte Figuren zur gemeldeten Position gleiten (höher = direkter).
@export_range(0.0, 50.0, 0.5) var remote_smoothing: float = 0.0

## So lange wartet ein Client nach dem Verbinden auf die erste Antwort des Servers (samt Spielversion). Danach gilt der Server als veraltet.
@export_range(0.0, 60.0, 0.5, "suffix:s") var version_wait_seconds: float = 0.0

@export_group("Anmeldung")
## So viele zusätzliche Verbindungen sind erlaubt für Leute, die sich erst anmelden oder im Profil sind.
@export_range(0, 64) var login_slots: int = 0
## So viele Zeichen braucht ein Passwort mindestens.
@export_range(0, 64) var min_password_length: int = 0
## So lange darf jemand verbunden sein, ohne sich anzumelden.
@export_range(0.0, 120.0, 0.5, "suffix:min") var login_wait_minutes: float = 0.0
## So lange darf jemand angemeldet im Startmenü bleiben. Danach verbindet sich das Spiel bei Bedarf von selbst neu.
@export_range(0.0, 240.0, 1.0, "suffix:min") var profile_wait_minutes: float = 0.0
## So lange wartet jede Seite, während ein langsames Gerät die Welt lädt und dabei stillsteht.
@export_range(0.0, 600.0, 5.0, "suffix:s") var loading_timeout_seconds: float = 0.0
## So viele falsche Versuche mit demselben Namen sind erlaubt, bevor es eine Pause gibt.
@export_range(0, 100) var failed_logins_per_name: int = 0
## Dasselbe für alle Namen von einer Adresse aus (eine ganze Gruppe im selben WLAN hat oft dieselbe).
@export_range(0, 1000) var failed_logins_per_address: int = 0
## So lange zählt ein falscher Versuch.
@export_range(0.0, 3600.0, 5.0, "suffix:s") var login_pause_seconds: float = 0.0

@export_group("Plausibilitätsprüfung Bewegung")
## Erlaubtes Tempo = Renn-Tempo × dieser Faktor (Reserve für Ruckler und Rampen).
@export_range(0.0, 5.0, 0.05) var speed_tolerance_factor: float = 0.0
## Zusätzlich erlaubte Strecke pro Meldung in Metern (Ungenauigkeit, Paketverlust).
@export_range(0.0, 20.0, 0.1, "suffix:m") var distance_tolerance: float = 0.0
