# Ein Grafikprofil (Sehr niedrig … Ultra). Dateien: data/graphics/*.tres – dort ändern, nicht im Code.
#
# Hauptziel ist gutes Aussehen (E-021): «Hoch» und «Ultra» nutzen Forward+ mit vollen Effekten,
# «Niedrig»/«Sehr niedrig» den Compatibility-Renderer für schwache PCs (schlichter, aber spielbar).
# Effekte, die ein Renderer nicht kann (z. B. SSAO im Compatibility-Renderer), schaltet Godot selbst ab.
class_name GraphicsProfile
extends Resource

const FORWARD_PLUS: String = "forward_plus"
const COMPATIBILITY: String = "gl_compatibility"
## Renderer der Handys. Kein Profil wählt ihn, Godot nimmt ihn dort von selbst.
const MOBILE: String = "mobile"

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Reihenfolge in der Auswahl (0 = niedrigstes Profil, -1 steht zuoberst).
@export var order: int = 0
## Nur auf dem PC wählbar, nicht auf Handy und Tablet (Android).
@export var desktop_only: bool = false
## Nur auf Handy und Tablet wählbar. Am PC zum Ausprobieren: Spiel mit «-- --touch» starten.
@export var mobile_only: bool = false
## Nur für den reinen Server ohne Fenster: Er lädt gerade so viel Land, wie er für die Regeln braucht, und rechnet fps_limit-mal
## pro Sekunde. Nie wählbar.
@export var server_only: bool = false
## Renderer: forward_plus oder gl_compatibility. Ein Wechsel wirkt erst nach einem Neustart.
@export_enum("forward_plus", "gl_compatibility") var renderer: String = FORWARD_PLUS

@export_group("Sichtweite und Bewuchs")
## Bis hierhin werden Zonen geladen und Bäume gezeigt (die Berge am Horizont sind immer da).
@export_range(100.0, 2000.0, 10.0, "suffix:m") var view_distance: float = 0.0
## Dichte von Gras, Blumen und Büschen (0–1). Bäume bleiben immer gleich (Kollision).
@export_range(0.0, 1.0, 0.05) var vegetation_density: float = 0.0
## Echte Tiefe am Boden vor der Kamera: Suchschritte pro Bildpunkt. 0 = flach.
@export_range(0, 32) var ground_relief_steps: int = 0
## Gras und Farn werden in Blöcken dieser Kantenlänge gezeichnet. Klein = feinere Stufen in der Nähe, aber mehr Zeichenaufrufe.
@export_enum("16 m:16", "32 m:32", "64 m:64") var plant_block: int = 64
## Sichtweite von Gras und Blumen × Faktor.
@export_range(0.1, 3.0, 0.05) var detail_distance_factor: float = 0.0
## So weit um die Kamera liegt dichter Kleinkram am Boden: Gras, Klee, Kiesel, Laub (data/world/cover/). 0 = aus.
@export_range(0.0, 200.0, 1.0, "suffix:m") var cover_distance: float = 0.0
## Menge dieses Kleinkrams: 1 = wie in data/world/cover/ angegeben, 2 = doppelt so dicht.
@export_range(0.1, 3.0, 0.05) var cover_density: float = 1.0
## Kleinkram wird mit der Entfernung dünner: 0 = erst am Rand, 1 = schon ab einem Drittel der Strecke (spart viel Leistung).
@export_range(0.0, 1.0, 0.05) var cover_thinning: float = 0.0
## Bis hierhin zeigen Boden, Holz, Stein, Putz und Laub zusätzlich eine feine Struktur. 0 = aus.
@export_range(0.0, 100.0, 1.0, "suffix:m") var near_detail_reach: float = 0.0
## Nebel-Dichte (Entfernungsnebel); kleiner = weitere Sicht.
@export_range(0.0, 0.02, 0.0001) var fog_density: float = 0.0
## Detailstufen von Modellen: grösser = früher vereinfacht (Godot mesh_lod_threshold).
@export_range(0.0, 8.0, 0.1) var mesh_lod_threshold: float = 0.0
## Genauigkeit der Menschen: 1 = jede Falte, Poren und Stoffgewebe. Kleiner = dieselben Figuren mit weniger Dreiecken; unter
## 0.75 auch ohne Poren und Gewebe (figure_detail in human_skin.gdshader und player_clothes.gdshader).
@export_range(0.05, 1.0, 0.05) var figure_detail: float = 1.0
## Fell der Tiere in der Nähe: So viele Schichten Haare liegen über der Haut (scripts/world/animals/animal_fur.gd). 0 = aus.
@export_range(0, 32, 1) var fur_layers: int = 0
## Bilder auf Modellen und Boden: 0 = voll, 1 = halb so gross (ein Viertel des Speichers), 2 = ein Viertel so gross.
## Gilt erst nach einem Neustart, denn geladen werden sie ganz am Anfang (autoload/launch_mode.gd).
@export_range(0, 2, 1) var texture_shrink: int = 0

## Menge der Partikel (Rauch, Funken, Blätter, Regenringe): 1 = alle.
@export_range(0.1, 1.0, 0.05) var effects_amount: float = 1.0

## Bäume, Felsen und Unterholz aus fotogescannten Vorlagen (data/world/nature_scans.tres) statt der gemalten Modelle.
@export var scanned_nature: bool = false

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
## Werfen Gras und Blumen Schatten? (teuer)
@export var small_plant_shadows: bool = false
## Bäume werfen den Schatten ihrer nächstgröberen Stufe. Am Boden sieht man kaum einen Unterschied, er kostet aber viel weniger.
@export var simple_tree_shadows: bool = false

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

@export_group("Bildstimmung und Glanz (nur Forward+)")
## Tonwertkurve: Filmisch (weich) oder ACES (kräftig, helle Stellen wie im Kino).
@export_enum("Filmisch:2", "ACES:3") var tonemap: int = Environment.TONE_MAPPER_FILMIC
## Belichtung des ganzen Bildes.
@export_range(0.2, 3.0, 0.01) var exposure: float = 1.0
## Stärke des Lichts, das Himmel und Umgebung in den Schatten werfen (nur mit globaler Beleuchtung, sdfgi).
@export_range(0.0, 6.0, 0.05) var bounce_energy: float = 1.0
## So helles Licht wird erst ganz weiss (grösser = mehr Zeichnung in hellen Stellen).
@export_range(1.0, 16.0, 0.1) var tonemap_white: float = 1.0
## Helligkeit von Sonne und Umgebungslicht × Faktor: mehr Sonne, weniger Umgebung = kräftigere Schatten.
@export_range(0.2, 4.0, 0.05) var sun_factor: float = 1.0
@export_range(0.2, 3.0, 0.05) var ambient_factor: float = 1.0
@export_range(0.5, 1.5, 0.01) var saturation_factor: float = 1.0
## Natürliche statt gemalte Farben bei Boden, Gras, Holz, Stein und Wasser (0 = wie gemalt, 1 = wie auf einem Foto).
@export_range(0.0, 1.0, 0.05) var natural_colors: float = 0.0
## So viel Blau verliert der Himmel am Tag (0 = nichts). Sein Licht färbt alle Schatten; zu blau wirken sie unecht.
@export_range(0.0, 1.0, 0.05) var sky_grey: float = 0.0
## Farbfaktor für Sand und Erde. Unter hellerer Sonne würde der Strand sonst weiss.
@export var earth_tint: Color = Color.WHITE
## So stark nimmt ferner Dunst die Farbe des Himmels an, und so hell leuchtet er zur Sonne hin.
@export_range(0.0, 1.0, 0.05) var aerial_perspective: float = 0.6
@export_range(0.0, 1.0, 0.05) var fog_sun_scatter: float = 0.0
## Lichtstrahlen im volumetrischen Nebel: 0 = Licht streut überall hin, 0.9 = fast nur zur Kamera hin.
@export_range(0.0, 0.9, 0.05) var volumetric_anisotropy: float = 0.2
@export_range(16.0, 300.0, 1.0, "suffix:m") var volumetric_length: float = 64.0
## Sonne scheint durch Laub und Gras (0 = wie bisher).
@export_range(0.0, 2.0, 0.05) var leaf_glow: float = 0.0
## Pfützen und Glanz auf nassem Boden (0 = nur dunkler). Darin spiegelt sich die Umgebung.
@export_range(0.0, 1.0, 0.05) var wet_gloss: float = 0.0
## See und Bäche spiegeln Ufer und Bäume: Schritte pro Bildpunkt. 0 = nur den Himmel.
@export_range(0, 64) var water_mirror_steps: int = 0
## Räumliche Wolken statt gemalter: Schritte pro Bildpunkt. 0 = gemalte Wolken.
@export_range(0, 64) var cloud_steps: int = 0

@export_group("Kantenglättung und Auflösung")
## MSAA: 0, 2, 4 oder 8 Abtastungen.
@export_enum("Aus:0", "2×:2", "4×:4", "8×:8") var msaa: int = 0
## FXAA: günstige Kantenglättung über das ganze Bild.
@export var fxaa: bool = false
## TAA: ruhige Kanten über mehrere Bilder (nur Forward+).
@export var taa: bool = false
## Vorgeschlagene Render-Auflösung (1.0 = volle Auflösung). Der Spieler kann sie selbst ändern.
@export_range(0.5, 1.0, 0.05) var resolution_scale: float = 1.0
## Vorgeschlagene Bildrate. 0 = kein Vorschlag, die Wahl des Spielers bleibt. Er kann sie immer selbst ändern.
@export_range(0, 240) var fps_limit: int = 0
## Höchstens so viele Bildzeilen rechnet die Grafikkarte für die 3D-Welt; grössere Bildschirme (2K, 4K) füllt FSR scharf auf.
## Fenster, Schrift und Symbole haben immer die volle Auflösung. 0 = keine Grenze. Der Spieler kann die Grenze ausschalten.
@export_range(0, 4320, 90, "suffix:px") var sharp_lines: int = 0
## Hochskalieren bei kleinerer Auflösung: FSR 2 (Forward+) statt einfacher Vergrösserung.
@export var use_fsr: bool = false
