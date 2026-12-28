# In dieser Szene ist es Nacht, egal was die Uhr sagt: Sobald man da ist, geht die Sonne im Zeitraffer unter, und wenn
# man geht, wird es wieder so hell, wie es wirklich ist. Hängt unter einer StoryPresence und gilt, solange diese zu sehen ist.
#
# Nur das Bild auf dem eigenen Computer (WorldClock.scene_offset): Tagespläne, Läden und die Uhr der anderen laufen normal.
class_name StoryNight
extends Node3D

## So spät ist es in der Szene (Stunde).
@export_range(0.0, 24.0, 0.25) var hour: float = 22.5
@export_range(5.0, 200.0, 1.0, "suffix:m") var radius: float = 70.0
## Tempo des Zeitraffers.
@export_range(0.1, 12.0, 0.1, "suffix:Stunden/s") var hours_per_second: float = 1.6
## Wetter in der Szene (leer = wie es ist).
@export var weather: WeatherData

# Zeit der Szene in Stunden seit Tag 0. −1 = die Szene läuft gerade nicht.
var _scene_time: float = -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # auch wenn die Gruppe darüber weg ist: Es muss ja wieder hell werden


func _exit_tree() -> void:
	var clock: WorldClock = _clock()
	if clock != null and _scene_time >= 0.0:
		_end(clock)


func _process(delta: float) -> void:
	var clock: WorldClock = _clock()
	if clock == null:
		return
	var is_wanted: bool = _is_wanted()
	var now: float = clock.total_minutes / 60.0
	if _scene_time < 0.0:
		if not is_wanted:
			return
		_scene_time = now + _hours_until_scene(clock)
		clock.scene_weather = weather
	# Zurück geht es vorwärts: durch die Nacht bis zur selben Stunde. War es schon Nacht, gleich zurück.
	var goal: float = _scene_time - now if is_wanted else 24.0 if _scene_time > now + 1.0 else 0.0
	clock.scene_offset = move_toward(clock.scene_offset, goal, hours_per_second * delta)
	if not is_wanted and is_equal_approx(clock.scene_offset, goal):
		_end(clock)


func _end(clock: WorldClock) -> void:
	_scene_time = -1.0
	clock.scene_offset = 0.0
	clock.scene_weather = null


# Am Tag vorwärts bis zum Abend, in der Nacht auf dem kürzesten Weg.
func _hours_until_scene(clock: WorldClock) -> float:
	var hours: float = fposmod(hour - clock.hour(), 24.0)
	return hours if clock.is_daytime() or hours < 12.0 else hours - 24.0


func _is_wanted() -> bool:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	return is_visible_in_tree() and player != null and player.global_position.distance_to(global_position) <= radius \
		and not StoryScenes.is_waiting(get_tree())


func _clock() -> WorldClock:
	return get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
