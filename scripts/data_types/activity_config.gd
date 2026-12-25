# Regeln für die Zähler, die beim Unterwegssein wachsen (Strecke, Schwimmen, Sterne, Wetter, Tiere).
# Werte in data/balancing/activity.tres. Benutzt von scripts/progression/activity_tracker.gd.
class_name ActivityConfig
extends Resource

## So oft schaut der Server, wo die Figuren sind.
@export_range(0.1, 5.0, 0.1, "suffix:s") var check_seconds: float = 0.0
## So oft wird das Gesammelte in die Zähler geschrieben (und an Mitspieler geschickt).
@export_range(1.0, 120.0, 1.0, "suffix:s") var flush_seconds: float = 0.0
## Schneller bewegt sich keine Figur: Das war ein Sprung an einen anderen Ort und zählt nicht.
@export_range(1.0, 100.0, 1.0, "suffix:m/s") var max_speed: float = 0.0
## Ab dieser Wassertiefe schwimmt man bzw. taucht man (Füsse unter dem Wasserspiegel).
@export_range(0.0, 5.0, 0.05, "suffix:m") var swim_depth: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:m") var dive_depth: float = 0.0
## So weit ausserhalb ihres Reviers sieht man Tiere noch.
@export_range(0.0, 60.0, 1.0, "suffix:m") var animal_distance: float = 0.0
## Bei diesem Wetter sieht man nachts die Sterne (IDs aus data/weather/).
@export var clear_weathers: Array[String] = []
## So viele Sekunden draussen, bis ein Wetter als erlebt gilt.
@export_range(1.0, 600.0, 1.0, "suffix:s") var weather_seconds: float = 0.0
