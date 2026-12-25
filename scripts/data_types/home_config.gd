# Regeln für Pfadiheime und Eigenheime in den Dörfern (data/balancing/homes.tres).
class_name HomeConfig
extends Resource

@export_group("Grundstück")
## So weit ausserhalb des Dorfs (Meter ab Dorfrand) darf die Mitte eines Grundstücks noch liegen.
@export var village_reach: float = 60.0
## Höchstens so viele Pfadiheime und Eigenheime stehen in einem Dorf.
@export var clubs_per_village: int = 4
@export var homes_per_village: int = 12
## Grösster Höhenunterschied, der eingeebnet wird.
@export var max_height_difference: float = 4.0
## Breite der Böschung rund ums Grundstück.
@export var falloff: float = 6.0
## Abstand zu Wegen und Bächen, zu Dorfhäusern, zu anderen Grundstücken und zur Dorfmitte.
@export var road_gap: float = 1.5
@export var house_gap: float = 2.0
@export var plot_gap: float = 5.0
@export var center_gap: float = 16.0
## Beim Abstecken darf man so weit von der Mitte des Grundstücks weg stehen.
@export var stake_reach: float = 45.0
## Weg vom Gartentor zur Strasse: Breite, Bodenschicht und grösste Länge.
@export var path_width: float = 1.6
@export var path_swatch: StringName = &"weg"
@export var path_max_length: float = 70.0

@export_group("Bauen")
## So weit reicht der Arm beim Bauen (Meter).
@export var build_reach: float = 14.0
## Höchstens so viele Bauteile stehen auf einem Grundstück.
@export var club_max_pieces: int = 2000
@export var home_max_pieces: int = 900
## Drehschritt für Möbel (Grad) und Raster für ihren Platz (Meter).
@export var furniture_turn: float = 15.0
@export var furniture_grid: float = 0.25

@export_group("Ausbau")
## Name jeder Ausbaustufe, ab Stufe 1.
@export var stage_names: Array[String] = []
## Material für den Schritt auf die nächste Stufe: Eintrag 0 = von Stufe 1 auf 2. Gegenstand → Menge.
@export var stage_costs: Array[Dictionary] = []
## Höchstes Geschoss pro Stufe (0 = EG, 1 = OG, 2 = Estrich) und ab welcher Stufe ein Keller erlaubt ist.
@export var stage_top_level: Array[int] = []
@export var cellar_stage: int = 3

@export_group("Belohnung")
## Erfahrung, wenn ein Raum (data/heim/rooms.json) zum ersten Mal fertig eingerichtet ist.
@export var room_xp: int = 40


func top_level(stage: int) -> int:
	return stage_top_level[clampi(stage, 1, stage_top_level.size()) - 1]


func has_cellar(stage: int) -> bool:
	return stage >= cellar_stage


func max_stage() -> int:
	return stage_names.size()


func max_pieces(kind: HomePlotData.Kind) -> int:
	return club_max_pieces if kind == HomePlotData.Kind.CLUB else home_max_pieces


func max_plots(kind: HomePlotData.Kind) -> int:
	return clubs_per_village if kind == HomePlotData.Kind.CLUB else homes_per_village
