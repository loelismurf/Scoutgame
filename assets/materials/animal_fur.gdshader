// Einzelne Haare für die Nähe: Dieselbe Haut wird mehrmals übereinander gezeichnet, jede Schicht etwas weiter aussen und entlang der
// Wuchsrichtung verschoben. In jeder Schicht bleiben nur kleine Punkte stehen, zusammen sieht man daraus Haare.
// Wie viele Schichten es sind, bestimmt das Grafikprofil (fur_layers). Setzt zusammen: scripts/world/animals/animal_fur.gd.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform float fur_length = 0.012;
uniform float strands_per_uv = 1200.0;
/** Welche Schicht: fast 0 = auf der Haut, 1 = Haarspitzen. */
uniform float layer : hint_range(0.0, 1.0) = 0.5;

/** Wie in animal.gdshader: 1 = frisch geschoren, dann sind die Haare kurz. */
instance uniform float shorn : hint_range(0.0, 1.0) = 0.0;

varying float hair_length;
varying float cut;

float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p) + 5000);
	uint mixed = cell.x * 374761393u + cell.y * 668265263u;
	mixed = (mixed ^ (mixed >> 13u)) * 1274126177u;
	return float((mixed ^ (mixed >> 16u)) & 65535u) / 65535.0;
}

void vertex() {
	cut = shorn * smoothstep(0.25, 0.45, COLOR.r) * (1.0 - step(0.5, COLOR.g));
	hair_length = COLOR.r * 2.0 * (1.0 - 0.85 * cut);
	vec2 way = vec2(UV2.x, 1.0 - UV2.y) * 2.0 - 1.0;
	vec3 along = TANGENT * way.x + BINORMAL * way.y;
	float reach = fur_length * hair_length * layer;
	VERTEX += NORMAL * reach * 0.5 + along * reach * mix(0.5, 1.0, layer);
	if (IN_SHADOW_PASS || hair_length < 0.02 || COLOR.g > 0.5) {
		VERTEX = vec3(0.0 / 0.0);       // kein Haar an dieser Stelle, und Haare werfen keinen eigenen Schatten
	}
}

void fragment() {
	vec4 coat = texture(albedo_texture, UV);
	vec2 place = UV * strands_per_uv;
	vec2 cell = floor(place);
	vec2 root = cell + 0.5 + (vec2(hash(cell), hash(cell + 91.0)) - 0.5) * 0.5;
	float tall = 0.35 + 0.65 * hash(cell + 37.0);                   // jedes Haar ist anders lang
	float thick = 0.62 * (1.0 - layer / tall);                      // und wird zur Spitze dünner
	float seen = fwidth(place.x) + fwidth(place.y);
	ALPHA = clamp((thick - length(place - root)) / max(seen * 0.7, 0.08) + 0.5, 0.0, 1.0) * step(0.5, coat.a) * step(layer, tall);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	float tone = 0.88 + 0.26 * hash(cell + 13.0);
	coat.rgb = mix(coat.rgb, mix(vec3(dot(coat.rgb, vec3(0.333))), vec3(0.80, 0.68, 0.60), 0.7), cut * 0.75);
	ALBEDO = coat.rgb * tone * mix(0.70, 1.12, layer) * mix(0.55, 1.0, COLOR.b);
	ROUGHNESS = 0.68;
	SPECULAR = 0.25;
	RIM = 0.2 * layer;
	RIM_TINT = 0.6;
	AO = mix(0.6, 1.0, COLOR.b);
}
