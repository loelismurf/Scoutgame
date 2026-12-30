# Werte für Angeln, Bogenschiessen und Musik (data/balancing/leisure.tres).
class_name LeisureConfig
extends Resource

@export_group("Angeln")
@export var rod: ItemData
## So weit vor der Figur landet der Schwimmer höchstens.
@export_range(2.0, 20.0, 0.5, "suffix:m") var cast_distance: float = 7.0
@export_range(0.2, 3.0, 0.1, "suffix:m") var min_water_depth: float = 0.6
## Höher über dem Wasser kann man nicht angeln.
@export_range(0.5, 10.0, 0.5, "suffix:m") var max_bank_height: float = 3.0
## Bis zum Biss dauert es (von – bis Sekunden).
@export var bite_wait: Vector2 = Vector2(3.0, 11.0)
## So lange kann man anschlagen.
@export_range(0.3, 5.0, 0.1, "suffix:s") var bite_seconds: float = 1.6
## Schnur einholen (Taste halten): Spannung steigt so schnell; loslassen: sie sinkt so schnell (Anteil pro Sekunde).
@export_range(0.1, 2.0, 0.05) var tension_rise: float = 0.55
@export_range(0.1, 2.0, 0.05) var tension_fall: float = 0.7
## Zug des stärksten Fischs, in Stössen.
@export_range(0.0, 2.0, 0.05) var fish_pull: float = 0.75
## Der gute Bereich der Spannung: Darin kommt der Fisch näher.
@export var good_tension: Vector2 = Vector2(0.3, 0.8)
## So viele Sekunden im guten Bereich braucht es bis zum Fang (starke Fische: doppelt so viele).
@export_range(1.0, 20.0, 0.5, "suffix:s") var land_seconds: float = 3.5
## So lange darf die Schnur ganz locker sein, bevor der Fisch davonschwimmt.
@export_range(0.5, 10.0, 0.5, "suffix:s") var slack_seconds: float = 2.5

@export_group("Bogenschiessen")
@export var bow: ItemData
@export_range(1, 20) var arrows: int = 6
## Punkte: Abstand von der Mitte (Meter) → Punkte, von innen nach aussen. Gleich wie die Farben der Scheibe.
@export var ring_radii: PackedFloat32Array = PackedFloat32Array([0.11, 0.24, 0.36, 0.475, 0.58])
@export var ring_points: PackedInt32Array = PackedInt32Array([10, 8, 6, 4, 1])
## So lange dauert es, bis der Bogen ganz gespannt ist.
@export_range(0.2, 3.0, 0.1, "suffix:s") var draw_seconds: float = 0.9
## Zittern der Hand (Meter auf der Scheibe), und nach wie vielen Sekunden Halten es stärker wird.
@export_range(0.0, 0.5, 0.01, "suffix:m") var sway: float = 0.09
@export_range(0.5, 10.0, 0.5, "suffix:s") var steady_seconds: float = 2.0
## So viel tiefer landet ein Pfeil, der kaum gespannt war.
@export_range(0.0, 3.0, 0.1, "suffix:m") var weak_shot_drop: float = 1.2
@export_range(0, 60) var good_round: int = 36
@export_range(0, 100) var archery_xp: int = 15

@export_group("Musik")
@export var guitar: ItemData
## So genau muss man treffen: gut und noch gezählt (Sekunden daneben).
@export_range(0.02, 0.5, 0.01, "suffix:s") var hit_window: float = 0.17
@export_range(0.02, 0.5, 0.01, "suffix:s") var perfect_window: float = 0.07
## Anteil getroffener Töne, ab dem ein Lied gelungen ist (zählt für Aufgaben).
@export_range(0.1, 1.0, 0.05) var song_done_from: float = 0.6
## Anteil getroffener Töne, ab dem man ein Lied kann (zählt als gelernt, z. B. für das Rondo und Abzeichen).
@export_range(0.1, 1.0, 0.05) var song_learned_from: float = 0.9
## Dieses Liederbuch braucht es, um mit Griffen zu spielen. Wann es zu haben ist, steht beim Gegenstand (needs_stat).
@export var songbook: ItemData
## Mit Griffen gibt es so viel mal mehr Erfahrung.
@export_range(1.0, 5.0, 0.1) var advanced_xp_factor: float = 1.5
## Beim Anschlagen aller Saiten klingen sie so kurz nacheinander.
@export_range(0.0, 0.2, 0.005, "suffix:s") var strum_spread: float = 0.02
## Mit der Maus über so viele Saiten streichen gilt als Anschlag aller Saiten.
@export_range(2, 6) var strum_strings: int = 4
## So viele Griffe liegen beim freien Spielen bereit (die ersten aus tools/songs/griffe.txt).
@export_range(1, 8) var free_chords: int = 8
## So viel leiser spielt die Melodie mit, wenn man die Griffe spielt. Sie klingt nur zu getroffenen Anschlägen.
@export_range(-40.0, 0.0, 1.0, "suffix:dB") var melody_db: float = -9.0
## So stark verstimmt klingt eine falsch gespielte Saite (Halbtöne).
@export_range(0.0, 2.0, 0.05) var wrong_detune: float = 0.7


func points_for(offset: Vector2) -> int:
	for index: int in ring_radii.size():
		if offset.length() <= ring_radii[index]:
			return ring_points[index]
	return 0


func points_of_round(hits: PackedVector2Array) -> int:
	var total: int = 0
	for hit: Vector2 in hits:
		total += points_for(hit)
	return total
