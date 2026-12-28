// See und Bäche von oben. Werte: assets/materials/water.tres.
//
// Bäche: Das Netz bringt die Strömung mit (ZoneBuilder._add_water_band): UV.x = Meter quer zum Bach, UV.y = so viele
//   Sekunden braucht das Wasser bis hierher. Zieht man die Zeit davon ab, wandert das Muster genau so schnell wie das
//   Wasser: langsam im Flachen, schnell und auseinandergezogen im Gefälle, und es folgt jeder Kurve.
//   COLOR.rg = Fliessrichtung, COLOR.b = Tempo, COLOR.a = 1.
// Seen: COLOR.a = 0; Dünung im Netz, kleine Wellen im Glanz.
//
// Tiefe: Man sieht den gebrochenen Grund, das Wasser schluckt Meter für Meter Licht (zuerst Rot). Im
// Compatibility-Renderer (schwache PCs) ohne Brechung, die Farbe liegt dort einfach durchscheinend darüber.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://assets/materials/water_waves.gdshaderinc"
#include "res://assets/materials/natural_tones.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
#endif

// Spiegelung von Ufer, Bäumen und Steg: Schritte pro Bildpunkt (Grafikprofil). 0 = nur der Himmel spiegelt sich.
global uniform int water_mirror_steps;

group_uniforms Tiefe;
/** So viel Licht jeder Farbe geht pro Meter Wasser verloren. */
uniform vec3 absorption = vec3(0.60, 0.19, 0.18);
/** Farbe des Wassers selbst, sichtbar wo es tief ist. */
uniform vec3 deep_color : source_color = vec3(0.03, 0.20, 0.22);
/** Wie stark der Grund unter den Wellen verzogen ist. */
uniform float refraction : hint_range(0.0, 1.0) = 0.22;
uniform float caustic_light : hint_range(0.0, 3.0) = 0.8;
/** Ein Bach ist flach: So viel stärker färbt sein Wasser. */
uniform float stream_tint : hint_range(1.0, 5.0) = 2.4;

group_uniforms Wellen;
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.16;
uniform float flow_strength : hint_range(0.0, 2.0) = 0.6;
/** Ab dieser Entfernung werden die Wellen flacher, sonst flimmern sie. */
uniform float calm_distance = 90.0;

group_uniforms Schaum;
uniform vec3 foam_color : source_color = vec3(0.86, 0.91, 0.90);
/** Bis zu dieser Tiefe (Meter) liegt heller Schaum am Rand. */
uniform float foam_depth : hint_range(0.0, 1.0) = 0.12;
/** Ab diesem Tempo (m/s) schäumt ein Bach. */
uniform float foam_speed : hint_range(0.0, 4.0) = 1.1;

const float TOP_SPEED = 4.0;            // gleich wie ZoneBuilder.TOP_FLOW_SPEED

varying vec3 world_position;
varying vec3 flow;                      // xy = Richtung (x, z), z = Tempo in m/s
varying float is_stream;

void vertex() {
	is_stream = COLOR.a;
	flow = vec3(COLOR.rg * 2.0 - 1.0, COLOR.b * TOP_SPEED);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (is_stream < 0.5) {
		float height = swell(world_position.xz).x;
		VERTEX.y += height;
		world_position.y += height;
	}
}

// Steigung (x, z) der Strömungswellen und in z der Schaum, 0–1.
vec3 stream_waves(vec2 course) {
	float drift = course.y - TIME;
	// Das Wasser schlängelt sich: Quer verschobene Muster statt gerader Streifen.
	float sway = sin(drift * 0.9 + course.x * 1.3) * 0.16 + sin(drift * 0.37) * 0.22;
	float across = course.x + sway;
	vec2 slow = texture(ripple_normal, vec2(across / 3.4, drift * 0.15)).xy - 0.5;
	vec2 fast = texture(ripple_normal, vec2(across / 1.7 + 0.37, drift * 0.31)).xy - 0.5;
	vec2 chop = texture(ripple_normal, vec2(across / 0.8 + 0.71, drift * 0.74)).xy - 0.5;
	float rush = smoothstep(foam_speed * 0.6, foam_speed * 2.4, flow.z);
	vec2 along_across = (slow + fast + chop * 0.7).yx * mix(0.6, 0.85, rush);
	vec2 ahead = normalize(flow.xy + vec2(0.0001));
	vec2 slope = ahead * along_across.x + vec2(-ahead.y, ahead.x) * along_across.y;
	// Lange Schaumfäden, die mit dem Wasser ziehen.
	float threads = texture(cells, vec2(across / 3.1, drift * 0.11) + slow * 0.22).r;
	float flakes = texture(cells, vec2(across / 0.9 + slow.x, drift * 0.43 + slow.y)).r;
	float bubbles = texture(cells, vec2(across / 0.35 + fast.x, drift * 1.3 + fast.y)).r;
	float foam = smoothstep(0.30, 0.02, threads) * (0.45 + 1.1 * slow.x + 0.3) + smoothstep(0.26, 0.0, flakes) * 0.55 - bubbles * 0.45;
	return vec3(slope, clamp(foam, 0.0, 1.0) * smoothstep(foam_speed * 0.45, foam_speed * 1.9, flow.z));
}

vec3 view_point(mat4 inverse_projection, vec2 uv, float depth) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 point = inverse_projection * vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
#else
	vec4 point = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
#endif
	return point.xyz / point.w;
}

#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
// Verfolgt den gespiegelten Blick durchs Bild, bis er auf etwas trifft. rgb = Farbe dort, a = Treffer (0 = Himmel).
vec4 mirror(vec3 from, vec3 course, mat4 projection, mat4 inverse_projection, float grain) {
	float reach = 0.35;
	float before = 0.0;
	float travelled = reach * (0.5 + grain);
	for (int i = 0; i < water_mirror_steps; i++) {
		vec3 point = from + course * travelled;
		vec4 clip = projection * vec4(point, 1.0);
		vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
		if (clip.w <= 0.0 || any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
			return vec4(0.0);
		}
		float solid = view_point(inverse_projection, uv, textureLod(depth_texture, uv, 0.0).r).z;
		float behind = solid - point.z;
		if (behind > 0.0 && behind < max(reach * 1.6, 0.4)) {
			// Treffer: zwischen den letzten zwei Punkten genauer suchen.
			float low = before;
			float high = travelled;
			for (int k = 0; k < 5; k++) {
				float middle = (low + high) * 0.5;
				point = from + course * middle;
				clip = projection * vec4(point, 1.0);
				uv = clip.xy / clip.w * 0.5 + 0.5;
				if (view_point(inverse_projection, uv, textureLod(depth_texture, uv, 0.0).r).z > point.z) {
					high = middle;
				} else {
					low = middle;
				}
			}
			vec2 rim = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - uv);
			return vec4(textureLod(screen_texture, uv, 0.0).rgb, rim.x * rim.y);
		}
		before = travelled;
		reach *= 1.22;
		travelled += reach;
	}
	return vec4(0.0);
}
#endif

void fragment() {
	float calm = 1.0 / (1.0 + length(VERTEX) / calm_distance);
	vec2 slope;
	float foam = 0.0;
	if (is_stream > 0.5) {
		vec3 waves = stream_waves(UV);
		slope = waves.xy * flow_strength * calm;
		foam = waves.z;
	} else {
		vec2 big = swell(world_position.xz).yz;
		slope = big + ripples(world_position.xz, big) * ripple_strength * mix(1.0, 2.2, wetness) * calm;
	}
	// Ein Bach im Gefälle liegt schräg: Seine Richtung kommt aus dem Netz und nicht von der Senkrechten.
	vec3 up = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	up *= sign(dot(up, VIEW));
	vec3 upright = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(mix(upright, up, is_stream) - (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);

	// Weg des Lichts durchs Wasser: Abstand zum Grund entlang des Blicks; «deep» ist die Tiefe quer zur Wasserfläche.
	vec3 ground = view_point(INV_PROJECTION_MATRIX, SCREEN_UV, texture(depth_texture, SCREEN_UV).r);
	float along = max(length(ground) - length(VERTEX), 0.0);
	float deep = max(dot(VERTEX - ground, up), 0.0);
	vec2 uv = SCREEN_UV;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	vec2 shift = (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xy * vec2(1.0, -1.0) * refraction * min(deep, 1.5) / max(-VERTEX.z, 1.0);
	vec3 bent = view_point(INV_PROJECTION_MATRIX, SCREEN_UV + shift, texture(depth_texture, SCREEN_UV + shift).r);
	if (dot(VERTEX - bent, up) > 0.0) { // nur, was wirklich unter Wasser liegt
		uv += shift;
		ground = bent;
		along = max(length(ground) - length(VERTEX), 0.0);
		deep = max(dot(VERTEX - ground, up), 0.0);
	}
#endif
	// Flacher Blick: Das Licht knickt nach unten, der Weg ist kürzer als die gerade Linie.
	float path = min(along, deep * 1.9 + 0.05);
	// Bergsee statt Südsee: Mit natürlichen Farben schluckt das Wasser auch Grün und Blau, tief unten wird es dunkel.
	vec3 swallows = mix(absorption, vec3(0.62, 0.54, 0.70), natural_colors);
	vec3 deep_tone = mix(deep_color, vec3(0.020, 0.075, 0.072), natural_colors);
	vec3 passes = exp(-swallows * (path + deep) * 0.6 * mix(1.0, stream_tint, is_stream));
	float edge = smoothstep(0.0, 0.04, deep);

	foam = max(foam, (1.0 - smoothstep(0.0, foam_depth, deep + (slope.x + slope.y) * 0.4 + 0.03 * sin(TIME * 1.1 + UV.y * 3.0))) * 0.4) * edge;
	float glancing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec3 place = (INV_VIEW_MATRIX * vec4(ground, 1.0)).xyz;
	float mirrored = 0.0; // Anteil des Himmels, der hinter gespiegelten Bäumen verschwindet
	float net = caustics(place.xz, 1.0) * smoothstep(0.05, 0.6, deep) * exp(-deep * 0.35) * caustic_light;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float covered = 1.0 - dot(passes, vec3(0.3, 0.45, 0.25));
	ALBEDO = mix(mix(deep_color * vec3(1.6, 1.35, 1.25), deep_color, covered) + vec3(0.12, 0.16, 0.13) * net, foam_color, foam);
	ALPHA = clamp(max(covered, 0.22) + glancing * 0.4 + foam * 0.7, 0.0, 1.0) * edge;
#else
	vec3 below = texture(screen_texture, uv).rgb * (1.0 + net * 1.6);
	ALBEDO = mix(deep_tone * (1.0 - passes), foam_color, foam);
	EMISSION = below * passes * (1.0 - foam) * (1.0 - glancing);
	ALPHA = edge;
	if (water_mirror_steps > 0 && foam < 0.9) {
		// Für die Spiegelung ist das Wasser ruhiger als für den Glanz, sonst zerfällt das Bild der Bäume.
		vec3 calm_normal = normalize(mix(mix(upright, up, is_stream), NORMAL, 0.12));
		vec3 course = reflect(-VIEW, calm_normal);
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec4 seen = mirror(VERTEX, course, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, grain);
		// Als eigenes Leuchten statt über RADIANCE: Das würde die globale Beleuchtung (SDFGI) wieder überschreiben.
		float share = 0.02 + 0.98 * pow(1.0 - clamp(dot(calm_normal, VIEW), 0.0, 1.0), 5.0);
		mirrored = seen.a * (1.0 - foam);
		EMISSION = EMISSION * (1.0 - share * mirrored) + seen.rgb * share * mirrored;
	}
#endif
	ROUGHNESS = mix(0.06, 0.6, foam);
	SPECULAR = 0.5 * (1.0 - mirrored);
}
