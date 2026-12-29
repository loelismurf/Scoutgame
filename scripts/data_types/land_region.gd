# Eine Gegend des offenen Landes, z. B. Seenland oder Hochalpen: wie hoch die Hügel sind, wie viel Wald, wie viele Seen und Dörfer es
# gibt und welche Bäume dort wachsen. Dateien: data/world/regions/. Verteilt werden die Gegenden in LandRegions.
class_name LandRegion
extends Resource

## Art der Gegend, z. B. «Seenland».
@export var display_name: String = ""
## Ein, zwei Sätze, die beim ersten Betreten erscheinen.
@export_multiline var description: String = ""
## Eigenname: Anfang × Ende, z. B. «Blau» + «weiher».
@export var name_starts: PackedStringArray = []
@export var name_ends: PackedStringArray = []

@export_group("Gelände")
## So hoch und tief gehen die Hügel.
@export_range(0.0, 200.0, 1.0, "suffix:m") var hill_amplitude: float = 42.0
## So hoch liegt die ganze Gegend, die Hügel gehen von hier aus hinauf und hinunter. Ab 110 m liegt Schnee (WorldData.snow_height).
@export_range(-20.0, 200.0, 1.0, "suffix:m") var ground_height: float = 20.0
## Goldene Kornfelder und trockene Wiesen: 0 = keine, 1 = auf der Hälfte des offenen Landes.
@export_range(0.0, 1.0, 0.05) var golden_fields: float = 0.0

@export_group("Wald")
## Kleiner = mehr Wald (−0.4: fast überall, 0.4: fast keiner).
@export_range(-1.0, 1.0, 0.01) var forest_threshold: float = 0.02
## Diese Bäume wachsen hier. Mehrmals derselbe = häufiger. Leer = die Mischung aus dem Tannental.
@export var trees: Array[PackedScene] = []

@export_group("Dörfer und Seen")
## Anteil der Felder mit Dorf, wo viele Leute wohnen, und wo es einsam ist (wie in WildlandData).
@export_range(0.0, 1.0, 0.01) var village_chance: float = 0.95
@export_range(0.0, 1.0, 0.01) var lonely_chance: float = 0.35
@export_range(0.0, 1.0, 0.01) var lake_chance: float = 0.6
@export var lake_radius: Vector2 = Vector2(32, 62)
