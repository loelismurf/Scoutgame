# Farben des Pfadihemds einer Stufe. Dateien: data/looks/uniforms/*.tres.
#
# Welche man trägt, bestimmt die eigene Stufe (Progression.stage, E-175). Die Piostufe hat zwei zur Wahl. Der Server achtet darauf
# (PlayerState.fit_look). Alle beginnen in der Wolfstufe.
# Das Abzeichen am Ärmel gehört nicht dazu, es kommt von den verdienten Etappen (PlayerState.get_step_badge).
# Gezeigt wird sie auf Kleidern mit «is_uniform» (GarmentData), eingefärbt von assets/materials/player_uniform.gdshader.
class_name UniformData
extends Resource

## Eindeutiger Schlüssel. Nie ändern (steht in gespeicherten Aussehen).
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Stufe wie bei den Abzeichen: wolf, pfadi, pio oder rover.
@export var stage: String = ""
## Reihenfolge in der Auswahl.
@export var order: int = 0

@export_group("Farben")
@export var shirt_color: Color = Color(0.71, 0.576, 0.398)
## Besatz: Schulterklappen, Taschenklappen, Bund und Namensstreifen.
@export var trim_color: Color = Color(0.45, 0.3, 0.18)
## Muster: Passe über den Schultern und zwei Streifen an den Ärmeln.
@export var has_pattern: bool = false
@export var pattern_color: Color = Color(0.35, 0.07, 0.08)

@export_group("Zusätze")
## Weitere Netze im Modell, die nur diese Uniform trägt, z. B. Uniform_Cord (Schulterschnur).
@export var extra_meshes: Array[String] = []
## Bilder der Pfadihemden in diesen Farben, id des Kleidungsstücks → Bild. Fehlt eines, gilt das beige (GarmentData.icon).
@export var shirt_icons: Dictionary[String, Texture2D] = {}


## Bild eines Kleidungsstücks, wenn man diese Uniform gewählt hat.
func icon_of(garment: GarmentData) -> Texture2D:
	return shirt_icons.get(garment.id, garment.icon)
