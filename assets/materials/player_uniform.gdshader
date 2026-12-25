// Pfadihemd in den Farben der Stufe. Die Textur zeigt ein beiges Hemd; gespeichert wird im Spiel nur, wie viel heller
// oder dunkler jede Stelle ist als der Stoff (cloth_color). So bleiben Falten, Nähte und Gewebe in jeder Farbe erhalten.
// Maske: Rot = Stoff (Knöpfe behalten ihre Farbe), Grün = Besatz, Blau = Muster (Passe und Ärmelstreifen).
// Texturen: tools/textures/build_player_textures.py. Farben: data/looks/uniforms/, gesetzt von scripts/player/player_visual.gd.
shader_type spatial;

uniform sampler2D clothes_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D clothes_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D uniform_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D clothes_kind : filter_linear_mipmap, repeat_disable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float thread_strength : hint_range(0.0, 2.0) = 0.6;
/** Mittlere Farbe des gemalten Stoffs. */
uniform vec3 cloth_color : source_color = vec3(0.710, 0.576, 0.398);
uniform vec3 shirt_color : source_color = vec3(0.710, 0.576, 0.398);
uniform vec3 trim_color : source_color = vec3(0.45, 0.30, 0.18);
uniform vec3 pattern_color : source_color = vec3(0.35, 0.07, 0.08);
/** 0 = ohne Passe und Ärmelstreifen, 1 = mit. */
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.0;
/** Ausschnitt der Kleider-Textur, den die Maske zeigt: UNIFORM_AREA / CLOTHES_ATLAS aus player_shape.py. */
uniform vec2 mask_area = vec2(0.375, 0.21875);

/** So oft wiederholt sich das Gewebe über der Kleider-Textur (4096 × 2048). */
const vec2 THREAD_TILES = vec2(224.0, 112.0);

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec3 painted = texture(clothes_texture, UV).rgb;
	vec3 mask = texture(uniform_mask, UV / mask_area).rgb;
	vec3 target = mix(shirt_color, pattern_color, mask.b * pattern_strength);
	target = mix(target, trim_color, mask.g);
	ALBEDO = min(mix(painted, painted / cloth_color * target, mask.r), vec3(1.0)) * COLOR.rgb;
	// Gewebe wie in player_clothes.gdshader; Knöpfe (nicht Rot in der Maske) sind glatt und glänzen etwas.
	vec3 thread = texture(weave_normal, UV * THREAD_TILES).rgb;
	float cloth = texture(clothes_kind, UV).r * mask.r;
	NORMAL_MAP = vec3(texture(clothes_normal, UV).xy + (thread.xy - 0.5) * thread_strength * cloth, 1.0);
	ALBEDO *= 1.0 - (1.0 - thread.z) * 0.5 * cloth;
	ROUGHNESS = mix(0.45, 0.88, mask.r);
	SPECULAR = 0.3;
}
