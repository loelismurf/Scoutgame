// Wasserpflanzen am Seegrund: wiegen langsam in der Strömung. Mesh aus scripts/effects/lake_life.gd.
// Vertex-Farbe: Rot = schwingt mit (oben am meisten), Grün = Helligkeit.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://assets/materials/world_pattern.gdshaderinc"

uniform vec3 low_color : source_color = vec3(0.06, 0.16, 0.08);
uniform vec3 tip_color : source_color = vec3(0.32, 0.50, 0.16);
uniform float sway : hint_range(0.0, 1.0) = 0.28;  // Ausschlag in Metern

varying float share;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float wave = TIME * 0.9 - VERTEX.y * 1.6;
	float across = sin(wave + dot(base.xz, whole_waves(vec2(0.45, 0.31))));
	float along = cos(wave * 0.7 + 1.0 + dot(base.xz, whole_waves(vec2(0.32, 0.22))));
	vec3 push = vec3(across, 0.0, along) * sway * COLOR.r;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * push;
	share = COLOR.g * (0.85 + 0.3 * place_hash(base.xz, 4.0));
}

void fragment() {
	ALBEDO = mix(low_color, tip_color, clamp(share, 0.0, 1.0)) * (0.9 + 0.2 * abs(UV.x - 0.5));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = tip_color * 0.4;
}
