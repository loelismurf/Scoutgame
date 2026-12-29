# Welche Landschaft rund ums Tannental liegt: eine Zahl («seed»), aus der alles Weitere gerechnet wird (Hügel, Wälder, Dörfer, Strassen),
# und die Art, wie Dörfer verteilt werden («layout»).
#
# Jedes neue Abenteuer würfelt seine eigene Zahl. Sie steht im Spielstand (world.json, «land»), und der Server gibt sie allen, die
# beitreten. Mehr muss nie übertragen werden: Die gleiche Zahl ergibt auf jedem Rechner dieselbe Welt.
class_name LandKey
extends RefCounted

## Abenteuer von vor E-126: Dörfer in einem gleichmässigen Raster. Sie behalten ihr Land, sonst stünden Häuser plötzlich im Wald.
const LAYOUT_GRID: int = 1
## Abenteuer von vor E-133: Dörfer liegen unregelmässig, die Gegenden (LandRegion) beginnen erst hinter dem alten Rand der Welt.
const LAYOUT_FREE: int = 2
## Dazu kommen die Gegenden: Schon wenige Kilometer vom Tannental sieht das Land anders aus.
const LAYOUT_REGIONS: int = 3

var seed: int
var layout: int


func _init(land_seed: int = 4711, land_layout: int = LAYOUT_REGIONS) -> void:
	seed = land_seed
	layout = land_layout


## Das Land aller Spielstände, in denen noch keine Zahl steht.
static func first() -> LandKey:
	return LandKey.new(4711, LAYOUT_GRID)


## Ein neues, noch nie gesehenes Land.
static func random() -> LandKey:
	return LandKey.new(randi_range(1, 999_999_999))


static func from_dict(data: Dictionary) -> LandKey:
	return LandKey.new(int(data.get("seed", 4711)), int(data.get("layout", LAYOUT_FREE)))


func to_dict() -> Dictionary:
	return {"seed": seed, "layout": layout}


func text() -> String:
	return "%d-%d" % [seed, layout]
