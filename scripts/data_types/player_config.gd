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
