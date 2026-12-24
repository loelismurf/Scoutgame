// Boden-Shader: mischt bis zu 8 Bodenschichten (Gras, Waldboden, Fels, Weg …) mit echten Texturen.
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
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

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

varying vec3 world_position;
varying vec3 world_normal;
varying vec4 weights_low;
varying vec4 weights_high;


void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	weights_low = COLOR;
	weights_high = CUSTOM0;
	if (model_weights) {
		weights_low = vec4(COLOR.rgb, 0.0);
		weights_high = vec4(0.0);
	}
	if (only_layer >= 0) {
		ivec4 layers = ivec4(0, 1, 2, 3);
		weights_low = vec4(equal(layers, ivec4(only_layer)));
		weights_high = vec4(equal(layers + 4, ivec4(only_layer)));
	}
	// POSITION muss immer gesetzt werden, sobald der Shader es verwendet (bei view_offset = 0 unverändert).
	vec3 view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_position -= normalize(view_position) * min(view_offset, length(view_position) * 0.5);
	POSITION = PROJECTION_MATRIX * vec4(view_position, 1.0);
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
		vec2 uv = top / size;
		vec2 dx = top_dx / size;
		vec2 dy = top_dy / size;
		vec4 color = read_layer(albedo_height, uv, float(i), dx, dy);
		vec4 detail = read_layer(normal_roughness, uv, float(i), dx, dy);
		// Normal-Map-Ausschlag in Welt-Richtung (von oben projiziert: x → x, Bild-oben → −z).
		vec3 bump = vec3(detail.x * 2.0 - 1.0, 0.0, -(detail.y * 2.0 - 1.0));
		if (i == cliff_layer) {
			// Fels zusätzlich von den Seiten lesen und nach Hangrichtung mischen.
			vec4 color_x = read_layer(albedo_height, side_x / size, float(i), side_x_dx / size, side_x_dy / size);
			vec4 color_z = read_layer(albedo_height, side_z / size, float(i), side_z_dx / size, side_z_dy / size);
			vec4 detail_x = read_layer(normal_roughness, side_x / size, float(i), side_x_dx / size, side_x_dy / size);
			vec4 detail_z = read_layer(normal_roughness, side_z / size, float(i), side_z_dx / size, side_z_dy / size);
			vec3 bump_x = vec3(0.0, detail_x.y * 2.0 - 1.0, (detail_x.x * 2.0 - 1.0) * sign(base_normal.x));
			vec3 bump_z = vec3((detail_z.x * 2.0 - 1.0) * sign(base_normal.z), detail_z.y * 2.0 - 1.0, 0.0);
			color = color_x * tri.x + color * tri.y + color_z * tri.z;
			detail.zw = detail_x.zw * tri.x + detail.zw * tri.y + detail_z.zw * tri.z;
			bump = bump_x * tri.x + bump * tri.y + bump_z * tri.z;
		} else if (far_mix > 0.0) {
			// In der Ferne: grössere Kachel beimischen (nur Farbe – die Normale sieht man dort kaum).
			vec4 far_color = read_layer(albedo_height, uv * far_scale, float(i), dx * far_scale, dy * far_scale);
			color.rgb = mix(color.rgb, far_color.rgb, far_mix * 0.5);
		}
		color.rgb *= layer_tint[i];
		colors[i] = color;
		details[i] = vec4(bump, detail.w);
		values[i] = weights[i] + color.a * height_influence;
		best = max(best, values[i]);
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

	// 3. Grossflächige Helligkeits-Flecken und Farbanpassung.
	float macro = texture(macro_noise, world_position.xz / macro_size).r;
	albedo *= mix(1.0 - macro_strength, 1.0 + macro_strength, macro);
	float grey = dot(albedo, vec3(0.299, 0.587, 0.114));
	albedo = mix(vec3(grey), albedo, saturation) * brightness;

	vec3 normal = normalize(base_normal + bump_sum * normal_strength);
	// 4. Nasser Boden ist dunkler und glänzt; Mulden (macro) mehr als Buckel.
	float wet = wetness * mix(1.0, 0.7, macro);
	ALBEDO = clamp(albedo * (1.0 - wet * wet_darkness), 0.0, 1.0);
	ROUGHNESS = mix(clamp(roughness_sum / total * roughness_scale, least_roughness, 1.0), wet_roughness, wet * 0.8);
	SPECULAR = mix(specular_amount, 0.4, wet);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
}
