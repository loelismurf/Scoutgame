# Wie hoch die gezeichnete Wegfläche über dem begehbaren Boden liegt. Ein Weg ist ein Band aus geraden Stücken; zwischen
# seinen Stützpunkten folgt er dem Gelände nicht genau. Schuhe und Spuren stehen darum auf dem Band, nicht auf dem Boden.
# Rechnet gleich wie ZoneBuilder._add_ground_band. Höhen der Stützpunkte werden gemerkt.
class_name PathSurface
extends RefCounted

var _sampler: TerrainSampler
var _paths: Array[Dictionary] = []  # path, samples, bounds
var _heights: Dictionary[Vector3i, float] = {}  # Weg, Stützpunkt, Seite → Höhe


func _init(sampler: TerrainSampler) -> void:
	_sampler = sampler
	for path: TerrainPath in sampler.data.paths:
		if path.is_water or sampler.data.ground_layer_index(path.swatch) < 0:
			continue
		var bounds := Rect2(path.points[0], Vector2.ZERO)
		for point: Vector2 in path.points:
			bounds = bounds.expand(point)
		_paths.append({"path": path, "samples": ZoneBuilder.resample(path.points), "bounds": bounds.grow(_half_width(path) + 1.0)})


## Meter zwischen begehbarem Boden und Wegfläche oder Pflaster an (x, z); 0 = weder Weg noch Pflaster.
func lift_at(x: float, z: float) -> float:
	var pad: TerrainPad = _sampler.paved_pad_at(x, z)
	if pad != null:
		return pad.paved_lift
	var point: Vector2 = Vector2(x, z)
	var top: float = -INF
	for index: int in _paths.size():
		if (_paths[index].bounds as Rect2).has_point(point):
			top = maxf(top, _band_height(index, point))
	return maxf(top - ZoneBuilder.surface_height(_sampler, x, z), 0.0) if top > -INF else 0.0


func _half_width(path: TerrainPath) -> float:
	return path.width * 0.5 + _sampler.data.path_edge_width


# Höhe des Bandes an diesem Punkt, −INF neben dem Weg.
func _band_height(index: int, point: Vector2) -> float:
	var samples: PackedVector2Array = _paths[index].samples
	var path: TerrainPath = _paths[index].path
	var best: int = -1
	var best_distance: float = _half_width(path)
	for i: int in samples.size() - 1:
		var distance: float = Geometry2D.get_closest_point_to_segment(point, samples[i], samples[i + 1]).distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = i
	if best < 0:
		return -INF
	var along: Vector2 = samples[best + 1] - samples[best]
	var u: float = clampf((point - samples[best]).dot(along) / along.length_squared(), 0.0, 1.0)
	var across: float = (point - samples[best]).dot(Vector2(-along.y, along.x).normalized())
	var offsets: Array[float] = ZoneBuilder.band_offsets(_sampler, path)
	var strip: int = 0 if across < offsets[1] else (1 if across < offsets[2] else 2)
	var v: float = clampf((across - offsets[strip]) / (offsets[strip + 1] - offsets[strip]), 0.0, 1.0)
	var a: float = _corner(index, best, strip)
	var b: float = _corner(index, best, strip + 1)
	var c: float = _corner(index, best + 1, strip)
	var d: float = _corner(index, best + 1, strip + 1)
	if u + v <= 1.0:
		return a + (c - a) * u + (b - a) * v + path.lift
	return d + (c - d) * (1.0 - v) + (b - d) * (1.0 - u) + path.lift


func _corner(index: int, sample: int, side: int) -> float:
	var key := Vector3i(index, sample, side)
	if not _heights.has(key):
		var samples: PackedVector2Array = _paths[index].samples
		var place: Vector2 = _sampler.pushed_off_paving(samples[sample] \
			+ ZoneBuilder.band_side(samples, sample) * ZoneBuilder.band_offsets(_sampler, _paths[index].path)[side])
		_heights[key] = ZoneBuilder.surface_height(_sampler, place.x, place.y)
	return _heights[key]
