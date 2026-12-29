// Die Landschaft als reine Zahlen: Höhen, Bodenschichten, Standorte von Bäumen, Steinen und Gras.
//
// Hier steht dieselbe Rechnung wie in TerrainSampler und ZoneBuilder (scripts/world/terrain/), Zeile für Zeile und auf das
// letzte Bit gleich. Wer dort eine Formel ändert, ändert sie auch hier; tests/unit/test_native_core.gd vergleicht beide.
// Diese Datei kennt Godot nicht: Zahlen kommen herein, Zahlen gehen hinaus. Die Verbindung zu Godot ist godot_bridge.cpp.
//
// Gleich auf das letzte Bit heisst auch: GDScript rechnet mit «double», aber Vector2, Vector3, Rect2 und PackedFloat32Array
// speichern «float». Darum steht hier überall genau der Typ, den GDScript an dieser Stelle benutzt.
#pragma once

#include <cstdint>
#include <vector>

// Funktionen, die das Ergebnis aus Godot selbst nehmen, damit es überall gleich ist (Zufall, Rauschen, Winkel).
struct Engine {
	double (*cos)(double);
	double (*acos)(double);
	double (*atan)(double);
	double (*noise)(void *noise, double x, double z);
	void (*seed_from_cell)(void *rng, int64_t seed, int32_t cell_x, int32_t cell_z);  // rng.seed = hash(Vector3i(…))
	double (*randf)(void *rng);
	int64_t (*randi_range)(void *rng, int64_t from, int64_t to);
	double (*randf_range)(void *rng, double from, double to);
};

struct Vec2 {
	float x, y;
};

struct Rect {
	float x, y, width, height;

	bool has(Vec2 point) const;
	Rect grown(float amount) const;
};

struct Hill {
	Vec2 center;
	double radius, height, water_level, basin_depth;
	bool has_water;
};

struct Path {
	std::vector<Vec2> points;
	Rect bounds;
	double width, depth;
	bool is_water, flattens;
};

struct Gorge {
	std::vector<Vec2> points;
	Rect bounds;
	double rim, floor, depth_start, depth_end;
};

struct Pad {
	Vec2 center;
	double radius, falloff, height, paved_radius;
};

struct Meadow {
	Vec2 center, extent;
};

struct Lot {
	Rect rect;
	double height, falloff;

	double distance_to(double x, double z) const;
};

struct Ramp {
	Vec2 direction;
	double start, end, height;
};

struct Spot {
	float x, z, reach;
};

// Was in und um ein Feld von 64 × 64 m liegt (TerrainSampler.Tile).
struct Tile {
	std::vector<Hill> hills;
	std::vector<Path> paths;
	std::vector<Gorge> gorges;
	std::vector<Pad> pads;
	std::vector<Meadow> meadows;
	std::vector<Spot> keep_clear;
	std::vector<Lot> lots;
};

// Eine Streu-Schicht (ScatterLayer), so weit _find_spots sie braucht.
struct Layer {
	Rect area;
	int64_t seed, last_scene;
	double spacing, density, min_scale, max_scale, noise_threshold, clearance, max_slope, lake_from, lake_to;
	bool asks_noise, asks_meadow, wants_meadow, asks_wild_forest, wants_wild_forest;
	bool avoids_pads, grows_in_snow, grows_in_lake, floats, is_decoration;

	explicit Layer(const double *numbers);
};

// Ein Rauschen (LandNoise): «source» ist das Objekt von Godot (nullptr = gibt es nicht), der Rest sind die Zahlen von LandNoise.numbers.
struct NoiseNumbers {
	int64_t seed;
	double frequency;
	int octaves;
	double gain, lacunarity, bounding;
};

struct Noise {
	void *source = nullptr;
	NoiseNumbers numbers = {};
};

// LandNoise.exact: rechnet mit 64 Bit und stimmt darum in jeder Entfernung.
double exact_noise(const Engine &engine, const NoiseNumbers &noise, double x, double z);

// Raster einer Zone (ab dem Bezugspunkt, TerrainSampler.origin): Ecke, Punkte pro Seite, Abstand der Punkte.
struct Grid {
	double x, z;
	int count;
	double step;
};

class Land {
public:
	static const int SPOT_NUMBERS = 8;
	static const int GROUND_LAYERS = 8;

	// numbers: von NativeCore.describe. noises: Boden, Buckel, Hügel und Wald im offenen Land (nullptr = gibt es nicht).
	Land(const Engine &engine, const double *numbers, void *const noises[4]);

	// ZoneBuilder._height_grid
	void height_grid(const Grid &grid, float *heights) const;
	// ZoneBuilder._ground_look: pro Punkt 3, 3, 4 und 4 Zahlen
	void ground_look(const Grid &grid, const float *heights, float *vertices, float *normals, float *colors, float *custom) const;
	// ZoneBuilder._find_spots: hängt SPOT_NUMBERS Zahlen pro Objekt an
	void find_spots(const Grid &grid, const float *heights, const Layer &layer, const float *free_spots, int64_t free_count,
			void *rng, std::vector<double> &spots) const;

private:
	struct Nearest {
		double edge;
		bool is_water;
	};

	const Tile &tile_at(double x, double z) const;
	double noise(const Noise &noise, double world_x, double world_z) const;  // LandNoise.at
	double height(const Tile &tile, double x, double z) const;
	double ramp_height(double x, double z) const;
	double hill_height(const Tile &tile, double x, double z) const;
	double wild_hills(double x, double z) const;
	double region(double x, double z, int which) const;
	double edge_noise(double x, double z) const;
	bool is_wild(double x, double z) const;
	double wild_forest(const Tile &tile, double x, double z) const;
	double meadow_amount(const Tile &tile, double x, double z, double edge) const;
	double forest_amount(const Tile &tile, double x, double z) const;
	double shore_amount(const Tile &tile, double x, double z, double height) const;
	void paint_ground(float *weights, const Tile &tile, double x, double z, double height, double slope) const;
	void paint(float *weights, int index, double amount) const;
	Nearest nearest_path(const Tile &tile, double x, double z, double max_distance) const;
	bool may_grow(const Layer &layer, const Tile &tile, double x, double z) const;

	const Engine &engine;
	Noise ground_noise, relief_noise, hill_noise, forest_noise;
	double origin_x, origin_z;  // Bezugspunkt: x und z überall sonst zählen ab hier
	double core, base_height, noise_amplitude, relief_amplitude;
	bool has_planner, has_wild, has_forest;
	double hill_amplitude, blend_width, rail_z, rail_flat_width, rail_blend_width, rail_lift_width, forest_threshold;
	Rect forest_area;
	double forest_edge;
	int layer_count, ground, forest_floor, high_ground, steep, snow, shore;
	double blend_height, blend_angle, high_ground_height, steep_angle, snow_height;
	std::vector<Ramp> ramps;
	int first_node_x, first_node_z, nodes_x, nodes_z;
	std::vector<double> region_nodes;  // LandRegions.nodes_around: REGION_VALUES Zahlen pro Punkt, Zeile für Zeile
	int first_tile_x, first_tile_z, tiles_x, tiles_z;
	std::vector<Tile> tiles;
};

// GroundCover.pick: behält aus «list» (16 Zahlen pro Stück) die Stücke, die auf der Karte wachsen. Ergebnis: so viele sind es.
int64_t pick_cover(const float *list, int64_t pieces, const uint8_t *map, int side, Vec2 corner, const float likes[3], float *picked);
