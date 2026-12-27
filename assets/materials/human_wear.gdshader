// Kleider und Schuhe der Menschen: fotografierter Stoff mit Falten-Relief, darüber als Kachel einzelne Fäden oder Maschen.
// Das Bild speichert den Stoff als Verhältnis zur mittleren Farbe des Teils, die Eckenfarbe ist die Stofffarbe (make_npcs.py).
// Bilder: tools/textures/build_human_wear.py.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

/** Genauigkeit der Menschen (Grafikprofil, setzt Graphics). Unter 0.75 ohne Fäden und Maschen. */
global uniform float figure_detail;
uniform sampler2D cloth_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D thread_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
/** GAIN aus build_human_wear.py (1 = Bild ist die Farbe selbst). */
uniform float wear_gain : hint_range(1.0, 4.0) = 3.0;
uniform float fold_strength : hint_range(0.0, 3.0) = 1.9;
uniform float thread_strength : hint_range(0.0, 2.0) = 0.7;
/** So oft wiederholen sich die Fäden oder Maschen über dem Bild. */
uniform float thread_tiles : hint_range(1.0, 300.0) = 110.0;
uniform float roughness_base : hint_range(0.0, 1.0) = 0.9;
/** Helle Härchen am Rand, wie bei Wolle und Baumwolle. */
uniform float fuzz : hint_range(0.0, 1.0) = 0.08;

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec3 thread = vec3(0.5, 0.5, 1.0);
	if (figure_detail >= 0.75) {
		thread = texture(thread_normal, UV * thread_tiles).rgb;
	}
	vec3 cloth = texture(cloth_texture, UV).rgb * wear_gain;
	ALBEDO = min(cloth * COLOR.rgb, vec3(0.88)) * (1.0 - (1.0 - thread.z) * 0.5 * thread_strength);
	vec2 folds = (texture(cloth_normal, UV).xy - 0.5) * fold_strength;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL_MAP = vec3(folds + (thread.xy - 0.5) * thread_strength + 0.5, 1.0);
	ROUGHNESS = roughness_base;
	SPECULAR = 0.3;
	RIM = fuzz;
	RIM_TINT = 0.3;
}
