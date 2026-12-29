# Einstellungen für alle Texte in der Welt: über Figuren (FigureTextLayer) und an Dingen (WorldLabel).
# Datei: data/balancing/world_text.tres.
class_name WorldTextConfig
extends Resource

@export_group("Texte über Figuren")
## Weiter weg als das steht nichts mehr über einer Figur: weder Name noch Tätigkeit, «!» oder Sprechblase.
## Mass: vom Bahnhof (Start eines neuen Abenteuers) bis zu Herrn Gubler sind es 20 m.
@export_range(5.0, 100.0, 1.0, "suffix:m") var figure_distance: float = 22.0
## Näher als das steht auch, was die Figur gerade tut («backt Brot»). Weiter weg überdecken sich die Texte einer Gruppe sonst.
@export_range(0.0, 100.0, 1.0, "suffix:m") var activity_distance: float = 8.0
## So lange blendet ein Text ein und aus (am Rand der Sichtweite und hinter Wänden).
@export_range(0.05, 2.0, 0.05, "suffix:s") var fade_seconds: float = 0.2
## Schriftgrössen auf dem Bildschirm, gleich gross auf jede Entfernung.
@export_range(8, 40) var name_size: int = 13
@export_range(8, 40) var activity_size: int = 11
@export_range(8, 40) var speech_size: int = 13
## So breit wird eine Zeile in der Sprechblase höchstens.
@export_range(80.0, 600.0, 10.0, "suffix:px") var speech_width: float = 240.0
## Grösse des «!» über Leuten mit einer neuen Aufgabe.
@export_range(10, 80) var offer_size: int = 28

@export_group("Schrift an Dingen")
## Sichtweite von Schildern, Tafeln und Kisten: so viele Meter pro Meter Schrifthöhe. Eine 12 cm hohe Schrift sieht man mit 105
## also bis rund 13 m. Weiter weg wäre sie nur noch ein flimmernder Strich.
@export_range(20.0, 400.0, 5.0) var sign_reach: float = 105.0
