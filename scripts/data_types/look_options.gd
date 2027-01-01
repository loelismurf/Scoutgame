# Was man beim Aussehen der Spielfigur wählen kann (ohne die Kleider, die sind einzeln: GarmentData).
# Datei: data/looks/options.tres. Listen nur hinten verlängern: Gespeicherte Aussehen merken sich die Nummer.
class_name LookOptions
extends Resource

## Geschlecht: Name, Schulterbreite (1 = etwas breiter, −1 = etwas schmaler, 0 = dazwischen) und weiblicher Umriss der Kleider
## (0 = keiner, 1 = ganz). Alle Kleider, Frisuren und Gesichter stehen allen offen (Entscheidungen E-147, E-175).
@export var gender_names: Array[String] = []
@export var gender_builds: Array[float] = []
@export var gender_curves: Array[float] = []
## Wie viel von diesen Unterschieden man sieht, je Stufe (0 = nichts, 1 = alles). Kinder der Wolfstufe sehen alle gleich aus.
@export var stage_growth: Dictionary[String, float] = {}
## Statur: Name und Stärke (0 = schmal, 1 = kräftig).
@export var body_names: Array[String] = []
@export var body_shapes: Array[float] = []
## Gesichter: Bild für die Auswahl, Hautbild und Nummer der Brauen (1–12 in human_brows.png). Die Form liegt im Modell als
## «face_1», «face_2» … (tools/blender/humans/people.py, FACES).
@export var face_icons: Array[Texture2D] = []
@export var face_skins: Array[ShaderMaterial] = []
@export var face_brows: Array[int] = []
@export var skin_colors: Array[Color] = []
## Augenfarben. Die erste ist durchsichtig (Deckkraft 0) = so, wie das Gesicht gemalt ist.
@export var eye_colors: Array[Color] = []
## Frisuren: id (Netz «Hair_<id>» im Modell), Name und Bild.
@export var hair_ids: Array[String] = []
@export var hair_names: Array[String] = []
@export var hair_icons: Array[Texture2D] = []
@export var hair_colors: Array[Color] = []
## Farben für Hosen und Röcke. Die erste ist durchsichtig (Deckkraft 0) = so, wie der Stoff gemalt ist.
@export var cloth_colors: Array[Color] = []
## Farben für Brillengläser. Die erste ist durchsichtig = das Glas, das zur Brille gehört. Deckkraft = wie stark sie färben;
## player_lens.gdshader lässt die Augen immer durchscheinen.
@export var lens_colors: Array[Color] = []
## Plätze für Kleider, wie sie im Fenster «Aussehen» stehen.
@export var slots: Array[StringName] = []
@export var slot_names: Array[String] = []
## Plätze, die nie leer sind.
@export var required_slots: Array[StringName] = []


## Farben, die für ein Kleidungsstück zur Wahl stehen (leer = nicht färbbar).
func colors_for(garment: GarmentData) -> Array[Color]:
	match garment.dye:
		"cloth": return cloth_colors
		"lens": return lens_colors
	return []
