# Eine Lichtung oder Weide im Wald: ein unregelmässig begrenztes Oval, in dem Gras statt Waldboden liegt. Streu-Schichten
# entscheiden selbst, ob sie dort wachsen (ScatterLayer.on_meadows) – Bäume und Farn nicht, Gras und Blumen schon.
class_name TerrainMeadow
extends Resource

## So breit ist der Übergang vom Wald zur Wiese (Anteil des Ovals).
const SOFT_EDGE: float = 0.12
## So stark schwankt der Rand (Anteil des Ovals).
const ROUGH_EDGE: float = 0.3

@export var name: String = ""
@export var center: Vector2 = Vector2.ZERO
## Halbe Breite (Ost–West) und halbe Länge (Nord–Süd) in Metern.
@export var extent: Vector2 = Vector2(30, 20)


## Wie stark der Punkt zur Wiese gehört (0 = draussen, 1 = mitten drin). edge_noise: Rauschen von −1 bis 1.
func amount_at(x: float, z: float, edge_noise: float) -> float:
	var reach: float = ((Vector2(x, z) - center) / extent).length()
	if reach > 1.0 + ROUGH_EDGE + SOFT_EDGE:
		return 0.0
	return 1.0 - smoothstep(1.0 - SOFT_EDGE, 1.0 + SOFT_EDGE, reach + edge_noise * ROUGH_EDGE)
