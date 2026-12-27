// Haut aller Menschen: Das Bild speichert die Haut als Verhältnis zur mittleren Hautfarbe, darum passt jeder Hautton.
// Hautton = skin_color (Spielfigur, setzt scripts/player/player_visual.gd) mal Eckenfarbe (Dorfleute, make_npcs.py).
// Poren liegen als feine Kachel darüber. Bilder: tools/textures/build_human_skins.py.
shader_type spatial;

/** Genauigkeit der Menschen (Grafikprofil, setzt Graphics). Unter 0.75 ohne Poren. */
global uniform float figure_detail;
uniform sampler2D skin_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
/** Kachel: Rot = Flecken, Grün = Poren, Blau = Glanz. */
uniform sampler2D pore_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pore_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 skin_color : source_color = vec3(1.0);
/** Stärke der Hautporen und der Falten im Relief. */
uniform float pore_strength : hint_range(0.0, 2.0) = 0.45;
uniform float wrinkle_strength : hint_range(0.0, 3.0) = 1.0;
/** So oft wiederholen sich die Poren über dem Hautbild. */
uniform float pore_tiles : hint_range(1.0, 100.0) = 26.0;

/** GAIN aus build_human_skins.py. Der Compatibility-Renderer rechnet in sRGB, dort ist es entsprechend weniger. */
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float SKIN_GAIN = 1.2;
#else
const float SKIN_GAIN = 1.5;
#endif

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec3 detail = vec3(0.5, 0.0, 0.5);
	vec3 pores = vec3(0.5, 0.5, 1.0);
	bool is_fine = figure_detail >= 0.75;
	if (is_fine) {
		detail = texture(pore_detail, UV * pore_tiles).rgb;
		pores = texture(pore_normal, UV * pore_tiles).rgb;
	}
	vec3 stored = texture(skin_texture, UV).rgb * SKIN_GAIN;
	vec3 color = stored * skin_color * COLOR.rgb;
	color *= 1.0 + (detail.r - 0.5) * vec3(0.06, 0.12, 0.13);
	color *= 1.0 - detail.g * vec3(0.06, 0.11, 0.12);
	ALBEDO = min(color, vec3(0.95));
	vec2 relief = texture(skin_normal, UV).xy - 0.5;
	NORMAL_MAP = vec3(relief * wrinkle_strength + (pores.xy - 0.5) * pore_strength + 0.5, 1.0);
	// Lippen (röter als die übrige Haut) glänzen etwas mehr.
	float lips = smoothstep(0.25, 0.6, 1.0 - stored.g / max(stored.r, 0.001));
	ROUGHNESS = mix(0.56 - (detail.b - 0.5) * 0.25, 0.38, lips);
	SPECULAR = 0.42;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = is_fine ? 0.18 : 0.0;
#endif
	// Gegen das Licht schimmert die Haut rötlich durch. Mehr davon gibt auf der Wange einen harten Rand, wo der Schatten beginnt.
	BACKLIGHT = ALBEDO * vec3(0.022, 0.008, 0.005);
}
