# Das eigene Rauschen (LandNoise) muss nahe der Mitte dasselbe Land ergeben wie Godots FastNoiseLite und in jeder Entfernung glatt sein.
extends GutTest

const MILLION_KM: float = 1.0e9

var _noises: Array[FastNoiseLite] = []


func before_all() -> void:
	var data: WorldData = load("res://data/world/tannental.tres")
	_noises = [data.noise, data.relief_noise, data.wildland.hill_noise, data.wildland.forest_noise, data.wildland.region_noise]


func after_each() -> void:
	NativeCore.enabled = true


func test_same_land_as_godot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for noise: FastNoiseLite in _noises:
		var exact: LandNoise = LandNoise.from(noise)
		var worst: float = 0.0
		for index: int in 2000:
			var x: float = rng.randf_range(-LandNoise.EXACT_FROM, LandNoise.EXACT_FROM)
			var z: float = rng.randf_range(-LandNoise.EXACT_FROM, LandNoise.EXACT_FROM)
			worst = maxf(worst, absf(exact.exact(x, z) - noise.get_noise_2d(x, z)))
		assert_lt(worst, 0.001, "Rauschen %d: grösster Unterschied %.6f" % [noise.seed, worst])


func test_native_core_is_equal() -> void:
	if not NativeCore.is_ready():
		pending("native/build.ps1 laufen lassen")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for noise: FastNoiseLite in _noises:
		var land: LandNoise = LandNoise.from(noise)
		for reach: float in [1.0e5, 1.0e7, MILLION_KM]:
			for index: int in 300:
				var x: float = rng.randf_range(-reach, reach)
				var z: float = rng.randf_range(-reach, reach)
				if land.exact(x, z) != NativeCore.exact_noise(land, x, z):
					fail_test("Rauschen %d bei %s/%s: %s statt %s" % [noise.seed, x, z, NativeCore.exact_noise(land, x, z), land.exact(x, z)])
					return
	pass_test("überall gleich")


# Godots eigenes Rauschen gibt so weit draussen Stufen von 64 m: Zwei Punkte im Abstand von 1 m wären gleich hoch.
func test_smooth_a_million_kilometres_away() -> void:
	var land: LandNoise = LandNoise.from(_noises[0])
	var steps: int = 0
	var last: float = land.at(MILLION_KM, -MILLION_KM)
	var biggest: float = 0.0
	for index: int in range(1, 200):
		var here: float = land.at(MILLION_KM + index, -MILLION_KM)
		steps += int(here != last)
		biggest = maxf(biggest, absf(here - last))
		last = here
	assert_eq(steps, 199, "jeder Meter hat seine eigene Höhe")
	assert_lt(biggest, 0.08, "und nirgends eine Stufe")
