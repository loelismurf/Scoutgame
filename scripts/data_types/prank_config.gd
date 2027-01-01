# Werte für alle Streiche (E-174): data/balancing/pranks.tres. Die einzelnen Streiche stehen in data/pranks/.
class_name PrankConfig
extends Resource

@export_group("Haustür")
## So nahe muss man an der Tür stehen.
@export_range(1.0, 10.0, 0.5, "suffix:m") var door_reach: float = 3.5
## So lange hat ein Haus nach einem Streich Ruhe.
@export_range(0.0, 3600.0, 10.0, "suffix:s") var rest_seconds: float = 180.0
## XP für jeden Streich, auch wenn man erwischt wird. Wiederholungen zählen weniger (progression.tres, repeat_xp_factors).
@export_range(0, 200) var reward_xp: int = 15
## Nach so langer Zeit ist vergessen, dass man erwischt wurde.
@export_range(0.0, 3600.0, 10.0, "suffix:s") var forget_seconds: float = 300.0

@export_group("Bewohner")
## Wer herauskommen kann.
@export var residents: Array[NpcData] = []
## Steht dieselbe Figur schon so nahe im Dorf, kommt jemand anders heraus.
@export_range(0.0, 300.0, 10.0, "suffix:m") var same_person_distance: float = 80.0
## So lange schaut er sich vor der Tür um.
@export_range(1.0, 30.0, 0.5, "suffix:s") var look_seconds: float = 6.0
## So weit dreht er sich dabei nach links und rechts.
@export_range(0.0, 180.0, 5.0, "suffix:°") var look_degrees: float = 75.0
## So weit sieht er.
@export_range(5.0, 100.0, 1.0, "suffix:m") var sight_distance: float = 30.0
## Halber Winkel des Blickfelds.
@export_range(10.0, 180.0, 5.0, "suffix:°") var sight_half_angle: float = 50.0
## So lange muss er einen sehen, bis er sicher ist.
@export_range(0.05, 5.0, 0.05, "suffix:s") var notice_seconds: float = 0.5
## So lange ruft er, bevor er losrennt: die Zeit, um zu reagieren.
@export_range(0.0, 5.0, 0.1, "suffix:s") var shout_seconds: float = 0.8
## Tempo, solange er frisch ist. Die Spielfigur rennt 7 m/s (player.tres).
@export_range(1.0, 15.0, 0.1, "suffix:m/s") var run_speed: float = 7.7
## So lange hält er dieses Tempo durch.
@export_range(0.0, 30.0, 0.5, "suffix:s") var fresh_seconds: float = 5.0
## Danach geht ihm die Puste aus.
@export_range(1.0, 15.0, 0.1, "suffix:m/s") var tired_speed: float = 5.4
## Auf diese Entfernung wird man erwischt.
@export_range(0.5, 4.0, 0.1, "suffix:m") var catch_distance: float = 1.5
## Sieht er einen so lange nicht mehr, gibt er auf.
@export_range(0.5, 30.0, 0.5, "suffix:s") var lose_seconds: float = 3.0
## Länger rennt er auf keinen Fall.
@export_range(1.0, 120.0, 1.0, "suffix:s") var give_up_seconds: float = 16.0
## Weiter rennt er nicht von seiner Tür weg.
@export_range(5.0, 300.0, 5.0, "suffix:m") var leash: float = 60.0
## Tempo auf dem Heimweg.
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var walk_speed: float = 2.6
## Spätestens nach dieser Zeit ist er wieder im Haus.
@export_range(1.0, 120.0, 1.0, "suffix:s") var home_seconds: float = 30.0
## So lange wischt er auf, was vor der Tür liegt.
@export_range(0.0, 20.0, 0.5, "suffix:s") var clean_seconds: float = 3.0
## Bleibt man so nahe an der Tür und wird trotzdem nicht gesehen, ist es ein Meisterstreich.
@export_range(1.0, 60.0, 1.0, "suffix:m") var brave_distance: float = 14.0

@export_group("Was die Bewohner sagen")
@export var lines_come_out: Array[String] = []
@export var lines_spotted: Array[String] = []
@export var lines_caught: Array[String] = []
@export var lines_lost: Array[String] = []
@export var lines_unseen: Array[String] = []

@export_group("Mitspieler")
## So nahe muss man an der anderen Person sein.
@export_range(0.5, 10.0, 0.5, "suffix:m") var friend_reach: float = 3.0
## So weit neben ihrer Blickrichtung muss man stehen (180 = genau hinter ihr). Sonst sieht sie einen kommen.
@export_range(0.0, 180.0, 5.0, "suffix:°") var behind_degrees: float = 100.0
## So lange hängt der Scherz höchstens an ihr.
@export_range(10.0, 3600.0, 10.0, "suffix:s") var wear_seconds: float = 180.0
## Nach dieser Zeit merkt sie, dass etwas nicht stimmt.
@export_range(0.0, 3600.0, 5.0, "suffix:s") var tell_seconds: float = 25.0
## So lange hat sie danach Ruhe.
@export_range(0.0, 3600.0, 10.0, "suffix:s") var friend_rest_seconds: float = 300.0
## Nach so vielen Metern bimmelt eine Glocke am Rücken.
@export_range(0.1, 10.0, 0.1, "suffix:m") var ring_every: float = 1.3
