# Ein Geräusch des Spiels. Dateien: data/sounds/*.tres, abgespielt wird es mit Sounds.play_at("id", ort).
# Die Klänge selbst liegen in assets/audio/ und kommen aus tools/audio/make_sounds.py.
class_name SoundData
extends Resource

## Eindeutiger Schlüssel, z. B. «chop_wood».
@export var id: String = ""
## Varianten: Bei jedem Abspielen wird zufällig eine gewählt, nie zweimal dieselbe hintereinander.
@export var streams: Array[AudioStream] = []
## Regler im Fenster «Ton», zu dem das Geräusch gehört.
@export_enum("Effects", "Ambience", "Music", "Interface") var bus: String = "Effects"
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume_db: float = 0.0
## Zufällige Tonhöhe: 0.1 = zwischen 10 % tiefer und 10 % höher.
@export_range(0.0, 0.5, 0.01) var pitch_spread: float = 0.05
## Bis hierhin hört man es (Meter).
@export_range(1.0, 400.0, 1.0, "suffix:m") var reach: float = 40.0
## In dieser Entfernung ist es so laut wie eingestellt; weiter weg wird es leiser (Meter).
@export_range(0.5, 60.0, 0.5, "suffix:m") var full_volume_distance: float = 5.0


func pitch() -> float:
	return randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
