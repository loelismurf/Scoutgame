# Ersatz für Naturmodelle im Profil Ultra (E-100): Welches gemalte Modell wird durch welchen Scan gezeigt?
# Datei: data/world/nature_scans.tres. Nur das Aussehen ändert sich: Standort, Kollision, Fällen und Nachwachsen
# hängen weiter an der ursprünglichen Szene. Ein Eintrag weniger = das gemalte Modell bleibt.
class_name NatureSet
extends Resource

const MAIN_PATH: String = "res://data/world/nature_scans.tres"
const MODEL_FOLDER: String = "res://assets/models/scans/"

## Dateiname der Szene ohne Endung (z. B. «tree_pine») → Dateiname in assets/models/scans/ ohne Endung.
@export var models: Dictionary[String, String] = {}

## Zusätzliches Unterholz, das es nur mit den Scans gibt: dichter Farn, Waldsteine, Fallholz. Ohne Kollision und ohne
## Abbauen, damit die Welt für alle Spieler gleich begehbar bleibt. Junge Bäume gehören nicht hierher: Die will man abbrechen
## (Schichten «Jungbaeume» und «Jungwuchs» in data/world/tannental.tres).
@export var extra_layers: Array[ScatterLayer] = []


static var _main: NatureSet


## Einmal geladen und behalten: load() läse die Datei sonst bei jedem Aufruf neu von der Festplatte.
static func main() -> NatureSet:
	if _main == null:
		_main = load(MAIN_PATH) as NatureSet
	return _main


## Pfad des Ersatzmodells oder "" (es gibt keins).
func model_path(scene_path: String) -> String:
	var model: String = models.get(scene_path.get_file().get_basename(), "")
	return "" if model.is_empty() else MODEL_FOLDER + model + ".glb"


## Das Ersatzmodell für diese Szene, sonst die Szene selbst.
func replacement(scene: PackedScene) -> PackedScene:
	var path: String = model_path(scene.resource_path)
	return scene if path.is_empty() else load(path) as PackedScene


## Von Hand gesetzte Bäume und Büsche unter «root» (und «root» selbst): Mit scanned = true verschwindet das gemalte Modell und
## der Scan steht an derselben Stelle, mit false ist es umgekehrt.
func show_placed(root: Node, scanned: bool) -> void:
	for node: Node in [root] + root.find_children("*", "Node3D", true, false):
		var path: String = model_path(node.scene_file_path)
		var painted: Node3D = node.get_node_or_null("Model") as Node3D
		if path.is_empty() or painted == null:
			continue
		painted.visible = not scanned
		var scan: Node3D = node.get_node_or_null("Scan") as Node3D
		if scan == null and scanned:
			scan = (load(path) as PackedScene).instantiate() as Node3D
			scan.name = "Scan"
			node.add_child(scan)
		elif scan != null:
			scan.visible = scanned
