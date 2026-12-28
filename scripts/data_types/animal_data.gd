# Eine Tierart: Modell, Tempo und Verhalten. Dateien in data/animals/.
#
# Wo Tiere leben und wie viele, steht in der Welt (Knoten AnimalHerd). Tiere sind Teil der Landschaft: Jedes Programm
# bewegt seine eigenen, sie werden weder gespeichert noch übers Netz geschickt.
class_name AnimalData
extends Resource

enum Home {
	LAND,   ## geht auf dem Boden
	WATER,  ## schwimmt auf dem See
	SKY,    ## kreist in der Luft
}
enum Fright {
	RUN,     ## rennt weg
	FLY,     ## fliegt an einen anderen Ort
	FREEZE,  ## bleibt sitzen und zeigt «rest» (Igel rollt sich ein)
}

@export var id: String = ""
@export var display_name: String = ""
## Wissenswertes fürs Naturkunde-Album, sichtbar nach dem ersten Foto.
@export_multiline var fact: String = ""
@export var model: PackedScene
@export var home: Home = Home.LAND

@export_group("Tempo")
## Meter pro Sekunde.
@export var walk_speed: float = 0.8
@export var run_speed: float = 4.0
## Weg pro Durchlauf der Geh- und Rennbewegung (Meter; steht beim Bauen des Modells in der Ausgabe).
@export var walk_stride: float = 0.6
@export var run_stride: float = 1.8
## Steiler geht das Tier nicht (Grad).
@export var max_slope: float = 32.0

@export_group("Alltag")
## Was das Tier zwischen zwei Spaziergängen tut: Bewegung → wie oft (Gewicht). Bewegungen: idle, eat, rest, wag, stand, swim.
@export var pastimes: Dictionary[StringName, float] = {&"idle": 1.0, &"eat": 2.0}
## Kürzeste und längste Dauer einer solchen Beschäftigung (Sekunden).
@export var pause_seconds: Vector2 = Vector2(5, 14)
## Wie oft es dazwischen ruft (0 = nie, 1 = jedes Mal).
@export_range(0, 1) var call_chance: float = 0.15
## Nur zu diesen Spielstunden zu sehen (gleiche Werte = immer).
@export_range(0, 24, 1, "suffix:Uhr") var from_hour: int = 0
@export_range(0, 24, 1, "suffix:Uhr") var to_hour: int = 0

@export_group("Verhalten zu Menschen")
## Näher lässt es niemanden heran (Meter; 0 = zahm). Wer stillsteht, darf auf die halbe Distanz heran.
@export var shy_distance: float = 0.0
@export var fright: Fright = Fright.RUN
## So weit flüchtet es (Meter).
@export var flight_distance: float = 14.0
## Zahme Tiere: Bewegung, wenn jemand in der Nähe ist (leer = nichts), und wie nah.
@export var greet_move: StringName = &""
@export var greet_distance: float = 0.0
## Halbe Breite des Körpers, durch den man nicht hindurchgehen kann (0 = kein Hindernis).
@export var body_radius: float = 0.0
@export var body_height: float = 0.0
## Zahme Tiere: Das ruft es, wenn man es streichelt, z. B. «Muh!» (leer = lässt sich nicht streicheln).
@export var pet_text: String = ""
## Streicheln nur, wenn es der eigene Hof oder Stall erlaubt hat (Pferde, siehe HorseManners).
@export var needs_permission: bool = false
## Geräusch, wenn es sich anders bewegt (ID aus data/sounds/, z. B. «cowbell»), und wie oft.
@export var sound: StringName = &""
@export_range(0.0, 1.0, 0.05) var sound_chance: float = 0.7

@export_group("Spuren")
## Abdruck im weichen Boden (−1 = keiner), Grösse eines Abdrucks und Abstand zwischen zwei Abdrücken (Meter).
@export_enum("keine:-1", "Hund:2", "Fuchs:3", "Huf:4", "Vogel:5") var track: int = -1
@export var track_size: float = 0.08
@export var track_step: float = 0.3

@export_group("Luft")
## Flughöhe über dem Boden (Meter): kreisende Vögel und Bogen beim Auffliegen.
@export var fly_height: float = 6.0
