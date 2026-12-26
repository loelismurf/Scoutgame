# Eine einzeln einstellbare Grafik-Einstellung: welcher Wert im GraphicsProfile, wie er heisst und was man wählen kann.
# Liste: data/balancing/graphics_options.tres. Neue Einstellung = neuer Eintrag dort, das Fenster «Grafik» zeigt sie von selbst.
#
# Schalter: nur property und label. Auswahl: choices und choice_names. Regler: lowest, highest, step.
class_name GraphicsOption
extends Resource

enum Cost { NONE, LITTLE, SOME, MUCH }

## Name des Werts in GraphicsProfile.
@export var property: StringName
@export var group: String = ""
@export var label: String = ""
## Kurze Erklärung beim Darüberfahren.
@export_multiline var hint: String = ""
## So viel Leistung kostet die Einstellung.
@export var cost: Cost = Cost.NONE
@export var choices: Array = []
@export var choice_names: Array[String] = []
@export var lowest: float = 0.0
@export var highest: float = 0.0
@export var step: float = 0.0
## Anzeige hinter der Zahl: «m», «%» (Wert × 100) oder leer.
@export var unit: String = ""
## Wirkt nur mit dem Renderer Forward+.
@export var forward_plus_only: bool = false
## Nur auf dem PC (nicht auf Android).
@export var desktop_only: bool = false


func is_slider() -> bool:
	return step > 0.0


## Bringt einen gewählten oder gespeicherten Wert in Form. null = passt nicht (z. B. aus einer verbastelten Datei).
func cleaned(value: Variant) -> Variant:
	if is_slider():
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(value):
			return null
		return clampf(value, lowest, highest)
	if not choices.is_empty():
		return value if value in choices else null
	return value if value is bool else null


## Der Wert, wie ihn das Fenster zeigt.
func text_of(value: Variant) -> String:
	if not choices.is_empty():
		var index: int = choices.find(value)
		return choice_names[index] if index >= 0 else "%s %s" % [value, unit]
	if unit == "%":
		return "%d %%" % roundi(float(value) * 100.0)
	return "%s %s" % [String.num(value, 0 if step >= 1.0 else 4), unit]
