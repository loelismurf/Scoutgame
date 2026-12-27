// Augenbrauen und Wimpern: feine Haare auf durchsichtigen Flächen (human_brows.png, 4 × 4 Felder).
// Deckkraft der Eckenfarbe: 1 = Braue in Haarfarbe, 0 = dunkle Wimper.
shader_type spatial;
render_mode depth_draw_never, cull_disabled;

uniform sampler2D brow_texture : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair_color : source_color = vec3(1.0);
/** Verschiebt die Brauen in ein anderes Feld (Spielfigur: jedes Gesicht hat eigene). Das Netz zeigt auf das erste. */
uniform vec2 brow_field = vec2(0.0);

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
	if (COLOR.a > 0.5) {
		UV += brow_field * 0.25;
	}
}

void fragment() {
	ALBEDO = mix(vec3(0.015, 0.011, 0.009), hair_color * COLOR.rgb * 0.55, COLOR.a);
	ALPHA = clamp(texture(brow_texture, UV).r * 1.25, 0.0, 1.0) * mix(0.9, 0.85, COLOR.a);
	ROUGHNESS = 0.75;
	SPECULAR = 0.15;
}
