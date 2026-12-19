# Ein Bauplan: Was kostet ein Bau, und welche Szene wird aufgestellt? Dateien in data/buildings/.
class_name BuildingData
extends Resource

## Eindeutiger Schlüssel, z. B. «sitzbank». Nie ändern.
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Benötigtes Material.
@export var costs: Array[ItemAmount] = []
## Die Szene, die nach dem Bauen in der Welt steht.
@export var scene: PackedScene
## Grundfläche und Höhe (Breite x, Höhe y, Tiefe z) für die Prüfung «ist da Platz?».
@export var footprint: Vector3 = Vector3.ONE
