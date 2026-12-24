// Wasserfall in der Tannbachschlucht (tools/blender/places/make_gorge.py). Wie beim Bach steht in UV.y, wie viele
// Sekunden das Wasser bis hierher braucht: Oben gleitet es langsam über die Kante, im Fall wird es schneller.
shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, diffuse_burley;

uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cells : filter_linear_mipmap, repeat_enable;
uniform vec3 water_color : source_color = vec3(0.16, 0.40, 0.44);
uniform vec3 foam_color : source_color = vec3(0.90, 0.95, 0.96);
/** Halbe Breite des Falls in Metern: Dort franst er aus. */
uniform float half_width = 1.7;

void fragment() {
	float drift = UV.y - TIME;
	float across = UV.x + sin(drift * 2.0 + UV.x * 2.4) * 0.05;
	// Jede Strähne ist etwas versetzt: Sonst enden viele auf gleicher Höhe, und das gestreckte Muster zeigt Querkanten.
	float shift = texture(cells, vec2(across / 0.75, 0.37)).r + 0.4 * texture(cells, vec2(across / 0.23, 0.71)).r;
	// Lange Strähnen, dazwischen Lücken; das feine Muster zieht etwas schneller mit.
	float strands = texture(cells, vec2(across / 1.1, drift * 0.32 + shift * 0.55)).r;
	float fine = texture(cells, vec2(across / 0.42 + 0.3, drift * 0.95 + shift * 1.3)).r;
	float white = smoothstep(0.50, 0.05, strands) * 0.7 + smoothstep(0.45, 0.05, fine) * 0.55;
	float falling = smoothstep(0.55, 1.3, UV.y);
	white = clamp(white + falling * 0.25, 0.0, 1.0) * mix(0.25, 1.0, falling);
	vec2 bump = texture(ripple_normal, vec2(across / 0.9, drift * 0.8)).xy - 0.5;
	// Das Modell ist kantig: Mit seinen Normalen leuchten einzelne Rechtecke auf. Fallendes Wasser streut das Licht
	// überall gleich, darum zeigt die Fläche zum Betrachter und etwas nach oben.
	vec3 facing = normalize(VIEW + (VIEW_MATRIX * vec4(0.0, 0.6, 0.0, 0.0)).xyz);
	NORMAL = normalize(facing + vec3(bump.x, bump.y * 0.5, 0.0) * 0.7);
	ALBEDO = mix(water_color, foam_color, white);
	ALPHA = smoothstep(half_width, half_width - 0.35, abs(across) + strands * 0.25) * mix(0.72, 0.97, white);
	ROUGHNESS = mix(0.12, 0.7, white);
	EMISSION = vec3(0.0);
}
