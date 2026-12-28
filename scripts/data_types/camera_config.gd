# Einstellungen der Third-Person-Kamera.
#
# Die eigentlichen Werte stehen in data/balancing/camera.tres (im Godot-Inspektor ändern).
# Standardwerte hier bewusst neutral, damit alle Werte sichtbar in der .tres-Datei stehen.
# Im Fenster «Steuerung» macht man die Empfindlichkeit schneller oder langsamer (Faktor) und kehrt hoch/runter um: Controls.
#
# Benutzt von: scripts/player/camera_rig.gd
class_name CameraConfig
extends Resource

@export_group("Abstand")
## Startabstand der Kamera zur Figur.
@export_range(0.0, 20.0, 0.1, "suffix:m") var distance: float = 0.0
## Kleinster Abstand beim Hineinzoomen (Mausrad).
@export_range(0.0, 20.0, 0.1, "suffix:m") var min_distance: float = 0.0
## Grösster Abstand beim Herauszoomen.
@export_range(0.0, 30.0, 0.1, "suffix:m") var max_distance: float = 0.0
## Wie viel ein Mausrad-Schritt zoomt.
@export_range(0.0, 5.0, 0.1, "suffix:m") var zoom_step: float = 0.0
## Wie weich der Zoom nachzieht. Höher = schneller.
@export_range(0.0, 50.0, 0.5) var zoom_smoothing: float = 0.0
## Höhe des Blickpunkts über den Füssen der Figur (ungefähr Kopfhöhe).
@export_range(0.0, 3.0, 0.05, "suffix:m") var height: float = 0.0
## Dasselbe beim Tauchen (die Figur liegt dann waagrecht).
@export_range(0.0, 3.0, 0.05, "suffix:m") var diving_height: float = 0.0

@export_group("Blickwinkel")
## Neigung beim Start. Negativ = Kamera schaut von oben auf die Figur.
@export_range(-89.0, 89.0, 1.0, "suffix:°") var start_pitch_deg: float = 0.0
## Steilster Blick von oben.
@export_range(-89.0, 89.0, 1.0, "suffix:°") var min_pitch_deg: float = 0.0
## Flachster Blick von unten.
@export_range(-89.0, 89.0, 1.0, "suffix:°") var max_pitch_deg: float = 0.0

@export_group("Empfindlichkeit")
## Drehung pro Pixel Mausbewegung.
@export_range(0.0, 1.0, 0.01, "suffix:°/px") var mouse_sensitivity: float = 0.0
## Drehung pro Sekunde bei voll ausgelenktem rechtem Gamepad-Stick.
@export_range(0.0, 500.0, 1.0, "suffix:°/s") var gamepad_sensitivity: float = 0.0

@export_group("Nachführen")
## Wie weich die Kamera der Figur folgt. Höher = direkter, tiefer = «schwebender».
@export_range(0.0, 50.0, 0.5) var follow_smoothing: float = 0.0

@export_group("Bauen")
## Im Baumodus rückt die Kamera so weit nach rechts, damit die Figur die Vorschau nicht verdeckt.
@export_range(0.0, 3.0, 0.1, "suffix:m") var build_shoulder_offset: float = 0.0
## Dasselbe mit offener Karte: Sie liegt rechts, die Figur läuft links daneben.
@export_range(0.0, 5.0, 0.1, "suffix:m") var map_shoulder_offset: float = 1.8
