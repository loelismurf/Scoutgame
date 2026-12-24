// Wasserpflanzen am Seegrund: wiegen langsam in der Strömung. Mesh aus scripts/effects/lake_life.gd.
// Vertex-Farbe: Rot = schwingt mit (oben am meisten), Grün = Helligkeit.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 low_color : source_color = vec3(0.06, 0.16, 0.08);
uniform vec3 tip_color : source_color = vec3(0.32, 0.50, 0.16);
uniform float sway : hint_range(0.0, 1.0) = 0.28;  // Ausschlag in Metern

varying float share;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float wave = TIME * 0.9 + base.x * 0.45 + base.z * 0.31 - VERTEX.y * 1.6;
	vec3 push = vec3(sin(wave), 0.0, cos(wave * 0.7 + 1.0)) * sway * COLOR.r;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * push;
	share = COLOR.g * (0.85 + 0.3 * fract(sin(dot(base.xz, vec2(12.9898, 78.233))) * 43758.5453));
}

void fragment() {
	ALBEDO = mix(low_color, tip_color, clamp(share, 0.0, 1.0)) * (0.9 + 0.2 * abs(UV.x - 0.5));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = tip_color * 0.4;
}
