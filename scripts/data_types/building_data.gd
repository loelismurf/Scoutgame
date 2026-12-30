# Ein Bauplan: Was kostet ein Bau, und welche Szene wird aufgestellt? Dateien in data/buildings/.
class_name BuildingData
extends Resource

const IN_THE_OPEN: int = 1
const IN_CAMP: int = 2
const AT_HOME: int = 4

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
## Art des festen Bauplatzes (BuildAnchor.kind), z. B. «baumhaus_baum». Leer = überall, wo Platz ist.
@export var anchor: String = ""
## Hinweis, wenn kein solcher Platz in der Nähe ist, z. B. «Ein Baumhaus braucht einen Baumhaus-Baum.».
@export var anchor_hint: String = ""

## Wofür das ist: auf eigenem Grund (bleibt stehen), als Lagerbau (nur beim eigenen Lager, wird am Schluss abgebaut) und/oder
## auf dem eigenen Grundstück oder dem Platz der eigenen Abteilung.
@export_flags("Auf eigenem Grund", "Im Lager", "Beim Heim") var allowed_in: int = IN_THE_OPEN
## Das ist der Lagerplatz selbst (CampSite).
@export var is_camp_site: bool = false

## Bau des ganzen Tals: steht an einem festen Ort (CommunitySite) und nicht im Baumenü.
@export var community: bool = false
## Stellt nur der Server auf, z. B. den Taufplatz eines Lagers: nicht im Baumenü.
@export var server_only: bool = false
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


## Kann man das selbst aufstellen (Baumenü)?
func is_for_players() -> bool:
	return not community and not server_only


## Darf man das überall aufstellen, auch ohne Lager?
func is_free() -> bool:
	return allowed_in & IN_THE_OPEN != 0


## Gehört das zu einem Lager?
func is_for_camp() -> bool:
	return allowed_in & IN_CAMP != 0


## Gehört das auf ein Grundstück?
func is_for_home() -> bool:
	return allowed_in & AT_HOME != 0


func is_project() -> bool:
	return not stages.is_empty()


## Ganzes Material aller Etappen zusammengezählt (für die Anzeige).
func total_stage_costs() -> Dictionary:
	var total: Dictionary = {}
	for stage: BuildStageData in stages:
		for cost: ItemAmount in stage.costs:
			total[cost.item.id] = int(total.get(cost.item.id, 0)) + cost.amount
	return total
