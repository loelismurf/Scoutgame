// Boden: mischt bis zu 8 Bodenschichten (Gras, Waldboden, Fels, Weg …) mit echten Texturen.
//
// Woher kommt was?
// - Welche Schicht wo liegt, rechnet das Spiel aus (TerrainSampler.ground_weights) und gibt es pro Ecke mit:
//   Schichten 0–3 in der Vertex-Farbe (COLOR), Schichten 4–7 in CUSTOM0. Die Reihenfolge der Schichten
//   steht in data/world/tannental.tres → ground_layers.
// - Die Texturen liegen als Stapel (Texture2DArray) in assets/textures/terrain/ – eine Ebene pro Schicht:
//   albedo_height: Farbe (RGB) + Höhe (A), normal_roughness: Normale (RGB) + Rauheit (A).
//   Erzeugt mit tools/world/build_terrain_textures.gd.
// - Die Texturen werden von oben auf die Welt gelegt (Welt-Koordinaten x/z). Fels wird zusätzlich von
//   der Seite projiziert (triplanar), damit er an steilen Hängen nicht verzerrt.
//
// Alle Werte unten sind im Inspector am Material assets/materials/terrain.tres einstellbar.
//
// Gemeinsamer Teil von zwei Shadern: terrain.gdshader (Gelände) und terrain_path.gdshader (Wege, mit #define TERRAIN_PATH).
// Die Wege stehen für sich, weil ihr unregelmässiger Rand Bildpunkte weglässt (discard) – das würde das ganze Gelände bremsen.

const int LAYERS = 8;

group_uniforms Texturen;
uniform sampler2DArray albedo_height : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_roughness : filter_linear_mipmap_anisotropic, repeat_enable;

group_uniforms Schichten;
// Grösse einer Texturkachel in Metern, pro Schicht (Reihenfolge wie ground_layers). Werte im Material.
uniform float layer_size[8];
// Farbton pro Schicht (1/1/1 = unverändert). Damit passen die Fotos zum Stil des Spiels. Werte im Material.
uniform vec3 layer_tint[8];
// Diese Schicht wird triplanar gezeichnet (Fels). −1 = keine.
uniform int cliff_layer : hint_range(-1, 7) = 3;
// Nur für Wege (setzt WorldStreamer aus WorldData.path_view_offset): Das Band wird so viele Meter zur
// Kamera hin gezeichnet. So deckt es kleine Bodenbuckel ab, ohne sichtbar zu schweben.
uniform float view_offset = 0.0;
// Nur für Modelle, die in den Boden übergehen (assets/materials/models/terrain_ground.tres): Sie haben kein CUSTOM0 und
// tragen in der Vertex-Farbe nur die Anteile der Schichten 0–2 (rot = Gras, grün = Waldboden, blau = trockenes Gras).
uniform bool model_weights = false;
// Nur für einfache Flächen (assets/materials/build_ground.tres): alles aus dieser einen Schicht. −1 = aus.
uniform int only_layer : hint_range(-1, 7) = -1;

group_uniforms Mischung;
// Wie stark die Höhe der Textur die Übergänge formt (Steine schauen aus dem Gras heraus).
uniform float height_influence : hint_range(0.0, 2.0) = 0.6;
// Wie weich die Übergänge sind (klein = scharfe Kante).
uniform float blend_softness : hint_range(0.01, 1.0) = 0.12;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;
uniform float roughness_scale : hint_range(0.0, 2.0) = 1.0;
// Glatter wird trockener Boden nie, sonst glitzert der Rasen im Gegenlicht wie Schnee.
uniform float least_roughness : hint_range(0.0, 1.0) = 0.82;
uniform float specular_amount : hint_range(0.0, 1.0) = 0.25;
// Gesamt-Sättigung der Bodenfarben (1 = wie die Fotos).
uniform float saturation : hint_range(0.0, 2.0) = 1.0;
// Gesamt-Helligkeit der Bodenfarben.
uniform float brightness : hint_range(0.0, 2.0) = 1.0;

group_uniforms Naesse;
// Nässe der Welt (0 = trocken, 1 = nass), setzt der SkyController bei Regen.
global uniform float wetness;
// Farbfaktor für Sand und Erde (Grafikprofil: earth_tint).
global uniform vec3 earth_tint;
#include "res://assets/materials/natural_tones.gdshaderinc"
uniform int sand_layer : hint_range(-1, 7) = 4;
#include "res://assets/materials/puddles.gdshaderinc"
// So dunkel und so glatt wird ganz nasser Boden.
uniform float wet_darkness : hint_range(0.0, 1.0) = 0.38;
uniform float wet_roughness : hint_range(0.0, 1.0) = 0.5;

group_uniforms Grossflaechig;
// Grosse helle/dunkle Flecken gegen sichtbare Wiederholung der Kacheln.
uniform sampler2D macro_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float macro_size = 90.0;
uniform float macro_strength : hint_range(0.0, 1.0) = 0.25;
// In der Ferne wird zusätzlich eine grössere Kachel beigemischt (weniger Wiederholungsmuster).
uniform float far_start = 25.0;
uniform float far_end = 90.0;
uniform float far_scale = 0.3;

group_uniforms Naehe;
// Feine Struktur direkt vor der Kamera: dieselbe Schicht noch einmal, viel kleiner. So bleibt der Boden auch in 4K scharf.
// Reichweite: near_detail_reach (Grafikprofil, setzt Graphics). 0 = aus.
global uniform float near_detail_reach;
uniform float near_scale = 5.7;
uniform float near_color : hint_range(0.0, 2.0) = 0.65;
uniform float near_normal : hint_range(0.0, 2.0) = 0.7;
// Gegen Wiederholung: In Flecken von ungefähr dieser Grösse (Meter) liegt die Kachel gedreht und verschoben. 0 = aus.
uniform float shuffle_size = 4.0;
// Drehung der zweiten Lage (Cosinus und Sinus von 127°).
const vec2 SHUFFLE_TURN = vec2(-0.6018, 0.7986);

group_uniforms Relief;
// Steine und Wurzeln ragen direkt vor der Kamera wirklich heraus: So viele Schritte sucht der Blick die Oberfläche (Grafikprofil).
global uniform int ground_relief_steps;
// So tief (Meter) liegen die Mulden, und bis zu dieser Entfernung sieht man sie.
uniform float relief_depth = 0.07;
uniform float relief_reach = 16.0;

#ifdef TERRAIN_PATH
group_uniforms Wege;
// Schicht der Erdwege: Nur sie bekommen Fahrspuren und Gras in der Mitte. −1 = keine.
uniform int earth_layer : hint_range(-1, 7) = 4;
// So weit (Meter) schwankt der Wegrand hin und her, in Bögen und fein.
uniform float edge_wobble = 0.55;
uniform float edge_fray = 0.3;
// Breite des Übergangs vom Weg zum Boden (Meter).
uniform float edge_blend = 0.38;
// Fahrspuren auf breiten Erdwegen: Abstand von der Mitte, halbe Breite (Meter), Tiefe der Schattierung.
uniform float rut_offset = 0.68;
uniform float rut_width = 0.24;
uniform float rut_depth : hint_range(0.0, 1.0) = 0.5;
// Wie viel Gras zwischen den Fahrspuren wächst.
uniform float middle_grass : hint_range(0.0, 1.0) = 0.75;
// Kachelgrösse der Wegschicht im Vergleich zum Gelände: kleiner = feinerer Kies.
uniform float path_grain : hint_range(0.2, 2.0) = 0.6;
// Pro Ecke (ZoneBuilder): UV = Meter quer zur Mitte, Meter bis zum Wegende; UV2 = halbe Breite, Nummer der Wegschicht.
varying vec2 path_place;
varying vec2 path_kind;
#endif

varying vec3 world_position;
varying vec3 world_normal;
varying vec4 weights_low;
varying vec4 weights_high;


void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	weights_low = COLOR;
	weights_high = CUSTOM0;
#ifdef TERRAIN_PATH
	path_place = UV;
	path_kind = UV2;
#endif
	if (model_weights) {
		weights_low = vec4(COLOR.rgb, 0.0);
		weights_high = vec4(0.0);
	}
	if (only_layer >= 0) {
		ivec4 layers = ivec4(0, 1, 2, 3);
		weights_low = vec4(equal(layers, ivec4(only_layer)));
		weights_high = vec4(equal(layers + 4, ivec4(only_layer)));
	}
	// Über VERTEX statt POSITION: Nur so kennt FSR 2 und TAA die Bewegung der Fläche, sonst verschmiert der Weg beim Laufen.
	if (view_offset > 0.0) {
		vec3 view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		view_position -= normalize(view_position) * min(view_offset, length(view_position) * 0.5);
		VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(view_position, 1.0)).xyz;
	}
}


// Eine Ebene des Stapels mit festen Ableitungen lesen (nötig, weil nicht jedes Pixel jede Schicht liest).
vec4 read_layer(sampler2DArray stack, vec2 uv, float layer, vec2 ddx, vec2 ddy) {
	return textureGrad(stack, vec3(uv, layer), ddx, ddy);
}


void fragment() {
	float weights[8] = float[](weights_low.r, weights_low.g, weights_low.b, weights_low.a,
		weights_high.r, weights_high.g, weights_high.b, weights_high.a);
	vec3 base_normal = normalize(world_normal);
	vec2 top = world_position.xz;
	vec2 top_dx = dFdx(top);
	vec2 top_dy = dFdy(top);
	float distance_to_camera = length(world_position - CAMERA_POSITION_WORLD);
	float far_mix = smoothstep(far_start, far_end, distance_to_camera);
	// Gewichte für die drei Projektionsrichtungen (nur für die Fels-Schicht).
	vec3 tri = pow(abs(base_normal), vec3(4.0));
	tri /= (tri.x + tri.y + tri.z);
	// Seiten-Projektionen (Ebene z/y und x/y) für Fels; Ableitungen hier ausserhalb der Schleife rechnen.
	vec2 side_x = vec2(world_position.z, -world_position.y);
	vec2 side_z = vec2(world_position.x, -world_position.y);
	vec2 side_x_dx = dFdx(side_x);
	vec2 side_x_dy = dFdy(side_x);
	vec2 side_z_dx = dFdx(side_z);
	vec2 side_z_dy = dFdy(side_z);

	// Anteil der gedrehten Lage: schmale Übergänge zwischen grossen Flecken, damit meist nur eine Lage gelesen wird.
	float shuffle = 0.0;
	if (shuffle_size > 0.0) {
		shuffle = smoothstep(0.46, 0.54, texture(macro_noise, top * per_meter(shuffle_size * 5.0)).r);
	}
	int best_layer = 0;

#ifdef TERRAIN_PATH
	// 0. Wo der Weg aufhört: Abstand zur Mitte (am Ende rund), dazu ein Rand, der in Bögen und fein ausgefranst schwankt.
	float path_half = path_kind.x;
	int path_layer = int(round(path_kind.y));
	float across = path_place.x;
	float middle_distance = length(vec2(across, max(path_half - path_place.y, 0.0)));
	float noise_wide = texture(macro_noise, top * per_meter(11.0)).r - 0.5;
	float noise_fine = texture(macro_noise, top.yx * per_meter(2.3) + vec2(0.31, 0.17)).r - 0.5;
	float inside = path_half - middle_distance + noise_wide * edge_wobble * 2.0 + noise_fine * edge_fray * 2.0;
	float path_share = smoothstep(-edge_blend * 0.5, edge_blend * 0.5, inside);
	if (path_share < 0.02) {
		discard;
	}
	for (int i = 0; i < LAYERS; i++) {
		weights[i] *= 1.0 - path_share;
	}
	// Breite Erdwege: zwei Spuren und dazwischen Gras. Schmale: in der Mitte festgetreten.
	bool is_earth = path_layer == earth_layer;
	bool has_ruts = path_half > rut_offset + rut_width * 1.8;
	float drift = across + noise_wide * 0.25;
	float rut = 0.0;
	float rut_lean = 0.0;
	if (has_ruts) {
		float off_rut = (abs(drift) - rut_offset) / rut_width;
		rut = exp(-off_rut * off_rut);
		rut_lean = off_rut * rut * sign(drift);
		float middle = !is_earth ? 0.0 : 1.0 - smoothstep(rut_offset * 0.25, rut_offset - rut_width * 0.7, abs(drift));
		float grass = middle * middle_grass * smoothstep(-0.12, 0.2, noise_fine + noise_wide * 0.8) * path_share;
		weights[0] += grass;
		path_share -= grass;
	} else {
		rut = exp(-pow(drift / max(path_half * 0.55, 0.1), 2.0));
	}
	weights[path_layer] += path_share;
#endif

	// Relief: Dem Blick in die Mulden der stärksten Schicht folgen und den Boden dort lesen, wo er sie trifft.
	if (ground_relief_steps > 0 && distance_to_camera < relief_reach && base_normal.y > 0.7) {
		int main_layer = 0;
		for (int i = 1; i < LAYERS; i++) {
			main_layer = weights[i] > weights[main_layer] ? i : main_layer;
		}
		float tile = max(layer_size[main_layer], 0.01);
#ifdef TERRAIN_PATH
		tile *= main_layer == path_layer ? path_grain : 1.0;
#endif
		vec3 look = (world_position - CAMERA_POSITION_WORLD) / distance_to_camera;
		// Flacher Blick: nicht weiter als das Dreifache der Tiefe schieben, sonst verschmiert das Bild.
		vec2 slide = look.xz / max(-look.y, 0.33) * relief_depth * (1.0 - smoothstep(relief_reach * 0.5, relief_reach, distance_to_camera));
		float before = 0.0;
		vec2 start = top;
		// Die Lage, die hier zu sehen ist: gerade oder gedreht (siehe unten).
		vec2 lay = shuffle > 0.5 ? per_meter_turned(tile, SHUFFLE_TURN) : vec2(per_meter(tile), 0.0);
		vec2 place_dx = turn_point(top_dx, lay);
		vec2 place_dy = turn_point(top_dy, lay);
		for (int i = 1; i <= ground_relief_steps; i++) {
			float depth = float(i) / float(ground_relief_steps);
			vec2 place = turn_point(start + slide * depth, lay) + (shuffle > 0.5 ? vec2(0.37, 0.71) : vec2(0.0));
			float hollow = 1.0 - read_layer(albedo_height, place, float(main_layer), place_dx, place_dy).a;
			if (hollow <= depth) {
				// Zwischen den letzten zwei Schritten geschätzt, sonst sieht man Stufen.
				float gap = depth - hollow;
				top = start + slide * mix(depth, depth - 1.0 / float(ground_relief_steps), gap / max(gap + before, 0.0001));
				break;
			}
			before = hollow - depth;
			top = start + slide * depth;
		}
	}

	// 1. Jede vorhandene Schicht lesen und ihren «Wert» für die Höhen-Mischung berechnen.
	vec4 colors[8];
	vec4 details[8];
	float values[8];
	float best = -10.0;
	for (int i = 0; i < LAYERS; i++) {
		values[i] = -10.0;
		if (weights[i] < 0.005) {
			continue;
		}
		float size = max(layer_size[i], 0.01);
#ifdef TERRAIN_PATH
		size *= i == path_layer ? path_grain : 1.0;
#endif
		float tiles = per_meter(size);
		vec2 uv = top * tiles;
		vec2 dx = top_dx * tiles;
		vec2 dy = top_dy * tiles;
		vec4 color = vec4(0.0);
		vec4 detail = vec4(0.5, 0.5, 0.0, 0.0);
		vec3 bump = vec3(0.0);
		float first = i == cliff_layer ? 1.0 : 1.0 - shuffle;
		if (first > 0.0) {
			color = read_layer(albedo_height, uv, float(i), dx, dy);
			detail = read_layer(normal_roughness, uv, float(i), dx, dy);
			// Normal-Map-Ausschlag in Welt-Richtung (von oben projiziert: x → x, Bild-oben → −z).
			bump = vec3(detail.x * 2.0 - 1.0, 0.0, -(detail.y * 2.0 - 1.0));
		}
		if (first < 1.0) {
			vec2 lay = per_meter_turned(size, SHUFFLE_TURN);
			vec2 uv_turned = turn_point(top, lay) + vec2(0.37, 0.71);
			vec2 dx_turned = turn_point(top_dx, lay);
			vec2 dy_turned = turn_point(top_dy, lay);
			vec4 color_turned = read_layer(albedo_height, uv_turned, float(i), dx_turned, dy_turned);
			vec4 detail_turned = read_layer(normal_roughness, uv_turned, float(i), dx_turned, dy_turned);
			// Den Ausschlag zurückdrehen, sonst käme das Licht aus der falschen Richtung.
			vec2 lean = vec2(detail_turned.x * 2.0 - 1.0, -(detail_turned.y * 2.0 - 1.0));
			vec2 lean_back = vec2(lean.x * SHUFFLE_TURN.x + lean.y * SHUFFLE_TURN.y, -lean.x * SHUFFLE_TURN.y + lean.y * SHUFFLE_TURN.x);
			color = mix(color_turned, color, first);
			detail.zw = mix(detail_turned.zw, detail.zw, first);
			bump = mix(vec3(lean_back.x, 0.0, lean_back.y), bump, first);
		}
		if (i == cliff_layer) {
			// Fels zusätzlich von den Seiten lesen und nach Hangrichtung mischen.
			vec4 color_x = read_layer(albedo_height, side_x * tiles, float(i), side_x_dx * tiles, side_x_dy * tiles);
			vec4 color_z = read_layer(albedo_height, side_z * tiles, float(i), side_z_dx * tiles, side_z_dy * tiles);
			vec4 detail_x = read_layer(normal_roughness, side_x * tiles, float(i), side_x_dx * tiles, side_x_dy * tiles);
			vec4 detail_z = read_layer(normal_roughness, side_z * tiles, float(i), side_z_dx * tiles, side_z_dy * tiles);
			vec3 bump_x = vec3(0.0, detail_x.y * 2.0 - 1.0, (detail_x.x * 2.0 - 1.0) * sign(base_normal.x));
			vec3 bump_z = vec3((detail_z.x * 2.0 - 1.0) * sign(base_normal.z), detail_z.y * 2.0 - 1.0, 0.0);
			color = color_x * tri.x + color * tri.y + color_z * tri.z;
			detail.zw = detail_x.zw * tri.x + detail.zw * tri.y + detail_z.zw * tri.z;
			bump = bump_x * tri.x + bump * tri.y + bump_z * tri.z;
		} else if (far_mix > 0.0) {
			// In der Ferne: grössere Kachel beimischen (nur Farbe – die Normale sieht man dort kaum).
			float far_tiles = per_meter(size / far_scale);
			vec4 far_color = read_layer(albedo_height, top * far_tiles, float(i), top_dx * far_tiles, top_dy * far_tiles);
			color.rgb = mix(color.rgb, far_color.rgb, far_mix * 0.5);
		}
		color.rgb *= layer_tint[i] * (i == sand_layer ? earth_tint : vec3(1.0));
		colors[i] = color;
		details[i] = vec4(bump, detail.w);
		values[i] = weights[i] + color.a * height_influence;
		if (values[i] > best) {
			best = values[i];
			best_layer = i;
		}
	}

	// 2. Höhen-Mischung: Nur Schichten nahe am besten Wert zählen → natürliche Ränder statt Verlauf.
	vec3 albedo = vec3(0.0);
	vec3 bump_sum = vec3(0.0);
	float roughness_sum = 0.0;
	float total = 0.0;
	for (int i = 0; i < LAYERS; i++) {
		float share = max(values[i] - (best - blend_softness), 0.0);
		if (share <= 0.0) {
			continue;
		}
		albedo += colors[i].rgb * share;
		bump_sum += details[i].xyz * share;
		roughness_sum += details[i].w * share;
		total += share;
	}
	total = max(total, 0.0001);
	albedo /= total;
	bump_sum /= total;

	// Nähe: die stärkste Schicht noch einmal klein, als Helligkeit und Ausschlag dazu. Der Fels braucht die Seitenansicht.
	if (distance_to_camera < near_detail_reach) {
		float near = 1.0 - smoothstep(near_detail_reach * 0.4, near_detail_reach, distance_to_camera);
		vec2 plane = top;
		vec2 plane_dx = top_dx;
		vec2 plane_dy = top_dy;
		vec3 across = vec3(1.0, 0.0, 0.0);
		vec3 along = vec3(0.0, 0.0, -1.0);
		if (best_layer == cliff_layer && tri.y < max(tri.x, tri.z)) {
			bool from_x = tri.x > tri.z;
			plane = from_x ? side_x : side_z;
			plane_dx = from_x ? side_x_dx : side_z_dx;
			plane_dy = from_x ? side_x_dy : side_z_dy;
			across = from_x ? vec3(0.0, 0.0, sign(base_normal.x)) : vec3(sign(base_normal.z), 0.0, 0.0);
			along = vec3(0.0, 1.0, 0.0);
		}
		float fine_scale = per_meter(max(layer_size[best_layer], 0.01) / near_scale);
		vec2 fine_uv = plane * fine_scale + vec2(0.19, 0.43);
		vec4 fine = read_layer(albedo_height, fine_uv, float(best_layer), plane_dx * fine_scale, plane_dy * fine_scale);
		vec2 fine_lean = read_layer(normal_roughness, fine_uv, float(best_layer), plane_dx * fine_scale, plane_dy * fine_scale).xy * 2.0 - 1.0;
		// Die kleinste Mipmap-Stufe ist die mittlere Farbe der Schicht: Davon weicht die Feinstruktur nach oben und unten ab.
		float middle = dot(textureLod(albedo_height, vec3(0.5, 0.5, float(best_layer)), 10.0).rgb, vec3(0.333));
		float lift = dot(fine.rgb, vec3(0.333)) / max(middle, 0.01) - 1.0;
		albedo *= 1.0 + clamp(lift, -0.8, 1.2) * near_color * near;
		bump_sum += (across * fine_lean.x + along * fine_lean.y) * near_normal * near;
	}

#ifdef TERRAIN_PATH
	{
		// Fahrspuren sind verdichtet und dunkler, am Rand liegt feuchte Erde. Beides mit etwas Licht und Schatten.
		float tread = rut * (has_ruts ? 1.0 : 0.45) * (0.8 + noise_fine);
		albedo *= 1.0 - tread * rut_depth * (is_earth ? 0.5 : 0.32);
		float border = smoothstep(0.5, 0.05, inside) * smoothstep(-0.2, 0.1, inside);
		albedo *= 1.0 - border * 0.3;
		// Richtung quer zum Weg in der Welt, aus den Ableitungen von UV.x.
		float det = top_dx.x * top_dy.y - top_dx.y * top_dy.x;
		vec2 slope = vec2(dFdx(across), dFdy(across));
		vec2 side = vec2(slope.x * top_dy.y - slope.y * top_dx.y, slope.y * top_dx.x - slope.x * top_dy.x) / (abs(det) < 1e-9 ? 1e-9 : det);
		side /= max(length(side), 0.001);
		float lean = -rut_lean * rut_depth * 0.55 + border * sign(across) * -0.3;
		bump_sum += vec3(side.x, 0.0, side.y) * lean * (1.0 - far_mix);
	}
#endif

	// 3. Grossflächige Helligkeits-Flecken und Farbanpassung.
	float macro = texture(macro_noise, world_position.xz * per_meter(macro_size)).r;
	albedo *= mix(1.0 - macro_strength, 1.0 + macro_strength, macro);
	float grey = dot(albedo, vec3(0.299, 0.587, 0.114));
	albedo = natural_tones(mix(vec3(grey), albedo, saturation) * brightness);

	vec3 normal = normalize(base_normal + bump_sum * normal_strength);
	// 4. Nasser Boden ist dunkler und glänzt; Mulden (macro) mehr als Buckel.
	float wet = wetness * mix(1.0, 0.7, macro);
	float puddle = puddle_share(world_position.xz, base_normal.y, wetness);
	normal = normalize(mix(normal, base_normal, puddle));
	ALBEDO = clamp(albedo * (1.0 - wet * wet_darkness) * (1.0 - puddle * 0.45), 0.0, 1.0);
	ROUGHNESS = mix(clamp(roughness_sum / total * roughness_scale, least_roughness, 1.0), wet_roughness, wet * 0.8);
	ROUGHNESS = mix(ROUGHNESS, 0.05, puddle);
	SPECULAR = mix(mix(specular_amount, 0.4, wet), 0.5, puddle);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
}
