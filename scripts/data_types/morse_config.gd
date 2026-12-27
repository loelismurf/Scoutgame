# Tempo und Ton beim Abspielen von Morsezeichen (data/balancing/morse.tres).
class_name MorseConfig
extends Resource

## Dauer eines Punkts in Sekunden, alles andere sind Vielfache davon: Strich 3, Pause zwischen zwei Zeichen 1.
## Unter 0.17 blinkt die Lampe mehr als dreimal pro Sekunde, das kann empfindlichen Leuten schaden.
@export_range(0.17, 1.0, 0.01) var unit_seconds: float = 0.22
## Pause zwischen zwei Buchstaben, in Punkten. Amtlich 3; länger hilft beim Mitlesen auf der Karte.
@export_range(3.0, 12.0, 0.5) var letter_pause_units: float = 6.0
## Tonhöhe in Hertz und Lautstärke in Dezibel.
@export_range(200.0, 1200.0, 10.0) var tone_hz: float = 600.0
@export_range(-40.0, 0.0, 1.0) var tone_db: float = -14.0
