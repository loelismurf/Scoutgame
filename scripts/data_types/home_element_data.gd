# Ein Bauelement für Pfadiheime und Eigenheime. Die Daten stehen in data/heim/elements/*.json, gelesen von HomeCatalog.
class_name HomeElementData
extends BuildingData

## Wo es einrastet: Bodenfeld, Feldkante, Treppe (zwei Felder), Leiter (ein Feld), Dach, Traufe, Boden/Möbel, Wand, Decke.
enum Snap { FLOOR, EDGE, STAIRS, LADDER, ROOF, EAVE, FREE, WALL, CEILING }

const SNAPS: Dictionary[String, Snap] = {"floor": Snap.FLOOR, "edge": Snap.EDGE, "stairs": Snap.STAIRS, "ladder": Snap.LADDER,
	"roof": Snap.ROOF, "eave": Snap.EAVE, "free": Snap.FREE, "wall": Snap.WALL, "ceiling": Snap.CEILING}

var category: String = ""
var snap: Snap = Snap.FREE
## Was man damit tun kann: "", "sit", "sleep", "lamp", "door", "look", "camp", "knots", "storage", "chest", "info", "read",
## "climb", "book:<id>", "craft:<Station>", "guild:<Seite>".
var use: String = ""
## Text, wenn use = "info".
var info: String = ""
## Wofür es bei der Raumerkennung zählt (data/heim/rooms.json).
var tags: PackedStringArray = []
var is_solid: bool = true
## Nur fürs Pfadiheim (Sitzungstisch, Kostüme, Bilderbücher).
var club_only: bool = false
## Licht: Farbe (3), Reichweite, Stärke – leer = keines. light_at: Ort über dem Boden.
var light: PackedFloat32Array = []
var light_at: Vector3 = Vector3(0, 0.6, 0)


func create_instance() -> Node3D:
	return HomePiece.create(self)


## Bauteile, die einrasten (Rohbau) – im Unterschied zu Möbeln.
func is_structure() -> bool:
	return snap < Snap.FREE


## Höhe in halben Geschossen (Wand 2, Kniestock und Geländer 1).
func half_storeys() -> int:
	return 2 if footprint.y > HomeGrid.STOREY * 0.75 else 1


## Trennt dieses Teil zwei Räume?
func divides_rooms() -> bool:
	return snap == Snap.EDGE and half_storeys() == 2


## Wand eines Hauses, auch ein Kniestock unter dem Dach (Geländer und Zäune nicht).
func is_house_wall() -> bool:
	return snap == Snap.EDGE and not is_fence()


## Zaun, Geländer, Mauer: steht im Garten direkt auf dem Rasen.
func is_fence() -> bool:
	return snap == Snap.EDGE and footprint.y < 1.3
