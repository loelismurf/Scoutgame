# Tempogefühl, wenn es ums Rennen geht (Fangtest, Streiche): Beim Rennen wird der Blick weiter und der Wind rauscht im Ohr, die
# Trommeln werden mit der Gefahr schneller, und im Versteck hört man das eigene Herz. Reine Darstellung: Wer sie anhängt, sagt
# ihr nur, wie ernst es ist (tension) und ob man das Herz hört.
# Werte: data/balancing/chase.tres, Gruppe «Tempogefühl». Trommeln gehören zum Regler «Musik», Wind und Herz zu «Effekte».
class_name ChaseFeel
extends Node

## Ein Takt hat acht Schritte. 1 = Schlag. Ist es ernst (tension 2), kommen die Schläge aus DRIVING dazu.
const LOW: Array[int] = [1, 0, 0, 1, 1, 0, 0, 0]
const HIGH: Array[int] = [0, 0, 1, 0, 0, 0, 1, 0]
const DRIVING: Array[int] = [0, 1, 0, 0, 0, 1, 0, 1]
const DRIVING_DB: float = -6.0
const STEPS_PER_BEAT: float = 2.0
## Leiser als dieser Anteil ist der Wind nicht mehr zu hören.
const QUIET: float = 0.02

const CONFIG: ChaseConfig = preload("res://data/balancing/chase.tres")

var player: Player
## Wie ernst ist die Lage? 0 ruhig, 1 unruhig, 2 ernst.
var tension: int = 0
var is_heart_heard: bool = false

var _rush: AudioStreamPlayer
var _rush_volume: float = 0.0
# Wie schnell ist die Figur? 0 = Gehen oder langsamer, 1 = Rennen. Weich nachgezogen.
var _speed_share: float = 0.0
var _step: float = 0.0
var _heart: float = 0.0


func _ready() -> void:
	var sound: SoundData = Sounds.find(&"rush")
	_rush_volume = sound.volume_db
	_rush = AudioStreamPlayer.new()
	_rush.stream = sound.streams[0]
	_rush.bus = sound.bus
	add_child(_rush)


func _exit_tree() -> void:
	if is_instance_valid(player) and player.is_inside_tree():
		player.get_camera_rig().extra_fov = 0.0


func _process(delta: float) -> void:
	_feel_speed(delta)
	_drum(delta)
	_beat_heart(delta)


func _feel_speed(delta: float) -> void:
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var share: float = clampf(inverse_lerp(player.config.walk_speed, player.config.sprint_speed, speed), 0.0, 1.0)
	_speed_share = lerpf(_speed_share, share, 1.0 - exp(-CONFIG.fov_speed * delta))
	player.get_camera_rig().extra_fov = _speed_share * CONFIG.sprint_fov
	if _speed_share > QUIET:
		_rush.volume_db = _rush_volume + linear_to_db(_speed_share)
		if not _rush.playing:
			_rush.play()
	elif _rush.playing:
		_rush.stop()


func _drum(delta: float) -> void:
	var tempo: float = drum_tempo(CONFIG, tension)
	if tempo <= 0.0:
		_step = 0.0
		return
	var before: int = floori(_step)
	_step += delta * tempo / 60.0 * STEPS_PER_BEAT
	if floori(_step) == before and _step > delta * tempo / 60.0 * STEPS_PER_BEAT:
		return
	var index: int = floori(_step) % LOW.size()
	if LOW[index] == 1:
		Sounds.play(&"drum_low")
	if HIGH[index] == 1:
		Sounds.play(&"drum_high")
	if tension >= 2 and DRIVING[index] == 1:
		Sounds.play(&"drum_high", DRIVING_DB)


## Schläge pro Minute bei dieser Gefahr (0 = still).
static func drum_tempo(config: ChaseConfig, tension: int) -> float:
	return config.drum_tempos[clampi(tension, 0, config.drum_tempos.size() - 1)]


func _beat_heart(delta: float) -> void:
	if not is_heart_heard:
		_heart = 0.0
		return
	_heart -= delta
	if _heart <= 0.0:
		_heart = 60.0 / CONFIG.heart_tempo
		Sounds.play(&"heartbeat")
