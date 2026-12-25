# Eine Sorte Kleinkram am Boden: Grasbüschel, Klee, Blümchen, Kiesel, Zweige, Laub. Dateien in data/world/cover/.
# Zehntausende Stück liegen rund um die Kamera; die Grafikkarte stellt sie selbst auf (GroundCover, ground_cover.gdshader).
class_name CoverLayer
extends Resource

## Form, gebaut in CoverMeshes.
enum Shape { GRASS, GRASS_SIMPLE, CLOVER, FLOWER, PEBBLE, TWIG, LEAF, GRASS_SHORT }

@export var shape: Shape = Shape.GRASS
## Stück pro Quadratmeter bei voller Bewuchs-Dichte.
@export_range(0.05, 40.0, 0.05) var per_square_meter: float = 4.0
## Bis zu diesem Anteil der Sichtweite des Kleinkrams (GraphicsProfile.cover_distance) ist die Sorte zu sehen.
@export_range(0.05, 1.0, 0.01) var reach: float = 0.5
@export var size: Vector2 = Vector2(0.8, 1.2)
@export_group("Wo")
## Wie gern sie wächst oder liegt: auf Wiese, im Wald und auf steinigem Boden (Wegrand, Ufer, Fels).
@export_range(0.0, 1.0, 0.01) var in_meadow: float = 1.0
@export_range(0.0, 1.0, 0.01) var in_forest: float = 0.0
@export_range(0.0, 1.0, 0.01) var on_stones: float = 0.0
## 0 = gleichmässig verteilt, 1 = nur in Flecken.
@export_range(0.0, 1.0, 0.01) var patchiness: float = 0.0
@export_group("Aussehen")
@export var color_a: Color = Color(0.35, 0.5, 0.18)
@export var color_b: Color = Color(0.5, 0.6, 0.24)
## Farbe der Blüten (nur Blümchen); jede Pflanze wählt eine.
@export var petals: PackedColorArray = []
## Wächst in ungemähten Wiesen höher (1 = bis doppelt so hoch).
@export_range(0.0, 2.0, 0.01) var grows_tall: float = 0.0
## Ausschlag im Wind und wie stark sie vor Füssen ausweicht (Meter).
@export_range(0.0, 0.5, 0.01) var sway: float = 0.0
