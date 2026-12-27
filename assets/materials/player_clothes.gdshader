// Kleider der Spielfigur: gemalte Textur mit Falten-Relief, darüber als Kachel die einzelnen Fäden oder Maschen des Stoffs.
// So bleibt der Stoff auch ganz nah scharf, ohne dass die grosse Textur wachsen muss.
// Welches Stück aus welchem Stoff ist, steht in player_clothes_kind.png (KINDS in tools/textures/build_player_textures.py):
// Rot = Gewebe, Grün = Maschen, Blau = Glanz.
shader_type spatial;

/** Genauigkeit der Menschen (Grafikprofil, setzt Graphics). Unter 0.75 ohne Fäden und Maschen. */
global uniform float figure_detail;
uniform sampler2D clothes_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D clothes_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D clothes_kind : filter_linear_mipmap, repeat_disable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D knit_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float thread_strength : hint_range(0.0, 2.0) = 0.6;

/** Umgefärbter Stoff (Deckkraft der Eckenfarbe 0): Das Bild gibt nur Helligkeit und Falten, die Farbe kommt aus der Ecke.
 * Gleicher Wert wie DYE_GAIN in make_npcs.py. */
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float DYE_GAIN = 2.26;
#else
const float DYE_GAIN = 6.0;
#endif
/** So oft wiederholt sich der Stoff über der Kleider-Textur (4096 × 2048). */
const vec2 THREAD_TILES = vec2(224.0, 112.0);
const vec2 KNIT_TILES = vec2(128.0, 64.0);

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec3 kind = texture(clothes_kind, UV).rgb;
	vec3 weave = vec3(0.5, 0.5, 1.0);
	vec3 knit = weave;
	if (figure_detail >= 0.75) {
		weave = texture(weave_normal, UV * THREAD_TILES).rgb;
		knit = texture(knit_normal, UV * KNIT_TILES).rgb;
	}
	vec2 thread = (weave.xy - 0.5) * kind.r + (knit.xy - 0.5) * kind.g;
	// Zwischen den Fäden ist es etwas dunkler.
	float gap = (1.0 - weave.z) * kind.r + (1.0 - knit.z) * kind.g;
	vec3 painted = texture(clothes_texture, UV).rgb;
	vec3 dyed = vec3(dot(painted, vec3(0.299, 0.587, 0.114)) * DYE_GAIN);
	ALBEDO = min(mix(dyed, painted, COLOR.a) * COLOR.rgb, vec3(0.9)) * (1.0 - gap * 0.5);
	NORMAL_MAP = vec3(texture(clothes_normal, UV).xy + thread * thread_strength, 1.0);
	ROUGHNESS = mix(0.92, 0.42, kind.b);
	SPECULAR = 0.35;
}
