# Lichtkegel einer Lampe, die man in der Hand trägt (ItemData.beam, z. B. data/items/taschenlampe.tres).
class_name LightBeamData
extends Resource

@export var color: Color = Color(1.0, 0.95, 0.85)
## Helligkeit.
@export_range(0.0, 50.0, 0.5) var energy: float = 8.0
## So weit reicht das Licht (Meter).
@export_range(1.0, 100.0, 1.0) var reach: float = 28.0
## Halbe Öffnung des Kegels (Grad).
@export_range(5.0, 80.0, 1.0) var angle: float = 28.0
## Höher = heller in der Mitte, weicher am Rand.
@export_range(0.1, 5.0, 0.1) var softness: float = 0.9
## So viel zeigt der Kegel nach unten, damit er den Weg trifft (Grad).
@export_range(0.0, 45.0, 1.0) var tilt: float = 9.0
## Werfen Dinge im Lichtkegel Schatten? (nur bei der eigenen Lampe)
@export var has_shadows: bool = true
