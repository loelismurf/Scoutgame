# Wie hoch die gezeichnete Wegfläche über dem begehbaren Boden liegt. Ein Weg ist ein Band aus geraden Stücken; zwischen
# seinen Stützpunkten folgt er dem Gelände nicht genau. Schuhe und Spuren stehen darum auf dem Band, nicht auf dem Boden.
# Rechnet gleich wie ZoneBuilder._add_ground_band. Höhen der Stützpunkte werden gemerkt.
class_name PathSurface
extends RefCounted

const TILE_SIZE: float = 64.0

var _sampler: TerrainSampler
var _entries: Dictionary[TerrainPath, Dictionary] = {}  # Weg → path, samples, bounds, heights (Stützpunkt, Seite → Höhe)
var _tiles: Dictionary[Vector2i, Array] = {}
var _corners: Dictionary = {}  # Ecken der Bodendreiecke unter den Wegen → Höhe


func _init(sampler: TerrainSampler) -> void:
	_sampler = sampler


## Meter zwischen begehbarem Boden und Wegfläche oder Pflaster an (x, z); 0 = weder Weg noch Pflaster.
func lift_at(x: float, z: float) -> float:
	var pad: TerrainPad = _sampler.paved_pad_at(x, z)
	if pad != null:
		return pad.paved_lift
	var point: Vector2 = Vector2(x, z)
	var top: float = -INF
	for entry: Dictionary in _entries_near(x, z):
		if (entry.bounds as Rect2).has_point(point):
			top = maxf(top, _band_height(entry, point))
	return maxf(top - ZoneBuilder.surface_height(_sampler, x, z), 0.0) if top > -INF else 0.0


# Die Wege im Feld um diesen Punkt.
func _entries_near(x: float, z: float) -> Array:
	var key := Vector2i(floori(x / TILE_SIZE), floori(z / TILE_SIZE))
	if not _tiles.has(key):
		var entries: Array[Dictionary] = []
		for path: TerrainPath in _sampler.paths_in(Rect2(Vector2(key) * TILE_SIZE, Vector2.ONE * TILE_SIZE).grow(4.0)):
			if path.is_water or _sampler.data.ground_layer_index(path.swatch) < 0:
				continue
			if not _entries.has(path):
				var bounds := Rect2(path.points[0], Vector2.ZERO)
				for point: Vector2 in path.points:
					bounds = bounds.expand(point)
				var heights: Dictionary[Vector2i, float] = {}
				var raises: Dictionary[int, float] = {}
				_entries[path] = {"path": path, "samples": ZoneBuilder.resample(path.points),
					"bounds": bounds.grow(_half_width(path) + 1.0), "heights": heights, "raises": raises}
			entries.append(_entries[path])
		_tiles[key] = entries
	return _tiles[key]


func _half_width(path: TerrainPath) -> float:
	return path.width * 0.5 + _sampler.data.path_edge_width


# Höhe des Bandes an diesem Punkt, −INF neben dem Weg.
func _band_height(entry: Dictionary, point: Vector2) -> float:
	var samples: PackedVector2Array = entry.samples
	var path: TerrainPath = entry.path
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
	return ZoneBuilder.on_quad(_corner(entry, best, strip), _corner(entry, best, strip + 1),
		_corner(entry, best + 1, strip), _corner(entry, best + 1, strip + 1), u, v)


func _corner(entry: Dictionary, sample: int, side: int) -> float:
	var key := Vector2i(sample, side)
	var heights: Dictionary[Vector2i, float] = entry.heights
	if not heights.has(key):
		var samples: PackedVector2Array = entry.samples
		var place: Vector2 = _sampler.pushed_off_paving(samples[sample] \
			+ ZoneBuilder.band_side(samples, sample) * ZoneBuilder.band_offsets(_sampler, entry.path)[side])
		var raise: float = ZoneBuilder.band_raise(_sampler, entry.path, samples, sample, entry.raises, _corners)
		heights[key] = ZoneBuilder.corner_height(_sampler, place, _corners) + ZoneBuilder.band_lift(entry.path, side, raise)
	return heights[key]
