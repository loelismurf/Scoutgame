# Wie Röcke schwingen (ClothSway). Datei: data/balancing/cloth_sway.tres. Alle Längen in Metern am Saum.
class_name ClothSwayConfig
extends Resource

## So weit drückt der Wind den Saum weg.
@export_range(0.0, 0.2, 0.005) var wind: float = 0.045
## So weit bleibt der Saum pro m/s beim Gehen zurück.
@export_range(0.0, 0.1, 0.002) var drag: float = 0.022
## Weiter schwingt der Saum nie aus.
@export_range(0.0, 0.3, 0.01) var most: float = 0.12
## Steif = kehrt schnell zurück (kleiner = schwerer, träger Stoff).
@export_range(5.0, 200.0, 1.0) var stiffness: float = 46.0
## Dämpfung (kleiner = schwingt länger nach).
@export_range(0.5, 30.0, 0.5) var damping: float = 5.0
## Kleine Wellen im Stoff: in Ruhe und zusätzlich je Meter Auslenkung.
@export_range(0.0, 0.05, 0.001) var flutter: float = 0.004
@export_range(0.0, 0.5, 0.01) var flutter_from_sway: float = 0.10
## So weit geht der Saum beim schnellen Drehen und beim Fallen auf.
@export_range(0.0, 0.05, 0.001) var spin_flare: float = 0.010
@export_range(0.0, 0.05, 0.001) var fall_flare: float = 0.012
## So dick rechnet der Stoff das Bein (Halbmesser an Hüfte, Knie und Fuss). Kleiner = Haut kann durchschauen, grösser = Rock steht ab.
@export var leg_thickness: PackedFloat32Array = [0.105, 0.100, 0.065]
## So viel weiter hinten wird die kurze Hose unter dem Rock gezeichnet. Kleiner = sie kann durch den Rock stechen.
@export_range(0.0, 0.2, 0.01) var shorts_behind: float = 0.08
