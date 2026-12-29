# Werte für die Feuerwache (FireWatch). Datei: data/balancing/fire_watch.tres.
class_name FireWatchConfig
extends Resource

## Ab dieser Entfernung zum eigenen Feuer kommt die Warnung …
@export_range(3.0, 100.0, 1.0, "suffix:m") var warn_distance: float = 14.0
## … und wer wieder so nahe ist, passt wieder auf (danach warnt das Spiel erneut).
@export_range(2.0, 100.0, 1.0, "suffix:m") var return_distance: float = 9.0
## So weit weg oder so lange allein: Jemand anders löscht das Feuer.
@export_range(10.0, 500.0, 5.0, "suffix:m") var lost_distance: float = 60.0
@export_range(5.0, 600.0, 5.0, "suffix:s") var lost_seconds: float = 60.0
## So nahe beim Feuer müssen Figuren und Mitspieler sein, damit sie die Wache übernehmen können.
@export_range(2.0, 50.0, 1.0, "suffix:m") var helper_radius: float = 14.0
## So lange passt eine Figur auf, dann löscht sie das Feuer und geht weiter.
@export_range(10.0, 3600.0, 10.0, "suffix:s") var npc_seconds: float = 600.0
## So nahe am Feuer sitzt eine Figur, die es für ihr Dorf hütet (Campfire.tended_by).
@export_range(1.0, 10.0, 0.5, "suffix:m") var tended_radius: float = 5.0
## So weit vom Feuer bleibt ein Begleiter stehen.
@export_range(0.5, 5.0, 0.1, "suffix:m") var seat_distance: float = 1.8
