// Glanz auf den Brillengläsern (zweiter Durchgang nach player_lens.gdshader): nur Spiegelung, keine eigene Farbe.
shader_type spatial;
render_mode blend_add, cull_back, depth_draw_never, shadows_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = vec3(0.10, 0.12, 0.14) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
}
