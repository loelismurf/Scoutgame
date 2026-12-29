# Eine Streu-Schicht: verteilt viele gleiche Objekte (Bäume, Büsche, Gras, Steine) zufällig, aber immer
# gleich (fester Startwert) in einem Bereich. Gezeichnet als MultiMesh – tausende Objekte, wenige Draw Calls.
#
# Jede Szene darf eine Palette-Szene (PaletteMesh-Formen) oder später ein echtes Modell (.glb/.tscn mit eigenen
# Materialien) sein – die Schicht übernimmt beides.
class_name ScatterLayer
extends Resource

enum OnMeadows {
	ALSO,   ## wächst überall, auch auf Lichtungen
	NEVER,  ## nicht auf Lichtungen (Bäume, Büsche, Farn)
	ONLY,   ## nur auf Lichtungen (Weideblumen)
}

enum InWildland {
	NO,        ## nur im Tannental (im Bereich «area»)
	FOREST,    ## im offenen Land in den Wäldern
	OPEN,      ## im offenen Land ausserhalb der Wälder
	ANYWHERE,  ## im offenen Land überall
}

@export var name: String = ""
## Eine oder mehrere Szenen; pro Platz wird zufällig eine gewählt (z. B. Tannen und Laubbäume gemischt).
@export var scenes: Array[PackedScene] = []
## Bereich, in dem gestreut wird (x, z, Breite, Tiefe).
@export var area: Rect2 = Rect2(-50, -50, 100, 100)
## Durchschnittlicher Abstand zwischen zwei Objekten. Kleiner = dichter.
@export_range(0.5, 100.0, 0.1, "suffix:m") var spacing: float = 8.0
## Unregelmässiger Rand: nur dort streuen, wo das Rauschen über diesem Wert liegt (−1 = überall).
@export_range(-1.0, 1.0, 0.01) var noise_threshold: float = -1.0
@export_range(0.1, 5.0, 0.01) var min_scale: float = 0.8
@export_range(0.1, 5.0, 0.01) var max_scale: float = 1.2
## Stammradius für die Kollision (0 = man läuft hindurch, z. B. Gras).
@export_range(0.0, 2.0, 0.01, "suffix:m") var collision_radius: float = 0.0
## Abstand zu Wegen, Bächen und ebenen Flächen (Orten), der frei bleibt.
@export_range(0.0, 50.0, 0.5, "suffix:m") var clearance: float = 3.0
## Hält Abstand zu den ebenen Flächen der Orte (Bäume, Büsche). Aus für Gras und Blumen.
@export var avoids_pads: bool = true
## So weit herum wachsen kein Farn, Gras und Unterholz, damit man das Objekt findet (0 = egal). Bäume und Steine stehen trotzdem dort.
@export_range(0.0, 5.0, 0.1, "suffix:m") var keeps_free: float = 0.0
## Nicht auf steileren Hängen als diesem Winkel.
@export_range(0.0, 90.0, 1.0, "suffix:°") var max_slope: float = 35.0
## Wächst auch über der Schneegrenze (WorldData.snow_height). Aus für Gras, Blumen, Farn und Pilze.
@export var grows_in_snow: bool = true
## Wächst die Schicht auf Lichtungen und Weiden (WorldData.meadows)?
@export var on_meadows: OnMeadows = OnMeadows.ALSO
## Dichte richtet sich nach dem Grafikprofil (Gras, Blumen). Bäume: aus, damit Kollision überall gleich ist.
@export var follows_vegetation_setting: bool = false
## Sichtweite in Metern (0 = Sichtweite des Grafikprofils).
@export_range(0.0, 2000.0, 1.0, "suffix:m") var visibility_distance: float = 0.0
@export var seed: int = 1
## Abbauen und Nachwachsen (Bäume, Steine). Leer = reine Kulisse. Jede Schicht braucht dann einen eigenen «seed».
@export var harvest: HarvestData

## Wächst die Schicht auch im offenen Land rund ums Tannental?
@export var in_wildland: InWildland = InWildland.NO
## Im offenen Land wachsen statt der eigenen «scenes» die Bäume der Gegend (LandRegion.trees), wenn sie welche nennt.
@export var follows_region: bool = false
## Wächst in den Gegenden nur, wo einer dieser Bäume vorkommt, z. B. junge Tannen nicht im Birkenmoor (leer = überall).
@export var grows_with: Array[PackedScene] = []

@export_group("Am und im See")
## Wassertiefe (von, bis), in der die Schicht wächst: (−0.2, 0.7) = Uferstreifen für Schilf. (0, 0) = an Land.
@export var lake_depth: Vector2 = Vector2.ZERO
## Schwimmt auf dem Wasser (Seerosen) statt auf dem Grund zu stehen.
@export var floats: bool = false


## Gras, Farn, Blumen: klein und nur aus der Nähe zu sehen (Büsche gehören nicht dazu).
func is_small_plant() -> bool:
	const FARTHEST: float = 100.0
	return follows_vegetation_setting and visibility_distance > 0.0 and visibility_distance <= FARTHEST


## Reine Zier ohne Kollision und Ertrag? Sie darf je nach Grafikprofil fehlen und weicht Sammelstellen aus (keeps_free).
func is_decoration() -> bool:
	return collision_radius <= 0.0 and harvest == null


## Alle Szenen, die in dieser Schicht vorkommen können: zuerst die eigenen, dann die der Gegenden.
func all_scenes(regions: Array[LandRegion]) -> Array[PackedScene]:
	var result: Array[PackedScene] = scenes.duplicate()
	if follows_region:
		for region: LandRegion in regions:
			for tree: PackedScene in region.trees:
				if not result.has(tree):
					result.append(tree)
	return result


## Gehört die Schicht an oder in einen See?
func grows_in_lake() -> bool:
	return lake_depth != Vector2.ZERO
