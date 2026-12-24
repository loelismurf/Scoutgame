# Schwimmen und Tauchen: Rechnet aus Wassertiefe und Tasten das senkrechte Tempo und führt den Atemvorrat.
#
# Player fragt dieses Hilfsobjekt in jedem Physikschritt. Alle Werte stehen in data/balancing/player.tres
# (Gruppe «Schwimmen und Tauchen»). Der Atem gehört nur zur eigenen Figur: Er verändert weder Rucksack noch Quests,
# darum muss der Server ihn nicht kennen.
#
# «Tiefe» (depth) heisst überall: So viele Meter liegt der Ursprung der Figur (im Stehen die Füsse) unter dem Wasserspiegel.
class_name Swimmer
extends RefCounted

## Der Atem ist aufgebraucht, die Figur steigt von selbst auf.
signal breath_ran_out

## So nahe an der Schwimmlage gilt die Figur noch als schwimmend bzw. als aufgetaucht (Meter).
const MARGIN: float = 0.06
## Wie straff die Figur an der Oberfläche in die Schwimmlage zurückfindet (1/s).
const FLOAT_STIFFNESS: float = 5.0

var config: PlayerConfig
## Restlicher Atem in Sekunden.
var breath: float
## Taucht die Figur gerade (statt an der Oberfläche zu schwimmen)?
var is_diving: bool = false
## Nach dem letzten Atemzug: erst auftauchen und Luft holen, dann geht es wieder hinunter.
var is_out_of_breath: bool = false


func _init(player_config: PlayerConfig) -> void:
	config = player_config
	breath = config.breath_seconds


## Ist es hier so tief, dass die Figur nicht mehr stehen kann?
func can_float(depth: float) -> bool:
	return depth >= config.float_depth - MARGIN


## Ist der Kopf unter Wasser?
func is_submerged(depth: float) -> bool:
	return is_diving and depth > config.float_depth + MARGIN * 2.0


## Anteil des Atemvorrats: 1 = voll, 0 = leer.
func breath_share() -> float:
	return breath / config.breath_seconds if config.breath_seconds > 0.0 else 1.0


## Senkrechtes Tempo (m/s, nach oben positiv) für diese Tiefe und die gedrückten Tasten.
func vertical_speed(depth: float, wants_down: bool, wants_up: bool) -> float:
	if wants_down and not is_out_of_breath:
		is_diving = true
	if not is_diving:
		return clampf((depth - config.float_depth) * FLOAT_STIFFNESS, -config.dive_vertical_speed, config.dive_vertical_speed)
	if is_out_of_breath:
		wants_down = false
		wants_up = true
	if not wants_down and depth <= config.float_depth + MARGIN:
		is_diving = false
		return 0.0
	if wants_down == wants_up:
		return config.buoyancy
	return config.dive_vertical_speed if wants_up else -config.dive_vertical_speed


## Waagrechtes Tempo im Wasser.
func horizontal_speed(is_sprinting: bool) -> float:
	if is_diving:
		return config.dive_speed * (config.swim_sprint_factor if is_sprinting else 1.0)
	return config.swim_speed * (config.swim_sprint_factor if is_sprinting else 1.0)


## Durchs Wasser waten bremst: 1 = trocken, je tiefer, desto näher am Schwimmtempo.
func wading_factor(depth: float) -> float:
	var share: float = clampf(depth / config.float_depth, 0.0, 1.0)
	return lerpf(1.0, config.swim_speed / config.walk_speed, share)


## Zieht unter Wasser Atem ab und füllt ihn an der Luft wieder auf.
func breathe(depth: float, delta: float) -> void:
	if is_submerged(depth):
		if breath > 0.0:
			breath = maxf(breath - delta, 0.0)
			if breath <= 0.0:
				is_out_of_breath = true
				breath_ran_out.emit()
		return
	breath = minf(breath + config.breath_seconds / config.breath_recovery_seconds * delta, config.breath_seconds)
	if breath_share() >= config.breath_needed_share:
		is_out_of_breath = false


## Aus dem Wasser heraus (Ufer, Leiter, Spielstand geladen).
func leave_water() -> void:
	is_diving = false
