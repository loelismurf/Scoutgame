# Ein Grafikprofil (Sehr niedrig … Ultra). Dateien: data/graphics/*.tres – dort ändern, nicht im Code.
#
# Hauptziel ist gutes Aussehen (E-021): «Hoch» und «Ultra» nutzen Forward+ mit vollen Effekten,
# «Niedrig»/«Sehr niedrig» den Compatibility-Renderer für schwache PCs (schlichter, aber spielbar).
# Effekte, die ein Renderer nicht kann (z. B. SSAO im Compatibility-Renderer), schaltet Godot selbst ab.
class_name GraphicsProfile
extends Resource

const FORWARD_PLUS: String = "forward_plus"
const COMPATIBILITY: String = "gl_compatibility"

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Reihenfolge in der Auswahl (0 = niedrigstes Profil).
@export var order: int = 0
## Renderer: forward_plus oder gl_compatibility. Ein Wechsel wirkt erst nach einem Neustart.
@export_enum("forward_plus", "gl_compatibility") var renderer: String = FORWARD_PLUS

@export_group("Sichtweite und Bewuchs")
## Bis hierhin werden Zonen geladen und Bäume gezeigt (die Berge am Horizont sind immer da).
@export_range(100.0, 2000.0, 10.0, "suffix:m") var view_distance: float = 0.0
## Dichte von Gras, Blumen und Büschen (0–1). Bäume bleiben immer gleich (Kollision).
@export_range(0.0, 1.0, 0.05) var vegetation_density: float = 0.0
## Sichtweite von Gras und Blumen × Faktor.
@export_range(0.1, 3.0, 0.05) var detail_distance_factor: float = 0.0
## So weit um die Kamera liegt dichter Kleinkram am Boden: Gras, Klee, Kiesel, Laub (data/world/cover/). 0 = aus.
@export_range(0.0, 200.0, 1.0, "suffix:m") var cover_distance: float = 0.0
## Menge dieses Kleinkrams: 1 = wie in data/world/cover/ angegeben, 2 = doppelt so dicht.
@export_range(0.1, 3.0, 0.05) var cover_density: float = 1.0
## Bis hierhin zeigen Boden, Holz, Stein, Putz und Laub zusätzlich eine feine Struktur. 0 = aus.
@export_range(0.0, 100.0, 1.0, "suffix:m") var near_detail_reach: float = 0.0
## Nebel-Dichte (Entfernungsnebel); kleiner = weitere Sicht.
@export_range(0.0, 0.02, 0.0001) var fog_density: float = 0.0
## Detailstufen von Modellen: grösser = früher vereinfacht (Godot mesh_lod_threshold).
@export_range(0.0, 8.0, 0.1) var mesh_lod_threshold: float = 0.0

## Menge der Partikel (Rauch, Funken, Blätter, Regenringe): 1 = alle.
@export_range(0.1, 1.0, 0.05) var effects_amount: float = 1.0

@export_group("Schatten")
@export var shadows_enabled: bool = false
## Schatten-Stufen der Sonne: 1, 2 oder 4 (mehr = scharf nah und weit).
@export_enum("1:1", "2:2", "4:4") var shadow_splits: int = 1
@export_range(10.0, 500.0, 5.0, "suffix:m") var shadow_distance: float = 0.0
## Auflösung der Sonnen-Schattenkarte (Pixel).
@export_enum("1024:1024", "2048:2048", "4096:4096", "8192:8192") var shadow_atlas_size: int = 1024
## Weichzeichnung der Schattenränder (0 = hart, 5 = sehr weich).
@export_range(0, 5) var soft_shadow_quality: int = 0
## Grösse der Sonne für weiche Halbschatten (Forward+; 0 = aus).
@export_range(0.0, 3.0, 0.05, "suffix:°") var sun_angular_size: float = 0.0
## Bis hierhin wirft ein Baum den Schatten seines vollen Modells, weiter weg den seines Fernbilds (viel weniger Dreiecke).
@export_range(10.0, 200.0, 5.0, "suffix:m") var detailed_shadow_distance: float = 40.0
## Werfen Gras und Blumen Schatten? (teuer)
@export var small_plant_shadows: bool = false

@export_group("Effekte (nur Forward+)")
## Umgebungsverdeckung: dunkle Ecken und Kontaktschatten.
@export var ssao: bool = false
## Indirektes Licht im Bild (farbige Aufhellung).
@export var ssil: bool = false
## Globale Beleuchtung (SDFGI): Licht prallt von Boden und Wänden ab.
@export var sdfgi: bool = false
## Leuchten heller Flächen (Laternen, Sonne).
@export var glow: bool = false
## Volumetrischer Nebel (Lichtstrahlen, Dunst im Wald).
@export var volumetric_fog: bool = false
@export_range(0.0, 0.1, 0.001) var volumetric_fog_density: float = 0.0

@export_group("Kantenglättung und Auflösung")
## MSAA: 0, 2, 4 oder 8 Abtastungen.
@export_enum("Aus:0", "2×:2", "4×:4", "8×:8") var msaa: int = 0
## FXAA: günstige Kantenglättung über das ganze Bild.
@export var fxaa: bool = false
## TAA: ruhige Kanten über mehrere Bilder (nur Forward+).
@export var taa: bool = false
## Vorgeschlagene Render-Auflösung (1.0 = volle Auflösung). Der Spieler kann sie selbst ändern.
@export_range(0.5, 1.0, 0.05) var resolution_scale: float = 1.0
## Höchstens so viele Bildzeilen rechnet die Grafikkarte für die 3D-Welt; grössere Bildschirme (2K, 4K) füllt FSR scharf auf.
## Fenster, Schrift und Symbole haben immer die volle Auflösung. 0 = keine Grenze. Der Spieler kann die Grenze ausschalten.
@export_range(0, 4320, 90, "suffix:px") var sharp_lines: int = 0
## Hochskalieren bei kleinerer Auflösung: FSR 2 (Forward+) statt einfacher Vergrösserung.
@export var use_fsr: bool = false
