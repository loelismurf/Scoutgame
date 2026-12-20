# Zeigt seine Kinder nur zu bestimmten Zeiten, z. B. den Marktstand am Mittwoch (Konzept 2: «Mittwoch
# Markttag»). Sonst sind sie unsichtbar und ohne Kollision. Alle Programme rechnen es aus der Spieluhr aus.
class_name TimedPresence
extends Node3D

## Nur an diesen Wochentagen (0 = Montag … 6 = Sonntag). Leer = jeden Tag.
@export var only_weekdays: Array[int] = []
## Nur von … bis (Spielstunde). Gleiche Werte = ganzer Tag.
@export_range(0, 24, 1, "suffix:Uhr") var from_hour: int = 0
@export_range(0, 24, 1, "suffix:Uhr") var to_hour: int = 0

var _check_timer: float = 0.0


func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = 1.0
	update_now()


## Sofort prüfen (Tests, Bildertour).
func update_now() -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock == null:
		return
	var present: bool = (only_weekdays.is_empty() or clock.weekday() in only_weekdays) \
		and HourRange.contains(from_hour, to_hour, clock.hour())
	for child: Node in get_children():
		if child is Node3D:
			(child as Node3D).visible = present
		child.process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED


## Sind die Kinder gerade da?
func is_present() -> bool:
	return get_child_count() > 0 and (get_child(0) as Node3D).visible
