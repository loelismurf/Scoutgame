// Wasser in Brunnen und Trögen (waagrecht) und der Strahl aus dem Rohr (steil).
// - Fläche: UV = Abstand in Metern vom Punkt, an dem der Strahl auftrifft (Modellskripte make_village_square.py, make_kit_stein.py,
//   make_alp.py). Von dort laufen Ringe nach aussen, in der Mitte schäumt es.
// - Strahl: UV.y = Länge entlang des Strahls. Das Muster fällt mit dem Wasser nach unten.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://assets/materials/world_pattern.gdshaderinc"

uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 water_color : source_color = vec3(0.16, 0.30, 0.29);
uniform vec3 foam_color : source_color = vec3(0.86, 0.92, 0.93);
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.22;
/** Ringe um den Strahl: Höhe, Anzahl pro Meter und Tempo (Meter pro Sekunde). */
uniform float ring_strength : hint_range(0.0, 1.0) = 0.42;
uniform float rings_per_meter = 9.0;
uniform float ring_speed = 0.45;
/** So schnell fällt das Wasser im Strahl (Meter pro Sekunde) und so stark zittert er (Meter). */
uniform float fall_speed = 2.2;
uniform float jet_wobble = 0.006;

varying vec3 world_position;
varying float steep;

void vertex() {
	vec3 upright = normalize(mat3(MODEL_MATRIX) * NORMAL);
	steep = smoothstep(0.3, 0.7, 1.0 - abs(upright.y));
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Der Strahl pulsiert: Dickere Stellen fallen mit dem Wasser.
	float pulse = sin(UV.y * 21.0 + TIME * fall_speed * 21.0) + 0.6 * sin(UV.y * 47.0 + TIME * fall_speed * 47.0 + UV.x * TAU);
	VERTEX += NORMAL * pulse * jet_wobble * steep;
}

void fragment() {
	// Fläche
	vec2 a = texture(ripple_normal, world_position.xz * per_meter(0.9) + vec2(0.07, 0.04) * TIME).xy;
	vec2 b = texture(ripple_normal, world_position.zx * per_meter(0.45) - vec2(0.05, 0.09) * TIME).xy;
	vec2 slope = (a + b - 1.0) * ripple_strength;
	vec2 from = vec2(UV.x, UV.y - 1.0);     // Blender zählt V von unten
	float away = length(from);
	float uneven = (a.x + b.y - 1.0) * 1.6;
	float wave = (away - TIME * ring_speed) * rings_per_meter * TAU + uneven;
	float strength = ring_strength * exp(-away * 2.4) * smoothstep(0.02, 0.10, away);
	vec2 outward = normalize(from + vec2(0.0001)) * cos(wave) * strength;
	vec3 lean = (VIEW_MATRIX * MODEL_MATRIX * vec4(outward.x, 0.0, outward.y, 0.0)).xyz + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz;
	float bubbles = texture(ripple_normal, from * 5.0 - normalize(from + vec2(0.0001)) * TIME * 0.5).x + texture(ripple_normal, from.yx * 9.0 + TIME * 0.7).y;
	float foam = smoothstep(0.24, 0.03, away) * smoothstep(0.75, 1.15, bubbles + smoothstep(0.12, 0.0, away) * 0.5);
	// Strahl: lange Fäden und feine Tropfen, die nach unten ziehen
	float down = UV.y + TIME * fall_speed;
	float threads = texture(ripple_normal, vec2(UV.x * 2.0, down * 0.55)).x;
	float drops = texture(ripple_normal, vec2(UV.x * 3.0 + 0.4, down * 1.9)).y;
	float white = clamp(smoothstep(0.46, 0.62, threads) * 0.7 + smoothstep(0.52, 0.68, drops) * 0.6, 0.0, 1.0);

	NORMAL = normalize(NORMAL + mix(lean, (threads + drops - 1.0) * vec3(1.6, 0.5, 0.0), steep));
	float glancing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	white = mix(foam, white, steep);
	ALBEDO = mix(mix(water_color, vec3(0.55, 0.66, 0.68), steep), foam_color, white);
	ALPHA = clamp(mix(0.62, 0.58, steep) + white * 0.5 + glancing * 0.4, 0.0, 1.0);
	ROUGHNESS = mix(0.04, 0.35, white);
	SPECULAR = 0.5;
}
