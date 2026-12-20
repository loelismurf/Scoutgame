# Bedürfnisse eines Spielers (Teil von PlayerState, geändert nur vom Server). Im Moment nur Energie.
# Werte ändern sich nur durch Tätigkeiten – nie mit der Zeit und nie offline.
class_name Needs
extends RefCounted

signal changed

## Bedürfnis-ID → aktueller Wert
var values: Dictionary[String, float] = {}


func _init() -> void:
	for need: NeedData in GameData.get_all_needs():
		values[need.id] = need.max_value


func value(need_id: String) -> float:
	return values.get(need_id, 0.0)


func is_low(need_id: String) -> bool:
	var need: NeedData = GameData.get_need(need_id)
	return need != null and value(need_id) < need.low_threshold


## Wert verändern (begrenzt auf 0 … Höchstwert). Gibt die tatsächliche Änderung zurück.
func change(need_id: String, amount: float) -> float:
	var need: NeedData = GameData.get_need(need_id)
	if need == null:
		return 0.0
	var before: float = value(need_id)
	values[need_id] = clampf(before + amount, 0.0, need.max_value)
	if not is_equal_approx(before, values[need_id]):
		changed.emit()
	return values[need_id] - before


## Tätigkeit abziehen (Kosten aus NeedData.activity_costs). true = ein Bedürfnis ist dadurch niedrig geworden.
func spend_for(activity: String) -> bool:
	var became_low: bool = false
	for need: NeedData in GameData.get_all_needs():
		var cost: float = need.activity_costs.get(activity, 0.0)
		if cost <= 0.0:
			continue
		var was_low: bool = is_low(need.id)
		change(need.id, -cost)
		became_low = became_low or (not was_low and is_low(need.id))
	return became_low


## Faktor für die Geschwindigkeit (kleinster Faktor aller niedrigen Bedürfnisse).
func speed_factor() -> float:
	var factor: float = 1.0
	for need: NeedData in GameData.get_all_needs():
		if is_low(need.id):
			factor = minf(factor, need.low_speed_factor)
	return factor


func to_dict() -> Dictionary:
	return values.duplicate()


func load_from_dict(data: Dictionary) -> void:
	for key: Variant in data:
		if GameData.get_need(String(key)) != null:
			values[String(key)] = float(data[key])
	changed.emit()
