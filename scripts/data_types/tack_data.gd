# Sattel, Zaum, Decke, Putzzeug oder Reitausrüstung. Dateien: data/tack/*.tres, gekauft im Stall.
#
# Zubehör gehört der Person und bleibt für immer. Was einen Platz am Pferd hat (slots), legt man dem eigenen Pferd an;
# Putzzeug und Reitkleidung haben keinen Platz und wirken, sobald man sie besitzt.
class_name TackData
extends Resource

## Abteilungen der Sattelkammer, in dieser Reihenfolge.
const CATEGORIES: Dictionary[String, String] = {
	&"saddle": "Sättel", &"pad": "Sattelunterlagen", &"bridle": "Zäume und Halfter", &"legs": "Beinschutz", &"blanket": "Decken",
	&"straps": "Riemenzeug", &"bags": "Taschen", &"rider": "Für dich", &"care": "Putzzeug und Futter"}
## Wirkungen: Schlüssel → Text. Zahlen sind Anteile (0.1 = 10 %), bei «chest» und «glow» reicht 1.
const EFFECTS: Dictionary[StringName, String] = {
	&"speed": "Galopp %d %% schneller", &"stamina": "Ausdauer +%d %%", &"recover": "Erholt sich %d %% schneller",
	&"turn": "Wendet %d %% enger", &"jump": "Springt %d %% höher", &"clean": "Fell bleibt %d %% länger sauber",
	&"hooves": "Hufe bleiben %d %% länger gepflegt", &"bond": "Vertrauen wächst %d %% schneller",
	&"groom": "Putzen wirkt %d %% besser", &"hoof_care": "Hufpflege wirkt %d %% besser", &"feed": "Füttern sättigt %d %% mehr",
	&"chest": "Deine Truhe ist beim Pferd immer dabei", &"glow": "Leuchtet in der Nacht"}
## Diese Wirkungen haben keinen Prozentwert.
const SWITCHES: Array[StringName] = [&"chest", &"glow"]

## Eindeutiger Schlüssel. Nie ändern (steht in Spielständen).
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export_enum("saddle", "pad", "bridle", "legs", "blanket", "straps", "bags", "rider", "care") var category: String = "saddle"
@export var order: int = 0
## Preis in Batzen. Ein Stück für alle deine Pferde.
@export_range(1, 2000, 1) var price: int = 10
## Plätze am Pferd, die es belegt, z. B. «front_legs» und «hind_legs» für Bandagen. Leer = nicht zum Anlegen.
@export var slots: Array[StringName] = []
## Was es bewirkt (Schlüssel aus EFFECTS → Stärke).
@export var effects: Dictionary[StringName, float] = {}

@export_group("Aussehen")
## Netze aus assets/models/animals/horse_tack.glb.
@export var meshes: Array[String] = []
@export var color: Color = Color(0.36, 0.22, 0.13)
@export var trim_color: Color = Color(0.2, 0.12, 0.08)
@export var metal_color: Color = Color(0.78, 0.78, 0.8)


func is_worn() -> bool:
	return not slots.is_empty()


func effect(key: StringName) -> float:
	return effects.get(key, 0.0)


## Alle Wirkungen als kurze Sätze.
func effect_texts() -> PackedStringArray:
	var result := PackedStringArray()
	for key: StringName in effects:
		var text: String = TranslationServer.translate(EFFECTS[key])
		result.append(text if key in SWITCHES else text % roundi(effects[key] * 100.0))
	return result
