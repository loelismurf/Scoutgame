// Züngelnde Flamme aus einem gemalten Bild: dreht sich um die senkrechte Achse zur Kamera, die Spitze schwankt und wird
// abwechselnd länger und kürzer. Jede Flamme brennt je nach Ort in der Welt anders.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://assets/materials/world_pattern.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform float speed : hint_range(0.0, 4.0) = 1.0;
uniform float sway : hint_range(0.0, 0.3) = 0.07;
// Über 1 beginnt die Flamme zu strahlen (Leuchten in den Grafikstufen ab «Mittel»).
uniform float energy : hint_range(0.0, 8.0) = 1.7;

varying float phase;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 front = cross(right, vec3(0.0, 1.0, 0.0));
	mat4 facing = mat4(vec4(right * size.x, 0.0), vec4(0.0, size.y, 0.0, 0.0), vec4(front * size.z, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	phase = place_hash(MODEL_MATRIX[3].xz, 32.0) * 40.0;
}

void fragment() {
	float time = TIME * speed + phase;
	float up = 1.0 - UV.y;
	float reach = 1.0 + 0.11 * sin(time * 5.3) + 0.07 * sin(time * 9.1 + 1.0);
	float wave = 0.5 * sin(up * 7.0 - time * 7.0) + 0.3 * sin(up * 14.0 - time * 11.3 + 1.7) + 0.4 * sin(up * 3.0 - time * 3.9);
	vec2 spot = vec2(UV.x + wave * sway * up, 1.0 - min(up / reach, 1.0));
	vec4 painted = texture(picture, spot);
	ALBEDO = painted.rgb * energy;
	ALPHA = painted.a * smoothstep(0.0, 0.04, up);
}
