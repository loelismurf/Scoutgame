# Das Feuer-Minispiel (data/minigames/feuer.tres): Handgriffe in sinnvoller Reihenfolge, dann die Glut anblasen.
# Die Reihenfolge ist nur so weit fest wie nötig: Jeder Handgriff nennt, was vorher erledigt sein muss.
class_name FireGameData
extends Resource

## Vorsilbe im Quest-Ziel «minigame», z. B. «fire:feuerschale_falkennest».
const PREFIX: String = "fire:"

## Die Handgriffe in der Reihenfolge der Knöpfe (absichtlich gemischt).
@export var steps: Array[FireStep] = []

@export_group("Glut anblasen")
## Glut am Anfang (0 = kalt, 1 = zu heiss angeblasen).
@export_range(0.0, 1.0, 0.05) var glow_start: float = 0.25
## So schnell steigt die Glut beim Pusten und sinkt sie sonst (Anteil pro Sekunde).
@export_range(0.05, 2.0, 0.05) var glow_rise: float = 0.45
@export_range(0.05, 2.0, 0.05) var glow_fall: float = 0.3
## Der gute Bereich: Darin fängt das Holz an zu brennen.
@export var good_glow: Vector2 = Vector2(0.45, 0.8)
## So viele Sekunden im guten Bereich braucht es insgesamt. Was man geschafft hat, bleibt.
@export_range(0.5, 20.0, 0.5, "suffix:s") var hold_seconds: float = 4.0


## Passt dieser Handgriff als nächster?
func is_allowed(done: PackedInt32Array, index: int) -> bool:
	if index < 0 or index >= steps.size() or index in done or steps[index].is_wrong:
		return false
	var done_ids: Array[String] = []
	for step_index: int in done:
		done_ids.append(steps[step_index].id)
	return steps[index].needs.all(func(id: String) -> bool: return id in done_ids)


## Sind alle nötigen Handgriffe erledigt?
func is_complete(done: PackedInt32Array) -> bool:
	return done.size() == steps.filter(func(step: FireStep) -> bool: return not step.is_wrong).size()


## Prüft die ganze Reihenfolge (Server).
func is_correct(sequence: PackedInt32Array) -> bool:
	var done := PackedInt32Array()
	for index: int in sequence:
		if not is_allowed(done, index):
			return false
		done.append(index)
	return is_complete(done)
