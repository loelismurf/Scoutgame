# Ein Kleidungsstück der Spielfigur, z. B. das Pfadihemd. Dateien: data/looks/garments/*.tres.
#
# Das Netz dazu liegt im Modell assets/models/characters/player.glb und heisst wie die id
# (gebaut von tools/blender/lib/player_clothes.py). Kleidung ist reine Darstellung, sie macht niemanden stärker.
class_name GarmentData
extends Resource

## Eindeutiger Schlüssel. Nie ändern (steht in gespeicherten Aussehen).
@export var id: String = ""
@export var display_name: String = ""
@export var icon: Texture2D
## Platz am Körper. Pro Platz trägt die Figur höchstens ein Stück (LookOptions.slots).
@export var slot: StringName = &""
## Reihenfolge in der Auswahl.
@export var order: int = 0
## Netze im Modell. Leer = ein Netz, das wie die id heisst.
@export var mesh_names: Array[String] = []
## Körperteile, die ganz unter dem Stoff liegen und darum nicht gezeichnet werden (z. B. Body_Arms).
@export var hides: Array[String] = []
## Pfadihemd: trägt Farben, Schulterklappen und Zeichen der gewählten Stufe (UniformData).
@export var is_uniform: bool = false
## Hüte: So stark liegen die Haare darunter flach an (0 = gar nicht, 1 = ganz).
@export_range(0.0, 1.0) var flattens_hair: float = 0.0
## Stiefel: Lange Hosen stecken im Schaft.
@export var tucks_trousers: bool = false

@export_group("Kaufen")
## Preis in Batzen. Welcher Laden es führt, steht in ShopData.garments_for_sale. 0 = nicht zu kaufen.
@export_range(0, 1000, 5) var price: int = 0
## Stück, das man nicht kaufen kann, sondern bekommt: Hinweis im Fenster «Aussehen».
@export var unlock_hint: String = ""
@export_group("")


## Hat jede Person von Anfang an.
func is_starter() -> bool:
	return price == 0 and unlock_hint.is_empty()


func get_mesh_names() -> Array[String]:
	return mesh_names if not mesh_names.is_empty() else [id] as Array[String]
