# Bewegungs- und Interaktionswerte der Spielerfigur.
#
# Die eigentlichen Werte stehen in data/balancing/player.tres und werden dort im Godot-Inspektor
# geändert – nicht hier im Code. Die Standardwerte unten sind deshalb bewusst 0 (neutral):
# So landen alle Werte sichtbar in der .tres-Datei und in Git.
#
# Benutzt von: scripts/player/player.gd
class_name PlayerConfig
extends Resource

@export_group("Bewegung")
## Gehgeschwindigkeit in Metern pro Sekunde.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var walk_speed: float = 0.0
## Geschwindigkeit beim Rennen (Taste Shift halten).
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var sprint_speed: float = 0.0
## Wie schnell die Figur auf dem Boden auf Zielgeschwindigkeit kommt. Höher = direkter.
@export_range(0.0, 200.0, 0.5, "suffix:m/s²") var ground_acceleration: float = 0.0
## Wie schnell die Figur auf dem Boden anhält, wenn man loslässt.
@export_range(0.0, 200.0, 0.5, "suffix:m/s²") var ground_deceleration: float = 0.0
## Lenkbarkeit in der Luft. Klein = man fliegt eher «wie geworfen».
@export_range(0.0, 200.0, 0.5, "suffix:m/s²") var air_acceleration: float = 0.0
## Wie schnell sich die Figur in Laufrichtung dreht. Höher = schneller.
@export_range(0.0, 50.0, 0.5) var turn_speed: float = 0.0

@export_group("Bergauf")
## Ab dieser Steigung in Laufrichtung wird die Figur langsamer.
@export_range(0.0, 60.0, 1.0, "suffix:°") var uphill_from_degrees: float = 60.0
## Ab dieser Steigung ist sie am langsamsten.
@export_range(1.0, 60.0, 1.0, "suffix:°") var uphill_full_degrees: float = 60.0
## Tempo am steilsten Hang, verglichen mit dem flachen Boden (1 = gleich schnell).
@export_range(0.1, 1.0, 0.05) var uphill_speed_factor: float = 1.0

@export_group("Klettern")
## Tempo auf Leitern. Unter 3 m/s bleiben, sonst sieht das Klettern wie ein Sprung aus.
@export_range(0.0, 3.0, 0.1, "suffix:m/s") var climb_speed: float = 0.0

@export_group("Springen")
## Startgeschwindigkeit nach oben. 5 m/s ergeben bei normaler Schwerkraft ca. 1,25 m Sprunghöhe.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var jump_velocity: float = 0.0
## «Kojotenzeit»: So lange nach dem Verlassen einer Kante darf man noch springen.
@export_range(0.0, 0.5, 0.01, "suffix:s") var coyote_time: float = 0.0
## Wird Springen kurz vor der Landung gedrückt, zählt der Druck noch so lange.
@export_range(0.0, 0.5, 0.01, "suffix:s") var jump_buffer_time: float = 0.0

@export_group("Schwimmen und Tauchen")
## So tief liegen die Füsse unter dem Wasserspiegel, wenn die Figur an der Oberfläche schwimmt. Ist es seichter, geht sie.
@export_range(0.5, 1.6, 0.01, "suffix:m") var float_depth: float = 1.35
## Tempo an der Oberfläche.
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var swim_speed: float = 0.0
## Waagrechtes Tempo unter Wasser.
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var dive_speed: float = 0.0
## Mit gedrückter Renntaste ist die Figur im Wasser so viel schneller.
@export_range(1.0, 3.0, 0.05) var swim_sprint_factor: float = 1.0
## Tempo beim Ab- und Auftauchen. Unter 3 m/s bleiben, sonst sieht es wie ein Sprung aus.
@export_range(0.0, 3.0, 0.1, "suffix:m/s") var dive_vertical_speed: float = 0.0
## Auftrieb: So schnell steigt die Figur unter Wasser von selbst.
@export_range(0.0, 2.0, 0.05, "suffix:m/s") var buoyancy: float = 0.0
## Wie schnell die Figur im Wasser auf Tempo kommt und anhält. Klein = sie gleitet länger.
@export_range(0.0, 50.0, 0.5, "suffix:m/s²") var water_acceleration: float = 0.0
## Absprung aus dem Wasser auf einen Steg oder ein Boot (nur, wenn die Figur dagegen schwimmt).
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var water_jump_velocity: float = 0.0
## So lange reicht der Atem unter Wasser. Danach steigt die Figur von selbst auf – sonst passiert nichts.
@export_range(1.0, 300.0, 1.0, "suffix:s") var breath_seconds: float = 30.0
## So lange dauert es an der Luft, bis der Atem wieder ganz voll ist.
@export_range(0.5, 60.0, 0.5, "suffix:s") var breath_recovery_seconds: float = 5.0
## War der Atem leer, braucht es mindestens diesen Anteil, bevor man wieder abtauchen kann.
@export_range(0.0, 1.0, 0.05) var breath_needed_share: float = 0.0
## Unter diesem Anteil blinkt die Atemanzeige.
@export_range(0.0, 1.0, 0.05) var breath_warning_share: float = 0.0

@export_group("Interaktion")
## Radius um die Figur, in dem interaktive Objekte erkannt werden.
@export_range(0.0, 5.0, 0.1, "suffix:m") var interaction_radius: float = 0.0
## Bis zu dieser Grösse bekommt das Objekt, das man benutzen kann, einen hellen Umriss.
@export_range(0.0, 20.0, 0.5, "suffix:m") var outline_max_size: float = 0.0

@export_group("Sicherheit")
## So tief unter dem Gelände (Meter, negativ) gilt die Figur als aus der Welt gefallen und kommt zum Startpunkt zurück.
@export_range(-500.0, 0.0, 1.0, "suffix:m") var fall_reset_height: float = 0.0

@export_group("Bauen")
## Werkzeug in der Hand nach dem Aufstellen eines Gebäudes, falls es im Rucksack ist.
@export var build_tool: ItemData
## So lange hämmert die Figur danach.
@export_range(0.0, 5.0, 0.1, "suffix:s") var build_seconds: float = 1.4
