#include "land.h"

#include <algorithm>
#include <cmath>
#include <cstring>

namespace {

const double PI = 3.1415926535897932384626433833;
const double TAU = 6.2831853071795864769252867666;
const float INF = INFINITY;

// Gleiche Werte wie in TerrainSampler, TerrainHill und TerrainMeadow.
const double TILE_SIZE = 64.0;
const double PATH_CALM_DISTANCE = 3.0;
const double GORGE_EDGE = 6.5;
const double GORGE_CALM_DISTANCE = 12.0;
const double BANK_WIDTH = 2.5;
const double LOT_CLEARANCE = 1.5;
const double BASIN_SHARE = 0.62;
const double SOFT_EDGE = 0.12;
const double ROUGH_EDGE = 0.3;
// Wie in LandRegions.
const double REGION_NODE = 256.0;
const int REGION_HILLS = 0, REGION_LIFT = 1, REGION_FOREST = 2, REGION_FIELDS = 3, REGION_VALUES = 4;

// Wie die gleichnamigen Funktionen in GDScript.
double clampf(double value, double low, double high) {
	return value < low ? low : (value > high ? high : value);
}

double lerpf(double from, double to, double weight) {
	return from + (to - from) * weight;
}

double smoothstep(double from, double to, double x) {
	double tolerance = std::max(0.00001 * std::fabs(from), 0.00001);
	if (from == to || std::fabs(from - to) < tolerance) {
		return from <= to ? (x <= from ? 0.0 : 1.0) : (x <= to ? 1.0 : 0.0);
	}
	double s = clampf((x - from) / (to - from), 0.0, 1.0);
	return s * s * (3.0 - 2.0 * s);
}

double rad_to_deg(double angle) {
	return angle * (180.0 / PI);
}

Vec2 vec(double x, double z) {
	return {(float)x, (float)z};
}

float length(float x, float y) {
	return std::sqrt(x * x + y * y);
}

float distance(Vec2 a, Vec2 b) {
	return length(a.x - b.x, a.y - b.y);
}

// Geometry2D.get_closest_point_to_segment
Vec2 closest_on_segment(Vec2 point, Vec2 a, Vec2 b) {
	float px = point.x - a.x, py = point.y - a.y;
	float nx = b.x - a.x, ny = b.y - a.y;
	float square = nx * nx + ny * ny;
	if (square < 1e-20f) {
		return a;
	}
	float d = (nx * px + ny * py) / square;
	if (d <= 0.0f) {
		return a;
	}
	if (d >= 1.0f) {
		return b;
	}
	return {a.x + nx * d, a.y + ny * d};
}

// TerrainSampler._distance_to
double distance_to_path(const std::vector<Vec2> &points, Vec2 point) {
	double best = INF;
	for (size_t i = 0; i + 1 < points.size(); i++) {
		Vec2 closest = closest_on_segment(point, points[i], points[i + 1]);
		float x = point.x - closest.x, y = point.y - closest.y;
		best = std::min(best, (double)(x * x + y * y));
	}
	return std::sqrt(best);
}

// TerrainSampler._nearest_on_line: Abstand und Anteil entlang der Linie
Vec2 nearest_on_line(const std::vector<Vec2> &points, Vec2 point) {
	double best = INF, best_along = 0.0, walked = 0.0;
	for (size_t i = 0; i + 1 < points.size(); i++) {
		Vec2 closest = closest_on_segment(point, points[i], points[i + 1]);
		double away = distance(point, closest);
		if (away < best) {
			best = away;
			best_along = walked + distance(points[i], closest);
		}
		walked += distance(points[i], points[i + 1]);
	}
	return vec(best, best_along / std::max(walked, 0.001));
}

// Liest eine Zahl nach der anderen, in der Reihenfolge von NativeCore.describe.
struct Reader {
	const double *at;

	double number() { return *at++; }
	int whole() { return (int)*at++; }
	bool yes() { return *at++ != 0.0; }
	Vec2 vec2() {
		Vec2 result = {(float)at[0], (float)at[1]};
		at += 2;
		return result;
	}
	Rect rect() {
		Rect result = {(float)at[0], (float)at[1], (float)at[2], (float)at[3]};
		at += 4;
		return result;
	}
	NoiseNumbers noise() {
		NoiseNumbers result = {(int64_t)at[0], at[1], (int)at[2], at[3], at[4], at[5]};
		at += 6;
		return result;
	}
	std::vector<Vec2> points() {
		std::vector<Vec2> result(whole());
		for (Vec2 &point : result) {
			point = vec2();
		}
		return result;
	}
};

// Höhe aus dem Raster einer Zone (ZoneBuilder._grid_height).
double grid_height(const Grid &grid, const float *heights, double x, double z) {
	double gx = (x - grid.x) / grid.step;
	double gz = (z - grid.z) / grid.step;
	int column = std::min(std::max((int)gx, 0), grid.count - 2);
	int row = std::min(std::max((int)gz, 0), grid.count - 2);
	double u = gx - column;
	double v = gz - row;
	const float *at = heights + row * grid.count + column;
	double h10 = at[1];
	double h01 = at[grid.count];
	if (u + v <= 1.0) {
		double h00 = at[0];
		return h00 + (h10 - h00) * u + (h01 - h00) * v;
	}
	double h11 = at[grid.count + 1];
	return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v);
}

// --- Genaues Rauschen (land_noise.gd): Nachbau von OpenSimplex2S aus FastNoiseLite, MIT-Lizenz ---

const double EXACT_FROM = 8192.0;
const int64_t PRIME_X = 501125321, PRIME_Y = 1136930381;
const double SQRT3 = 1.7320508075688772;
const double SKEW = 0.5 * (SQRT3 - 1.0);
const double G2 = (3.0 - SQRT3) / 6.0;
const double MIDDLE = 1.0 - 2.0 * G2;
const double STRETCH = 2.0 * MIDDLE * (1.0 / G2 - 2.0);
const double LOUDNESS = 18.24196194486065;

struct Directions {
	double at[256];

	explicit Directions(const Engine &engine) {
		const double rest[] = {67.5, 22.5, -22.5, -67.5, -112.5, -157.5, 157.5, 112.5};
		for (int i = 0; i < 128; i++) {
			double angle = i < 120 ? 82.5 - i % 24 * 15.0 : rest[i - 120];
			at[i * 2] = engine.cos(angle * (PI / 180.0));
			at[i * 2 + 1] = engine.cos((90.0 - angle) * (PI / 180.0));
		}
	}
};

double noise_slope(const double *directions, int64_t seed, int64_t i, int64_t j, double x, double y) {
	uint32_t mixed = (uint32_t)(seed ^ i ^ j) * 0x27d4eb2du;
	uint32_t index = (mixed ^ (mixed >> 15)) & 254u;
	return x * directions[index] + y * directions[index + 1];
}

double noise_corner(const double *directions, int64_t seed, int64_t i, int64_t j, double x, double y) {
	double reach = 2.0 / 3.0 - x * x - y * y;
	return reach > 0.0 ? (reach * reach) * (reach * reach) * noise_slope(directions, seed, i, j, x, y) : 0.0;
}

// LandNoise._simplex
double simplex(const double *directions, int64_t seed, double x, double y) {
	double column = std::floor(x), row = std::floor(y);
	double xi = x - column, yi = y - row;
	int64_t i = (int64_t)column * PRIME_X, j = (int64_t)row * PRIME_Y;
	double t = (xi + yi) * G2;
	double x0 = xi - t, y0 = yi - t;
	double a0 = 2.0 / 3.0 - x0 * x0 - y0 * y0;
	double value = (a0 * a0) * (a0 * a0) * noise_slope(directions, seed, i, j, x0, y0);
	double a1 = STRETCH * t + (-2.0 * MIDDLE * MIDDLE + a0);
	value += (a1 * a1) * (a1 * a1) * noise_slope(directions, seed, i + PRIME_X, j + PRIME_Y, x0 - MIDDLE, y0 - MIDDLE);
	double across = xi - yi;
	if (t > G2) {
		if (xi + across > 1.0) {
			value += noise_corner(directions, seed, i + PRIME_X * 2, j + PRIME_Y, x0 + (3.0 * G2 - 2.0), y0 + (3.0 * G2 - 1.0));
		} else {
			value += noise_corner(directions, seed, i, j + PRIME_Y, x0 + G2, y0 + (G2 - 1.0));
		}
		if (yi - across > 1.0) {
			value += noise_corner(directions, seed, i + PRIME_X, j + PRIME_Y * 2, x0 + (3.0 * G2 - 1.0), y0 + (3.0 * G2 - 2.0));
		} else {
			value += noise_corner(directions, seed, i + PRIME_X, j, x0 + (G2 - 1.0), y0 + G2);
		}
	} else {
		if (xi + across < 0.0) {
			value += noise_corner(directions, seed, i - PRIME_X, j, x0 + (1.0 - G2), y0 - G2);
		} else {
			value += noise_corner(directions, seed, i + PRIME_X, j, x0 + (G2 - 1.0), y0 + G2);
		}
		if (yi < across) {
			value += noise_corner(directions, seed, i, j - PRIME_Y, x0 - G2, y0 - (G2 - 1.0));
		} else {
			value += noise_corner(directions, seed, i, j + PRIME_Y, x0 + G2, y0 + (G2 - 1.0));
		}
	}
	return value * LOUDNESS;
}

}  // namespace

double exact_noise(const Engine &engine, const NoiseNumbers &noise, double x, double z) {
	static const Directions directions(engine);
	x *= noise.frequency;
	z *= noise.frequency;
	double skew = (x + z) * SKEW;
	x += skew;
	z += skew;
	double sum = 0.0, part = noise.bounding;
	for (int octave = 0; octave < noise.octaves; octave++) {
		sum += simplex(directions.at, noise.seed + octave, x, z) * part;
		x *= noise.lacunarity;
		z *= noise.lacunarity;
		part *= noise.gain;
	}
	return sum;
}

bool Rect::has(Vec2 point) const {
	return point.x >= x && point.y >= y && point.x < x + width && point.y < y + height;
}

Rect Rect::grown(float amount) const {
	return {x - amount, y - amount, width + amount * 2.0f, height + amount * 2.0f};
}

double Lot::distance_to(double px, double pz) const {
	Vec2 point = vec(px, pz);
	Vec2 inside = {std::min(std::max(point.x, rect.x), rect.x + rect.width), std::min(std::max(point.y, rect.y), rect.y + rect.height)};
	return distance(point, inside);
}

Layer::Layer(const double *numbers) {
	Reader in = {numbers};
	area = in.rect();
	seed = (int64_t)in.number();
	last_scene = (int64_t)in.number();
	spacing = in.number();
	density = in.number();
	min_scale = in.number();
	max_scale = in.number();
	noise_threshold = in.number();
	clearance = in.number();
	max_slope = in.number();
	lake_from = in.number();
	lake_to = in.number();
	asks_noise = in.yes();
	asks_meadow = in.yes();
	wants_meadow = in.yes();
	asks_wild_forest = in.yes();
	wants_wild_forest = in.yes();
	avoids_pads = in.yes();
	grows_in_snow = in.yes();
	grows_in_lake = in.yes();
	floats = in.yes();
	is_decoration = in.yes();
}

Land::Land(const Engine &engine_functions, const double *numbers, void *const noises[4]) : engine(engine_functions) {
	Reader in = {numbers};
	origin_x = in.number();
	origin_z = in.number();
	Noise *all[] = {&ground_noise, &relief_noise, &hill_noise, &forest_noise};
	for (int i = 0; i < 4; i++) {
		all[i]->source = noises[i];
		all[i]->numbers = in.noise();
	}
	core = in.number();
	base_height = in.number();
	noise_amplitude = in.number();
	relief_amplitude = in.number();
	has_planner = in.yes();
	hill_amplitude = in.number();
	blend_width = in.number();
	rail_z = in.number();
	rail_flat_width = in.number();
	rail_blend_width = in.number();
	rail_lift_width = in.number();
	has_wild = in.yes();
	forest_threshold = in.number();
	has_forest = in.yes();
	forest_area = in.rect();
	forest_edge = in.number();
	layer_count = in.whole();
	ground = in.whole();
	forest_floor = in.whole();
	high_ground = in.whole();
	steep = in.whole();
	snow = in.whole();
	shore = in.whole();
	blend_height = in.number();
	blend_angle = in.number();
	high_ground_height = in.number();
	steep_angle = in.number();
	snow_height = in.number();
	ramps.resize(in.whole());
	for (Ramp &ramp : ramps) {
		ramp.direction = in.vec2();
		ramp.start = in.number();
		ramp.end = in.number();
		ramp.height = in.number();
	}
	first_node_x = in.whole();
	first_node_z = in.whole();
	nodes_x = in.whole();
	nodes_z = in.whole();
	region_nodes.resize((size_t)nodes_x * nodes_z * REGION_VALUES);
	for (double &value : region_nodes) {
		value = in.number();
	}
	first_tile_x = in.whole();
	first_tile_z = in.whole();
	tiles_x = in.whole();
	tiles_z = in.whole();
	tiles.resize((size_t)tiles_x * tiles_z);
	for (Tile &tile : tiles) {
		tile.hills.resize(in.whole());
		for (Hill &hill : tile.hills) {
			hill.center = in.vec2();
			hill.radius = in.number();
			hill.height = in.number();
			hill.has_water = in.yes();
			hill.water_level = in.number();
			hill.basin_depth = in.number();
		}
		tile.paths.resize(in.whole());
		for (Path &path : tile.paths) {
			path.bounds = in.rect();
			path.width = in.number();
			path.depth = in.number();
			path.is_water = in.yes();
			path.flattens = in.yes();
			path.points = in.points();
		}
		tile.gorges.resize(in.whole());
		for (Gorge &gorge : tile.gorges) {
			gorge.bounds = in.rect();
			gorge.rim = in.number();
			gorge.floor = in.number();
			gorge.depth_start = in.number();
			gorge.depth_end = in.number();
			gorge.points = in.points();
		}
		tile.pads.resize(in.whole());
		for (Pad &pad : tile.pads) {
			pad.center = in.vec2();
			pad.radius = in.number();
			pad.falloff = in.number();
			pad.height = in.number();
			pad.paved_radius = in.number();
		}
		tile.meadows.resize(in.whole());
		for (Meadow &meadow : tile.meadows) {
			meadow.center = in.vec2();
			meadow.extent = in.vec2();
		}
		tile.keep_clear.resize(in.whole());
		for (Spot &spot : tile.keep_clear) {
			Vec2 place = in.vec2();
			spot = {place.x, place.y, (float)in.number()};
		}
		tile.lots.resize(in.whole());
		for (Lot &lot : tile.lots) {
			lot.rect = in.rect();
			lot.height = in.number();
			lot.falloff = in.number();
		}
	}
}

const Tile &Land::tile_at(double x, double z) const {
	int column = (int)std::floor(x / TILE_SIZE) - first_tile_x;
	int row = (int)std::floor(z / TILE_SIZE) - first_tile_z;
	column = std::min(std::max(column, 0), tiles_x - 1);
	row = std::min(std::max(row, 0), tiles_z - 1);
	return tiles[(size_t)row * tiles_x + column];
}

// LandNoise.at: nahe der Mitte rechnet Godot, weiter draussen genau.
double Land::noise(const Noise &noise, double world_x, double world_z) const {
	if (std::fabs(world_x) < EXACT_FROM && std::fabs(world_z) < EXACT_FROM) {
		return engine.noise(noise.source, world_x, world_z);
	}
	return exact_noise(engine, noise.numbers, world_x, world_z);
}

// --- Höhe -----------------------------------------------------------------------------------

// TerrainSampler.height_in
double Land::height(const Tile &tile, double x, double z) const {
	Vec2 here = vec(x, z);
	double world_x = x + origin_x, world_z = z + origin_z;
	double height = base_height + ramp_height(world_x, world_z) + hill_height(tile, x, z);
	if (has_planner) {
		height += wild_hills(world_x, world_z);
	}
	double calm = 0.0;
	for (const Path &path : tile.paths) {
		if (!path.bounds.has(here)) {
			continue;
		}
		double away = distance_to_path(path.points, here);
		double half = path.width * 0.5;
		if (path.flattens) {
			calm = std::max(calm, 1.0 - smoothstep(half, half + PATH_CALM_DISTANCE, away));
		}
		if (path.is_water) {
			height -= path.depth * (1.0 - smoothstep(half * 0.5, half + BANK_WIDTH, away));
		}
	}
	for (const Gorge &gorge : tile.gorges) {
		if (!gorge.bounds.has(here)) {
			continue;
		}
		Vec2 nearest = nearest_on_line(gorge.points, here);
		calm = std::max(calm, 1.0 - smoothstep(gorge.rim + GORGE_EDGE, gorge.rim + GORGE_CALM_DISTANCE, nearest.x));
		height -= lerpf(gorge.depth_start, gorge.depth_end, nearest.y) * (1.0 - smoothstep(gorge.floor, gorge.rim, nearest.x));
	}
	if (ground_noise.source) {
		height += noise(ground_noise, world_x, world_z) * noise_amplitude * (1.0 - calm);
	}
	if (relief_noise.source) {
		height += noise(relief_noise, world_x, world_z) * relief_amplitude * (1.0 - calm);
	}
	for (const Pad &pad : tile.pads) {
		double weight = 1.0 - smoothstep(pad.radius, pad.radius + pad.falloff, distance(here, pad.center));
		height = lerpf(height, pad.height, weight);
	}
	for (const Lot &lot : tile.lots) {
		height = lerpf(height, lot.height, 1.0 - smoothstep(0.0, lot.falloff, lot.distance_to(x, z)));
	}
	return height;
}

// TerrainSampler.ramp_height; (x, z) ab der Mitte der Welt
double Land::ramp_height(double x, double z) const {
	double height = 0.0;
	for (const Ramp &ramp : ramps) {
		height += ramp.height * smoothstep(ramp.start, ramp.end, x * ramp.direction.x + z * ramp.direction.y);
	}
	return height;
}

// TerrainSampler.hill_height
double Land::hill_height(const Tile &tile, double x, double z) const {
	double height = 0.0;
	Vec2 point = vec(x, z);
	for (const Hill &hill : tile.hills) {
		double away = distance(point, hill.center);
		if (away < hill.radius) {
			height += hill.height * 0.5 * (1.0 + engine.cos(PI * away / hill.radius));
			double basin = hill.radius * BASIN_SHARE;
			if (hill.basin_depth > 0.0 && away < basin) {
				height -= hill.basin_depth * 0.5 * (1.0 + engine.cos(PI * away / basin));
			}
		}
	}
	return height;
}

// LandRegions.hills, forest_threshold und golden_fields: ein Wert der Gegend; (x, z) ab der Mitte der Welt
double Land::region(double x, double z, int which) const {
	double column = std::floor(x / REGION_NODE), row = std::floor(z / REGION_NODE);
	double along = x / REGION_NODE - column, across = z / REGION_NODE - row;
	int left = std::min(std::max((int)(column - first_node_x), 0), nodes_x - 2);
	int top = std::min(std::max((int)(row - first_node_z), 0), nodes_z - 2);
	const double *upper = &region_nodes[((size_t)top * nodes_x + left) * REGION_VALUES + which];
	const double *lower = upper + (size_t)nodes_x * REGION_VALUES;
	double above = upper[0] + (upper[REGION_VALUES] - upper[0]) * along;
	double below = lower[0] + (lower[REGION_VALUES] - lower[0]) * along;
	return above + (below - above) * across;
}

// WildPlanner.hills_at; (x, z) ab der Mitte der Welt
double Land::wild_hills(double x, double z) const {
	double out = std::max(std::fabs(x), std::fabs(z)) - core;
	if (out <= 0.0 || !hill_noise.source) {
		return 0.0;
	}
	double amount = smoothstep(0.0, blend_width, out);
	double from_rail = std::fabs(z - rail_z);
	amount *= smoothstep(rail_flat_width, rail_flat_width + rail_blend_width, from_rail);
	double lift = smoothstep(rail_flat_width, rail_flat_width + rail_lift_width, from_rail);
	return noise(hill_noise, x, z) * region(x, z, REGION_HILLS) * amount + region(x, z, REGION_LIFT) * lift;
}

void Land::height_grid(const Grid &grid, float *heights) const {
	for (int row = 0; row < grid.count; row++) {
		double z = grid.z + row * grid.step;
		for (int column = 0; column < grid.count; column++) {
			double x = grid.x + column * grid.step;
			*heights++ = (float)height(tile_at(x, z), x, z);
		}
	}
}

// --- Bodenschichten --------------------------------------------------------------------------

double Land::edge_noise(double x, double z) const {
	return ground_noise.source ? noise(ground_noise, (x + origin_x) * 1.7 + 5000.0, (z + origin_z) * 1.7 - 3000.0) : 0.0;
}

bool Land::is_wild(double x, double z) const {
	return std::max(std::fabs(x + origin_x), std::fabs(z + origin_z)) >= core;
}

double Land::wild_forest(const Tile &tile, double x, double z) const {
	if (!has_wild || !forest_noise.source) {
		return -1.0;
	}
	double world_x = x + origin_x, world_z = z + origin_z;
	double value = noise(forest_noise, world_x, world_z) + edge_noise(x, z) * 0.3 - region(world_x, world_z, REGION_FOREST);
	double near = 1.0 - smoothstep(0.0, 130.0, std::max(std::fabs(world_x), std::fabs(world_z)) - core);
	if (near > 0.0) {
		bool wooded = world_x < -core || world_z < -core * 0.4;
		value = lerpf(value, wooded ? 0.35 : -0.35, near);
	}
	Vec2 here = vec(x, z);
	for (const Pad &pad : tile.pads) {
		double to_center = distance(pad.center, here);
		value = std::min(value, lerpf(-0.4, 0.5, smoothstep(pad.radius * 0.9, pad.radius + pad.falloff + 10.0, to_center)));
	}
	for (const Lot &lot : tile.lots) {
		value = std::min(value, lerpf(-0.4, 0.5, smoothstep(0.0, lot.falloff + 4.0, lot.distance_to(x, z))));
	}
	return value;
}

double Land::meadow_amount(const Tile &tile, double x, double z, double edge) const {
	double amount = 0.0;
	Vec2 here = vec(x, z);
	for (const Meadow &meadow : tile.meadows) {
		double reach = length((here.x - meadow.center.x) / meadow.extent.x, (here.y - meadow.center.y) / meadow.extent.y);
		if (reach <= 1.0 + ROUGH_EDGE + SOFT_EDGE) {
			amount = std::max(amount, 1.0 - smoothstep(1.0 - SOFT_EDGE, 1.0 + SOFT_EDGE, reach + edge * ROUGH_EDGE));
		}
	}
	return amount;
}

double Land::forest_amount(const Tile &tile, double x, double z) const {
	if (has_wild && is_wild(x, z)) {
		return smoothstep(-0.05, 0.05, wild_forest(tile, x, z));
	}
	if (!has_forest || !forest_area.has(vec(x + origin_x, z + origin_z))) {
		return 0.0;
	}
	double edge = edge_noise(x, z);
	return smoothstep(forest_edge - 0.08, forest_edge + 0.08, edge) * (1.0 - meadow_amount(tile, x, z, edge));
}

Land::Nearest Land::nearest_path(const Tile &tile, double x, double z, double max_distance) const {
	Nearest nearest = {INF, false};
	Vec2 here = vec(x, z);
	for (const Path &path : tile.paths) {
		if (!path.bounds.grown((float)max_distance).has(here)) {
			continue;
		}
		double edge = distance_to_path(path.points, here) - path.width * 0.5;
		if (edge < nearest.edge) {
			nearest = {edge, path.is_water};
		}
	}
	return nearest;
}

double Land::shore_amount(const Tile &tile, double x, double z, double height) const {
	double amount = 0.0;
	Nearest nearest = nearest_path(tile, x, z, BANK_WIDTH + 2.0);
	if (nearest.is_water) {
		amount = 1.0 - smoothstep(BANK_WIDTH - 1.0, BANK_WIDTH + 1.0, nearest.edge);
	}
	for (const Hill &hill : tile.hills) {
		if (hill.has_water && distance(vec(x, z), hill.center) < hill.radius) {
			amount = std::max(amount, 1.0 - smoothstep(hill.water_level + 0.2, hill.water_level + 1.2, height));
		}
	}
	return amount;
}

void Land::paint(float *weights, int index, double amount) const {
	if (index < 0 || amount <= 0.0) {
		return;
	}
	for (int i = 0; i < GROUND_LAYERS; i++) {
		weights[i] = (float)(weights[i] * (1.0 - amount));
	}
	weights[index] = (float)(weights[index] + amount);
}

// TerrainSampler.paint_ground
void Land::paint_ground(float *weights, const Tile &tile, double x, double z, double height, double slope) const {
	std::memset(weights, 0, sizeof(float) * GROUND_LAYERS);
	paint(weights, ground, 1.0);
	double forest = forest_amount(tile, x, z);
	paint(weights, forest_floor, forest);
	double dry = smoothstep(high_ground_height - blend_height, high_ground_height + blend_height, height);
	double fields = has_planner ? region(x + origin_x, z + origin_z, REGION_FIELDS) : 0.0;
	if (fields > 0.0) {
		dry = std::max(dry, fields * smoothstep(-0.03, 0.03, edge_noise(x, z)) * (1.0 - forest));
	}
	paint(weights, high_ground, dry);
	paint(weights, steep, smoothstep(steep_angle - blend_angle, steep_angle + blend_angle, slope));
	double white = smoothstep(snow_height - blend_height, snow_height + blend_height, height);
	if (white > 0.0) {
		white *= 1.0 - smoothstep(steep_angle + 5.0, steep_angle + 15.0, slope);
	}
	paint(weights, snow, white);
	paint(weights, shore, shore_amount(tile, x, z, height));
}

void Land::ground_look(const Grid &grid, const float *heights, float *vertices, float *normals, float *colors, float *custom) const {
	float weights[GROUND_LAYERS];
	int count = grid.count;
	double step = grid.step;
	for (int row = 0; row < count; row++) {
		double z = grid.z + row * step;
		for (int column = 0; column < count; column++) {
			double x = grid.x + column * step;
			const float *at = heights + row * count + column;
			// Am Zonenrand liegen Nachbarn ausserhalb: dann direkt rechnen, damit die Ränder zusammenpassen.
			double left = column > 0 ? at[-1] : height(tile_at(x - step, z), x - step, z);
			double right = column < count - 1 ? at[1] : height(tile_at(x + step, z), x + step, z);
			double back = row > 0 ? at[-count] : height(tile_at(x, z - step), x, z - step);
			double front = row < count - 1 ? at[count] : height(tile_at(x, z + step), x, z + step);
			float nx = (float)(left - right), ny = (float)(2.0 * step), nz = (float)(back - front);
			float size = std::sqrt(nx * nx + ny * ny + nz * nz);
			nx /= size;
			ny /= size;
			nz /= size;
			double slope = rad_to_deg(engine.acos(clampf(ny, -1.0, 1.0)));
			paint_ground(weights, tile_at(x, z), x, z, *at, slope);
			*vertices++ = (float)x;
			*vertices++ = *at;
			*vertices++ = (float)z;
			*normals++ = nx;
			*normals++ = ny;
			*normals++ = nz;
			for (int i = 0; i < 4; i++) {
				*colors++ = weights[i];
				*custom++ = weights[4 + i];
			}
		}
	}
}

// --- Streu-Objekte ---------------------------------------------------------------------------

// ZoneBuilder._may_grow
bool Land::may_grow(const Layer &layer, const Tile &tile, double x, double z) const {
	if (layer.asks_wild_forest) {
		double forest = wild_forest(tile, x, z);
		if (layer.wants_wild_forest ? forest <= 0.0 : forest > -0.06) {
			return false;
		}
	}
	double edge = layer.asks_noise || (layer.asks_meadow && !tile.meadows.empty()) ? edge_noise(x, z) : 0.0;
	if (layer.asks_noise && edge <= layer.noise_threshold) {
		return false;
	}
	if (layer.asks_meadow && (meadow_amount(tile, x, z, edge) > 0.5) != layer.wants_meadow) {
		return false;
	}
	Vec2 here = vec(x, z);
	for (const Pad &pad : tile.pads) {
		double away = distance(here, pad.center);
		if ((layer.avoids_pads && away - pad.radius < layer.clearance) || (pad.paved_radius > 0.0 && away < pad.paved_radius)) {
			return false;
		}
	}
	for (const Gorge &gorge : tile.gorges) {
		if (gorge.bounds.has(here) && nearest_on_line(gorge.points, here).x - gorge.rim < layer.clearance) {
			return false;
		}
	}
	Nearest nearest = nearest_path(tile, x, z, layer.clearance + 2.0);
	if (nearest.edge < (nearest.is_water ? std::max(layer.clearance, BANK_WIDTH) : layer.clearance)) {
		return false;
	}
	for (const Spot &spot : tile.keep_clear) {
		if (distance(here, {spot.x, spot.z}) < spot.reach) {
			return false;
		}
	}
	for (const Lot &lot : tile.lots) {
		if (lot.distance_to(x, z) < LOT_CLEARANCE) {
			return false;
		}
	}
	return true;
}

// ZoneBuilder._find_spots
void Land::find_spots(const Grid &grid, const float *heights, const Layer &layer, const float *free_spots, int64_t free_count,
		void *rng, std::vector<double> &spots) const {
	double half = grid.step * 0.5;
	// Die Zellen zählen ab der Mitte der Welt, damit der Bewuchs über Zonengrenzen hinweg zusammenpasst.
	double from_x = layer.area.x + origin_x, from_z = layer.area.y + origin_z;
	double end_x = from_x + layer.area.width, end_z = from_z + layer.area.height;
	int64_t last_x = (int64_t)std::ceil(end_x / layer.spacing), last_z = (int64_t)std::ceil(end_z / layer.spacing);
	for (int64_t cell_z = (int64_t)std::floor(from_z / layer.spacing); cell_z < last_z; cell_z++) {
		for (int64_t cell_x = (int64_t)std::floor(from_x / layer.spacing); cell_x < last_x; cell_x++) {
			engine.seed_from_cell(rng, layer.seed, (int32_t)cell_x, (int32_t)cell_z);
			double x = (cell_x + engine.randf(rng)) * layer.spacing - origin_x;
			double z = (cell_z + engine.randf(rng)) * layer.spacing - origin_z;
			if (engine.randf(rng) >= layer.density || !layer.area.has(vec(x, z))) {
				continue;
			}
			int64_t scene = engine.randi_range(rng, 0, layer.last_scene);
			const Tile &tile = tile_at(x, z);
			if (!may_grow(layer, tile, x, z)) {
				continue;
			}
			bool is_free = true;
			for (int64_t i = 0; layer.is_decoration && is_free && i < free_count; i++) {
				const float *spot = free_spots + i * 3;  // x, z, Umkreis
				is_free = !(std::fabs(spot[0] - x) < spot[2] && std::fabs(spot[1] - z) < spot[2]);
			}
			if (!is_free) {
				continue;
			}
			double height = grid_height(grid, heights, x, z);
			if (!layer.grows_in_snow && height > snow_height) {
				continue;
			}
			// Der erste See an dieser Stelle (TerrainSampler.lake_level_in); is_under_lake_in fragt alle.
			double lake_level = -INFINITY;
			bool is_under_lake = false;
			for (const Hill &hill : tile.hills) {
				if (hill.has_water && distance(vec(x, z), hill.center) < hill.radius) {
					if (lake_level == -INFINITY) {
						lake_level = hill.water_level;
					}
					is_under_lake = is_under_lake || height < hill.water_level + 0.3;
				}
			}
			if (layer.grows_in_lake) {
				double depth = lake_level - height;
				if (depth < layer.lake_from || depth > layer.lake_to) {
					continue;
				}
			} else if (is_under_lake) {
				continue;
			}
			double dx = grid_height(grid, heights, x + half, z) - grid_height(grid, heights, x - half, z);
			double dz = grid_height(grid, heights, x, z + half) - grid_height(grid, heights, x, z - half);
			if (rad_to_deg(engine.atan(length((float)dx, (float)dz) / grid.step)) > layer.max_slope) {
				continue;
			}
			double yaw = engine.randf(rng) * TAU;
			double size = engine.randf_range(rng, layer.min_scale, layer.max_scale);
			const double found[SPOT_NUMBERS] = {(double)cell_x, (double)cell_z, x, layer.floats ? lake_level : height, z, (double)scene, yaw, size};
			spots.insert(spots.end(), found, found + SPOT_NUMBERS);
		}
	}
}

// --- Kleinkram am Boden ----------------------------------------------------------------------

int64_t pick_cover(const float *list, int64_t pieces, const uint8_t *map, int side, Vec2 corner, const float likes[3], float *picked) {
	const int NUMBERS = 16, GROWS_FROM = 12;
	const double PIXELS_PER_METER = 2.0, SPARE = 0.004;
	int64_t count = 0;
	for (const float *piece = list; piece < list + pieces * NUMBERS; piece += NUMBERS) {
		double x = clampf(corner.x + piece[3] * PIXELS_PER_METER - 0.5, 0.0, side - 1.0);
		double y = clampf(corner.y + piece[11] * PIXELS_PER_METER - 0.5, 0.0, side - 1.0);
		int column = std::min((int)x, side - 2);
		int row = std::min((int)y, side - 2);
		double u = x - column;
		double v = y - row;
		const uint8_t *a = map + (row * side + column) * 4;
		const uint8_t *c = a + side * 4;
		double growth = 0.0;
		for (int kind = 0; kind < 3; kind++) {
			growth += likes[kind] * lerpf(lerpf(a[kind], a[4 + kind], u), lerpf(c[kind], c[4 + kind], u), v) / 255.0;
		}
		if (growth > piece[GROWS_FROM] * 0.95 - SPARE) {
			std::memcpy(picked + count * NUMBERS, piece, sizeof(float) * NUMBERS);
			count++;
		}
	}
	return count;
}
