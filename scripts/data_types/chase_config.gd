# Werte für Runden, in denen gerannt und verfolgt wird (Fangtest, E-173): data/balancing/chase.tres.
# Was pro Runde anders ist (Ort, Ziel, Verstecke), steht in RoundData (data/testing/rounds/).
class_name ChaseConfig
extends Resource

@export_group("Runde")
## So lange zählt es vor dem Start herunter.
@export_range(0.0, 10.0, 0.5, "suffix:s") var countdown_seconds: float = 3.0
## Auf diese Entfernung wird man erwischt oder erwischt jemanden.
@export_range(0.5, 4.0, 0.1, "suffix:m") var catch_distance: float = 1.5
## Mit «Entspannt» (Barrierefreiheit) sind Gegner so viel langsamer.
@export_range(0.5, 1.0, 0.01) var relaxed_speed: float = 0.88

@export_group("Puste")
## So lange kann man am Stück rennen.
@export_range(1.0, 60.0, 0.5, "suffix:s") var sprint_seconds: float = 8.0
## So lange dauert es, bis die leere Puste wieder voll ist.
@export_range(1.0, 60.0, 0.5, "suffix:s") var recover_seconds: float = 7.0
## Ist die Puste leer, muss erst wieder so viel da sein, bis man rennen kann.
@export_range(0.0, 1.0, 0.05) var needed_share: float = 0.35

@export_group("Laufende Figuren")
## So weit schauen sie voraus, ob etwas im Weg steht.
@export_range(1.0, 15.0, 0.5, "suffix:m") var look_ahead: float = 5.0
## So oft pro Sekunde wählen sie ihre Richtung neu.
@export_range(1.0, 30.0, 1.0) var decisions_per_second: float = 10.0
## So schnell kommen sie auf Tempo und wechseln die Richtung.
@export_range(1.0, 60.0, 1.0, "suffix:m/s²") var acceleration: float = 22.0
## Steiler geht es für sie nicht hinauf oder hinunter.
@export_range(10.0, 60.0, 1.0, "suffix:°") var max_slope: float = 40.0
## Tiefer gehen sie nicht ins Wasser.
@export_range(0.0, 2.0, 0.05, "suffix:m") var max_water_depth: float = 0.6
## Kommen sie so lange kaum vom Fleck, weichen sie zur Seite aus.
@export_range(0.2, 5.0, 0.1, "suffix:s") var stuck_seconds: float = 0.7
## So lange dauert das Ausweichen.
@export_range(0.2, 5.0, 0.1, "suffix:s") var sidestep_seconds: float = 0.8

@export_group("Kiwi (rennt weg)")
## Tempo, solange Kiwi frisch ist. Die Spielfigur rennt 7 m/s (player.tres).
@export_range(1.0, 15.0, 0.1, "suffix:m/s") var hare_speed: float = 7.9
## So lange hält Kiwi dieses Tempo durch.
@export_range(1.0, 60.0, 0.5, "suffix:s") var hare_fresh_seconds: float = 5.0
## Danach geht es nur noch so schnell.
@export_range(1.0, 15.0, 0.1, "suffix:m/s") var hare_tired_speed: float = 6.0
## So weit weg fühlt sich Kiwi sicher, bleibt stehen und lacht.
@export_range(5.0, 80.0, 1.0, "suffix:m") var hare_safe_distance: float = 20.0
## So lange holt Kiwi Luft, dann sind die Beine wieder frisch.
@export_range(0.5, 20.0, 0.5, "suffix:s") var hare_rest_seconds: float = 4.0
## Kiwi merkt, wenn jemand rennend so nahe kommt.
@export_range(1.0, 40.0, 0.5, "suffix:m") var hare_hears_running: float = 12.0
## Dasselbe, wenn jemand geht (anschleichen).
@export_range(1.0, 40.0, 0.5, "suffix:m") var hare_hears_walking: float = 6.0
## Von hinten merkt Kiwi alles erst auf diesen Anteil der Entfernung.
@export_range(0.1, 1.0, 0.05) var hare_hears_behind: float = 0.6
## So nahe muss jemand sein, damit Kiwi Haken schlägt.
@export_range(1.0, 20.0, 0.5, "suffix:m") var hook_distance: float = 5.0
## Zeit zwischen zwei Haken, kürzeste und längste.
@export var hook_pause: Vector2 = Vector2(1.1, 2.2)
## So lange dauert ein Haken.
@export_range(0.1, 3.0, 0.05, "suffix:s") var hook_seconds: float = 0.45
## So scharf ist er.
@export_range(10.0, 120.0, 5.0, "suffix:°") var hook_degrees: float = 75.0
## So oft muss man Kiwi einholen.
@export_range(1, 10) var hare_catches: int = 3
## Nach jedem Ei ist Kiwi um so viel schneller.
@export_range(0.0, 2.0, 0.05, "suffix:m/s") var hare_faster_per_catch: float = 0.3
## Nach jedem Ei hat Kiwi so viele Sekunden Vorsprung: Erst danach kann man das nächste holen.
@export_range(0.0, 10.0, 0.5, "suffix:s") var hare_head_start: float = 2.5

@export_group("Zöllner (rennt nach)")
## Tempo auf der Runde.
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var officer_walk_speed: float = 2.6
## Tempo, wenn etwas zu hören war.
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var officer_search_speed: float = 4.2
## Tempo beim Nachrennen: schneller als Traben, langsamer als Sprinten.
@export_range(1.0, 15.0, 0.1, "suffix:m/s") var officer_chase_speed: float = 6.3
## So weit sieht der Zöllner.
@export_range(5.0, 100.0, 1.0, "suffix:m") var sight_distance: float = 26.0
## Halber Winkel des Blickfelds.
@export_range(10.0, 180.0, 5.0, "suffix:°") var sight_half_angle: float = 55.0
## So lange muss er jemanden in der Nähe sehen, bis er sicher ist. Am Rand der Sichtweite dauert es viermal so lange.
@export_range(0.05, 5.0, 0.05, "suffix:s") var notice_seconds: float = 0.8
## Hat er einen erkannt, bleibt er so lange stehen und pfeift. Erst dann rennt er: die Zeit, um zu reagieren.
@export_range(0.0, 5.0, 0.1, "suffix:s") var whistle_seconds: float = 0.7
## Auf diese Entfernung hört er jemanden rennen.
@export_range(0.0, 60.0, 1.0, "suffix:m") var hears_running: float = 26.0
## So lange schaut er sich an einer verdächtigen Stelle um.
@export_range(0.5, 30.0, 0.5, "suffix:s") var search_seconds: float = 5.0
## Sieht er so lange niemanden, geht eine Laterne aus.
@export_range(0.5, 30.0, 0.5, "suffix:s") var lose_seconds: float = 4.0
## So nahe findet er einen auch im Gebüsch.
@export_range(0.0, 10.0, 0.5, "suffix:m") var finds_hidden_distance: float = 2.5
## Bändeli pro Person.
@export_range(1, 10) var bands: int = 3
## So lange steht er nach dem Schnappen da und freut sich.
@export_range(0.0, 15.0, 0.5, "suffix:s") var officer_pause_seconds: float = 5.0

## Steht er so nahe beim Bündel, kann man es nicht holen.
@export_range(0.0, 20.0, 0.5, "suffix:m") var guards_bundle_distance: float = 5.0

@export_group("Tempogefühl")
## So viel weiter wird der Blick beim Rennen.
@export_range(0.0, 30.0, 0.5, "suffix:°") var sprint_fov: float = 9.0
## So schnell wird der Blick weiter und wieder enger.
@export_range(0.5, 20.0, 0.5) var fov_speed: float = 4.0
## Trommelschläge pro Minute, wenn es ruhig, unruhig und ernst ist.
@export var drum_tempos: Array[float] = [0.0, 84.0, 138.0]
## Herzschläge pro Minute im Versteck.
@export_range(30.0, 200.0, 1.0) var heart_tempo: float = 96.0
## So nahe muss der Zöllner sein, damit man das Herz hört.
@export_range(1.0, 60.0, 1.0, "suffix:m") var heart_distance: float = 18.0
