# Ein Bauplan: Was kostet ein Bau, und welche Szene wird aufgestellt? Dateien in data/buildings/.
class_name BuildingData
extends Resource

const IN_BUILD_ZONE: int = 1
const IN_CAMP: int = 2

## Eindeutiger Schlüssel, z. B. «sitzbank». Nie ändern.
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Bild im Baumenü (assets/icons/buildings/, erzeugt mit tools/icons/render_building_icons.gd).
@export var icon: Texture2D
## Benötigtes Material.
@export var costs: Array[ItemAmount] = []
## Die Szene, die nach dem Bauen in der Welt steht.
@export var scene: PackedScene
## Grundfläche und Höhe (Breite x, Höhe y, Tiefe z) für die Prüfung «ist da Platz?».
@export var footprint: Vector3 = Vector3.ONE
## Art des festen Bauplatzes (BuildAnchor.kind), z. B. «baumhaus_baum». Leer = irgendwo in einer Bauzone.
@export var anchor: String = ""
## Hinweis, wenn kein solcher Platz in der Nähe ist, z. B. «Ein Baumhaus braucht einen Baumhaus-Baum.».
@export var anchor_hint: String = ""

## Wo man das aufstellen darf. Bauzone = öffentliche Zonen und Abteilungsplätze.
@export_flags("Bauzone", "Lagerfeld") var allowed_in: int = IN_BUILD_ZONE

## Bau des ganzen Tals: steht an einem festen Ort (CommunitySite) und nicht im Baumenü.
@export var community: bool = false
@export_group("Bauprojekt")
## Etappen: Ist die Liste nicht leer, entsteht beim Platzieren eine Baustelle (gemeinsames Bauen).
## Die Szene braucht dann das Skript BuildProject (scripts/building/build_project.gd).
@export var stages: Array[BuildStageData] = []
## Nötige Fähigkeit zum Platzieren (leer = keine), z. B. «baukunst» Stufe 2.
@export var required_skill: String = ""
@export var required_level: int = 0


## Stellt ein neues Exemplar her (Grundstücke und Bauelemente haben keine eigene Szene).
func create_instance() -> Node3D:
	return scene.instantiate()


## Darf dieser Bau in dieser Art Zone stehen?
func is_allowed_in(kind: BuildZone.Kind) -> bool:
	return allowed_in & (IN_CAMP if kind == BuildZone.Kind.CAMP else IN_BUILD_ZONE) != 0


func is_project() -> bool:
	return not stages.is_empty()


## Ganzes Material aller Etappen zusammengezählt (für die Anzeige).
func total_stage_costs() -> Dictionary:
	var total: Dictionary = {}
	for stage: BuildStageData in stages:
		for cost: ItemAmount in stage.costs:
			total[cost.item.id] = int(total.get(cost.item.id, 0)) + cost.amount
	return total
