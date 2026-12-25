# Ein Rezept: Aus Zutaten wird an einer Werkstation ein Ergebnis. Dateien in data/recipes/.
class_name RecipeData
extends Resource

## Eindeutiger Schlüssel, z. B. «brett». Nie ändern.
@export var id: String = ""
## Name im Herstellungsfenster.
@export var display_name: String = ""
## An welcher Station man es herstellt, z. B. «werkbank» (muss zur station_id der Station passen).
@export var station_id: String = ""
## Was verbraucht wird.
@export var ingredients: Array[ItemAmount] = []
## Was entsteht.
@export var result: ItemAmount
## Optional: Sicherheitshinweis beim ersten Herstellen (ID aus data/safety_hints/, z. B. «werkzeug»).
@export var safety_hint_id: String = ""
## Fähigkeit und Stufe, die es dafür braucht (Konzept 8.2, SkillData.id). Leer = von Anfang an möglich.
@export var required_skill: String = ""
@export_range(1, 10) var required_level: int = 1
