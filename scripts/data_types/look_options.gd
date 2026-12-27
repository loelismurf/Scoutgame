# Was man beim Aussehen der Spielfigur wählen kann (ohne die Kleider, die sind einzeln: GarmentData).
# Datei: data/looks/options.tres. Listen nur hinten verlängern: Gespeicherte Aussehen merken sich die Nummer.
class_name LookOptions
extends Resource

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
## Plätze für Kleider, wie sie im Fenster «Aussehen» stehen.
@export var slots: Array[StringName] = []
@export var slot_names: Array[String] = []
## Plätze, die nie leer sind.
@export var required_slots: Array[StringName] = []
