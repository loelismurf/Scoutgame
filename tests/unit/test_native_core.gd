# Der Rechenkern in C++ (native/) muss auf das letzte Bit dasselbe ausrechnen wie GDScript: Fehlt er bei jemandem, sieht die Welt
# sonst anders aus als bei den Mitspielern, und Bäume stehen woanders. Wer eine Formel ändert, merkt es hier.
extends GutTest

const HINT: String = "native/build.ps1 laufen lassen und das Projekt einmal im Editor öffnen"
## Dorf, Wald mit Grundstück, Schlucht, See, Ecke der Welt, offenes Land mit und ohne Dorf, 100 km und eine Million km weit draussen.
const ZONES: Array[Vector2i] = [Vector2i(2, 2), Vector2i(1, 2), Vector2i(2, 1), Vector2i(3, 0), Vector2i(-2, 5), Vector2i(4, 1),
	Vector2i(59, -55), Vector2i(26, 3), Vector2i(-390, 120), Vector2i(3_906_000, -3_906_000)]

var _data: WorldData
var _sampler: TerrainSampler
var _extra: Array[ScatterLayer]


func before_all() -> void:
	_data = load("res://data/world/tannental.tres")
	_extra = (load("res://data/world/nature_scans.tres") as NatureSet).extra_layers
	_sampler = TerrainSampler.new(_data)
	_sampler.keep_clear = [Vector3(-180, -10, 6), Vector3(60, 20, 4)]
	var lot := TerrainLot.new()
	lot.id = "test"
	lot.rect = Rect2(-120, 60, 24, 20)
	lot.height = 7.5
	_sampler.set_lots({"test": lot} as Dictionary[String, TerrainLot])


func after_each() -> void:
	NativeCore.enabled = true


func test_library_is_there() -> void:
	if not (OS.get_name() in ["Windows", "Linux"] and Engine.get_architecture_name() == "x86_64"):
		pass_test("Nur für Windows und Linux mit 64 Bit (Intel, AMD) gebaut, sonst rechnet GDScript")
		return
	assert_true(NativeCore.is_ready(), HINT)


func test_zones_are_exactly_equal() -> void:
	if not NativeCore.is_ready():
		pending(HINT)
		return
	for zone: Vector2i in ZONES:
		for detailed: bool in [true, false]:
			NativeCore.enabled = true
			var fast: Dictionary = ZoneBuilder.build(_sampler, zone, detailed, 1.0, 16.0, _extra)
			NativeCore.enabled = false
			var slow: Dictionary = ZoneBuilder.build(_sampler, zone, detailed, 1.0, 16.0, _extra)
			assert_eq(fast.keys(), slow.keys())
			for key: String in slow:
				# Als Bytes vergleichen: So zählt auch der kleinste Unterschied, und bei einem Fehler wird die Ausgabe nicht riesig.
				assert_true(var_to_bytes(fast[key]) == var_to_bytes(slow[key]), "Zone %s, %s: gleich" % [zone, key])


func test_small_cover_is_exactly_equal() -> void:
	if not NativeCore.is_ready():
		pending(HINT)
		return
	var picture: Image = CoverMap.build(_sampler, ZoneBuilder.build(_sampler, Vector2i(2, 2), true, 0.0)).cover
	var layer: CoverLayer = load("res://data/world/cover/gras_fein.tres")
	var list: PackedFloat32Array = GroundCover._make_lists(layer, 7001, 1.0, 1.0, 1)[0]
	var likes := Vector3(layer.in_meadow, layer.in_forest, layer.on_stones)
	for corner: Vector2 in [Vector2.ZERO, Vector2(192, 224), Vector2(480, 480)]:
		NativeCore.enabled = true
		var fast: PackedFloat32Array = GroundCover.pick(list, picture.get_data(), picture.get_width(), corner, likes)
		NativeCore.enabled = false
		var slow: PackedFloat32Array = GroundCover.pick(list, picture.get_data(), picture.get_width(), corner, likes)
		assert_gt(slow.size(), 0, "auf der Wiese wächst etwas")
		assert_true(fast == slow, "Ecke %s: gleich" % corner)


func test_game_works_without_the_library() -> void:
	NativeCore.enabled = false
	assert_false(NativeCore.is_ready())
	assert_eq(NativeCore.describe(_sampler, _data.zone_rect(Vector2i(2, 2)), 2.0).size(), 0, "leer heisst: GDScript rechnet")
