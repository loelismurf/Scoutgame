# Rauschen für das Gelände, das in jeder Entfernung genau ist.
#
# FastNoiseLite von Godot nimmt nur 32-Bit-Zahlen. Nahe der Mitte ist das genau genug, und Godot rechnet es schnell. Weiter draussen
# (ab EXACT_FROM) rechnet diese Klasse dasselbe Rauschen selbst mit 64 Bit: ein Nachbau von «OpenSimplex2S» mit Oktaven aus
# FastNoiseLite (MIT-Lizenz, siehe THIRD_PARTY_LICENSES.md). An der Grenze unterscheiden sich beide um weniger als ein Tausendstel.
# Dieselbe Rechnung steht in native/src/land.cpp (exact_noise); ist der Rechenkern da, wird er benutzt.
class_name LandNoise
extends RefCounted

## Ab diesem Abstand (Eingabewert, bei fast allen Rauschen Meter) wird genau gerechnet.
const EXACT_FROM: float = 8192.0
const PRIME_X: int = 501125321
const PRIME_Y: int = 1136930381
const HASH_FACTOR: int = 0x27d4eb2d
const WHOLE_32: int = 0xFFFFFFFF
const SQRT3: float = 1.7320508075688772
const SKEW: float = 0.5 * (SQRT3 - 1.0)
const G2: float = (3.0 - SQRT3) / 6.0
const MIDDLE: float = 1.0 - 2.0 * G2
const STRETCH: float = 2.0 * MIDDLE * (1.0 / G2 - 2.0)
const LOUDNESS: float = 18.24196194486065

static var _directions: PackedFloat64Array = _make_directions()

var source: FastNoiseLite
var frequency: float
var octaves: int
var gain: float
var lacunarity: float
var bounding: float
## Dasselbe für den Rechenkern, in der Reihenfolge von NoiseNumbers in native/src/land.h.
var numbers: PackedFloat64Array


func _init(noise: FastNoiseLite) -> void:
	source = noise
	frequency = noise.frequency
	octaves = noise.fractal_octaves
	gain = noise.fractal_gain
	lacunarity = noise.fractal_lacunarity
	var sum: float = 1.0
	var part: float = gain
	for octave: int in octaves - 1:
		sum += part
		part *= gain
	bounding = 1.0 / sum
	numbers = [noise.seed, frequency, octaves, gain, lacunarity, bounding]


## null, wenn es kein Rauschen gibt.
static func from(noise: FastNoiseLite) -> LandNoise:
	if noise == null:
		return null
	assert(noise.noise_type == FastNoiseLite.TYPE_SIMPLEX_SMOOTH and noise.fractal_type == FastNoiseLite.FRACTAL_FBM,
		"LandNoise kennt nur «Simplex Smooth» mit «FBM»")
	return LandNoise.new(noise)


## Wert zwischen −1 und 1 an dieser Stelle der Welt.
func at(x: float, z: float) -> float:
	if absf(x) < EXACT_FROM and absf(z) < EXACT_FROM:
		return source.get_noise_2d(x, z)
	if NativeCore.is_ready():
		return NativeCore.exact_noise(self, x, z)
	return exact(x, z)


func exact(x: float, z: float) -> float:
	x *= frequency
	z *= frequency
	var skew: float = (x + z) * SKEW
	x += skew
	z += skew
	var sum: float = 0.0
	var part: float = bounding
	for octave: int in octaves:
		sum += _simplex(source.seed + octave, x, z) * part
		x *= lacunarity
		z *= lacunarity
		part *= gain
	return sum


# Beiträge der vier nächsten Ecken des Dreiecksgitters. Welche das sind, entscheidet die Lage im Feld.
static func _simplex(noise_seed: int, x: float, y: float) -> float:
	var column: float = floorf(x)
	var row: float = floorf(y)
	var xi: float = x - column
	var yi: float = y - row
	var i: int = int(column) * PRIME_X
	var j: int = int(row) * PRIME_Y
	var t: float = (xi + yi) * G2
	var x0: float = xi - t
	var y0: float = yi - t
	var a0: float = 2.0 / 3.0 - x0 * x0 - y0 * y0
	var value: float = (a0 * a0) * (a0 * a0) * _slope(noise_seed, i, j, x0, y0)
	var a1: float = STRETCH * t + (-2.0 * MIDDLE * MIDDLE + a0)
	value += (a1 * a1) * (a1 * a1) * _slope(noise_seed, i + PRIME_X, j + PRIME_Y, x0 - MIDDLE, y0 - MIDDLE)
	var across: float = xi - yi
	if t > G2:
		if xi + across > 1.0:
			value += _corner(noise_seed, i + PRIME_X * 2, j + PRIME_Y, x0 + (3.0 * G2 - 2.0), y0 + (3.0 * G2 - 1.0))
		else:
			value += _corner(noise_seed, i, j + PRIME_Y, x0 + G2, y0 + (G2 - 1.0))
		if yi - across > 1.0:
			value += _corner(noise_seed, i + PRIME_X, j + PRIME_Y * 2, x0 + (3.0 * G2 - 1.0), y0 + (3.0 * G2 - 2.0))
		else:
			value += _corner(noise_seed, i + PRIME_X, j, x0 + (G2 - 1.0), y0 + G2)
	else:
		if xi + across < 0.0:
			value += _corner(noise_seed, i - PRIME_X, j, x0 + (1.0 - G2), y0 - G2)
		else:
			value += _corner(noise_seed, i + PRIME_X, j, x0 + (G2 - 1.0), y0 + G2)
		if yi < across:
			value += _corner(noise_seed, i, j - PRIME_Y, x0 - G2, y0 - (G2 - 1.0))
		else:
			value += _corner(noise_seed, i, j + PRIME_Y, x0 + G2, y0 + (G2 - 1.0))
	return value * LOUDNESS


static func _corner(noise_seed: int, i: int, j: int, x: float, y: float) -> float:
	var reach: float = 2.0 / 3.0 - x * x - y * y
	return (reach * reach) * (reach * reach) * _slope(noise_seed, i, j, x, y) if reach > 0.0 else 0.0


# Jede Ecke hat eine feste, zufällig wirkende Richtung. Gerechnet wird mit den unteren 32 Bit, wie im Original.
static func _slope(noise_seed: int, i: int, j: int, x: float, y: float) -> float:
	var mixed: int = (((noise_seed ^ i ^ j) & WHOLE_32) * HASH_FACTOR) & WHOLE_32
	var index: int = (mixed ^ (mixed >> 15)) & 254
	return x * _directions[index] + y * _directions[index + 1]


# 24 Richtungen im Abstand von 15 Grad, fünfmal hintereinander, und zum Auffüllen auf 128 noch acht davon.
static func _make_directions() -> PackedFloat64Array:
	var result: PackedFloat64Array = []
	var angles: Array = range(120).map(func(index: int) -> float: return 82.5 - index % 24 * 15.0)
	for angle: float in angles + [67.5, 22.5, -22.5, -67.5, -112.5, -157.5, 157.5, 112.5]:
		result.append(cos(deg_to_rad(angle)))
		result.append(cos(deg_to_rad(90.0 - angle)))  # der Sinus
	return result
