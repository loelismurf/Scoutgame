# Der Piepton beim Morsen: ein Sinuston, der nur ein- und ausgeblendet wird. So knackt es nicht bei jedem Zeichen.
class_name MorseTone
extends AudioStreamPlayer

const CONFIG: MorseConfig = preload("res://data/balancing/morse.tres")
const MIX_RATE: int = 44100
const SILENT_DB: float = -80.0


func _ready() -> void:
	bus = &"Interface"
	volume_db = SILENT_DB
	stream = _sine(CONFIG.tone_hz)


func set_on(is_on: bool) -> void:
	if is_on and not playing:
		play()
	volume_db = CONFIG.tone_db if is_on else SILENT_DB


# Eine Sekunde Sinus als Schleife: Bei ganzen Hertz passt das Ende genau auf den Anfang.
static func _sine(hertz: float) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(MIX_RATE * 2)
	for index: int in MIX_RATE:
		bytes.encode_s16(index * 2, roundi(sin(TAU * roundf(hertz) * index / MIX_RATE) * 24000.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = MIX_RATE
	wave.data = bytes
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = MIX_RATE
	return wave
