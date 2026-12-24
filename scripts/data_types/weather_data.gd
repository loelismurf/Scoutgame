# Eine Wetterart (Konzept 3.3). Dateien: data/weather/*.tres. Das Wetter gilt einen ganzen Spieltag
# und wird per gewichtetem Zufall aus der Tagesnummer bestimmt (alle Spieler sehen dasselbe).
class_name WeatherData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var icon: Texture2D
## Wie oft dieses Wetter vorkommt (relativ zu den anderen).
@export var weight: float = 1.0
## Nebeldichte × diesen Faktor (1 = wie im Grafikprofil).
@export var fog_factor: float = 1.0
## Sonnenlicht × diesen Faktor (Wolken dämpfen).
@export_range(0.0, 2.0, 0.05) var light_factor: float = 1.0
## Wie grau der Himmel wird (0 = blau, 1 = ganz grau).
@export_range(0.0, 1.0, 0.05) var cloudiness: float = 0.0
## Regen: 0 = keiner, 1 = stark.
@export_range(0.0, 1.0, 0.05) var rain: float = 0.0
## Gewitter: ab und zu Blitze.
@export var lightning: bool = false
