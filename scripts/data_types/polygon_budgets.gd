# Polygon-Budgets nach Ordner (Produktionsstandards, Abschnitt 5). Werte in data/art/polygon_budgets.tres.
# Geprüft vom Test tests/unit/test_art_standards.gd für jede Szene, deren Pfad mit einem Eintrag beginnt.
class_name PolygonBudgets
extends Resource

const MAIN_PATH: String = "res://data/art/polygon_budgets.tres"

## Pfad-Anfang → höchstens so viele Dreiecke (LOD 0). Der längste passende Anfang gilt,
## z. B. «res://scenes/buildings/kits/» (Bausatz-Teil) vor «res://scenes/buildings/» (ganzes Gebäude).
@export var max_triangles: Dictionary[String, int] = {}
## Spielfigur: player.glb enthält alle Kleider und Frisuren, gezeichnet wird nur, was sie trägt. So viele Dreiecke
## darf sie im Standard-Aussehen sichtbar haben und höchstens in der aufwendigsten Zusammenstellung.
@export var dressed_figure: int = 0
@export var dressed_figure_most: int = 0
## So weit (in Metern) darf der Pivot eines Bausatz-Teils von «unten in der Mitte» abweichen.
@export_range(0.0, 0.1, 0.001) var pivot_tolerance: float = 0.0


## Budget für eine Szene oder −1, wenn für diesen Pfad keines gilt.
func budget_for(path: String) -> int:
	var best_prefix: String = ""
	for prefix: String in max_triangles:
		if path.begins_with(prefix) and prefix.length() > best_prefix.length():
			best_prefix = prefix
	return max_triangles[best_prefix] if not best_prefix.is_empty() else -1
