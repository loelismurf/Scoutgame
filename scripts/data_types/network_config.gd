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

## So lange wartet ein Client auf die Spielversion des Servers. Danach gilt der Server als veraltet.
@export_range(0.0, 60.0, 0.5, "suffix:s") var version_wait_seconds: float = 0.0

@export_group("Plausibilitätsprüfung Bewegung")
## Erlaubtes Tempo = Renn-Tempo × dieser Faktor (Reserve für Ruckler und Rampen).
@export_range(0.0, 5.0, 0.05) var speed_tolerance_factor: float = 0.0
## Zusätzlich erlaubte Strecke pro Meldung in Metern (Ungenauigkeit, Paketverlust).
@export_range(0.0, 20.0, 0.1, "suffix:m") var distance_tolerance: float = 0.0
