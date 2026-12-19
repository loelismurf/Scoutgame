# Beschreibt eine Spielwelt vollständig in Daten: Grösse, Zonen, Gelände, Wege, Pflanzen.
# Datei: data/world/tannental.tres. Aus diesen Werten berechnet das Spiel beim Laden einer Zone Boden,
# Wege, Bäche und Bewuchs (TerrainSampler, ZoneBuilder). Von Hand gesetzte Gebäude liegen in den
# Zonen-Szenen (zone_scene_pattern).
class_name WorldData
extends Resource

@export_group("Grösse und Zonen")
## Kantenlänge der spielbaren Welt (quadratisch, Mittelpunkt bei 0/0).
@export var size: float = 1024.0
## Kantenlänge einer Zone. Zonen werden einzeln geladen und entladen.
@export var zone_size: float = 256.0
## Abstand der Geländepunkte in einer geladenen Zone (kleiner = feiner, mehr Dreiecke).
@export var grid_step: float = 4.0
## Abstand der Geländepunkte in der Fernansicht (immer geladen).
@export var far_grid_step: float = 32.0
## So viele Zonen ragt die Fernlandschaft (Berge am Horizont) über die Welt hinaus.
@export var far_ring_zones: int = 3
## Pfad der Zonen-Szenen mit Gebäuden; {x} und {z} werden durch die Zonennummer ersetzt.
@export var zone_scene_pattern: String = "res://scenes/world/tannental/zone_{x}_{z}.tscn"

@export_group("Gelände")
@export var base_height: float = 0.0
@export var noise: FastNoiseLite
@export_range(0.0, 50.0, 0.1, "suffix:m") var noise_amplitude: float = 3.0
@export var ramps: Array[TerrainRamp] = []
@export var hills: Array[TerrainHill] = []
@export var pads: Array[TerrainPad] = []
@export var paths: Array[TerrainPath] = []
## Material des Bodens. Heute: Vertex-Farben aus der Palette; später austauschbar (Texturen).
@export var terrain_material: Material
## Material für Bäche und Seen.
@export var water_material: Material

@export_group("Bodenfarben (Felder der Palette)")
@export var ground_swatch: StringName = &"gras"
@export var forest_floor_swatch: StringName = &"gras_dunkel"
@export var high_ground_swatch: StringName = &"gras_trocken"
@export var steep_swatch: StringName = &"stein"
@export var shore_swatch: StringName = &"sand"
@export var snow_swatch: StringName = &"schnee"
## Ab dieser Höhe beginnt trockenes Gras.
@export var high_ground_height: float = 35.0
## Ab dieser Höhe liegt Schnee (Berggipfel am Horizont).
@export var snow_height: float = 110.0
## Ab diesem Winkel zeigt sich Fels.
@export_range(0.0, 90.0, 1.0, "suffix:°") var steep_angle: float = 38.0
## Bodenfarbe «Wald» dort, wo diese Streu-Schicht wächst (Name), damit Waldboden dunkler wirkt.
@export var forest_layer_name: String = ""

@export_group("Bewuchs")
@export var scatter_layers: Array[ScatterLayer] = []


## Anzahl Zonen pro Richtung.
func zone_count() -> int:
	return int(round(size / zone_size))


## Zone (Spalte x, Zeile z) für einen Punkt; ausserhalb der Welt wird auf den Rand begrenzt.
func zone_of(position: Vector3) -> Vector2i:
	var count: int = zone_count()
	var half: float = size * 0.5
	return Vector2i(clampi(int(floor((position.x + half) / zone_size)), 0, count - 1),
		clampi(int(floor((position.z + half) / zone_size)), 0, count - 1))


## Fläche einer Zone (x, z, Breite, Tiefe) – auch für Zonen ausserhalb der Welt (Fernlandschaft).
func zone_rect(zone: Vector2i) -> Rect2:
	var half: float = size * 0.5
	return Rect2(zone.x * zone_size - half, zone.y * zone_size - half, zone_size, zone_size)
