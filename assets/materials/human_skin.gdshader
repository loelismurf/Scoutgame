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
/** Gesicht in vierfacher Auflösung (tools/textures/build_human_details.py): Rot/Grün = Relief, Blau = Vertiefung. */
uniform sampler2D face_detail : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
/** Falten des Alters, gleich aufgeteilt. */
uniform sampler2D face_age : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
/** Alter: 0 = keine Falten, 1 = alt. */
uniform float age : hint_range(0.0, 1.5) = 0.0;
/** Stärke der Poren und Lippenrillen im Gesicht. */
uniform float face_strength : hint_range(0.0, 2.0) = 0.8;
uniform vec3 skin_color : source_color = vec3(1.0);
/** Stärke der Hautporen und der Falten im Relief. */
uniform float pore_strength : hint_range(0.0, 2.0) = 0.45;
uniform float wrinkle_strength : hint_range(0.0, 3.0) = 1.0;
/** So oft wiederholen sich die Poren über dem Hautbild. */
uniform float pore_tiles : hint_range(1.0, 100.0) = 26.0;

/** Ausschnitt des Gesichts im Hautbild: Ecke und Grösse. */
const vec4 FACE_FIELD = vec4(0.75, 0.40, 0.25, 0.25);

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
	vec2 face = (UV - FACE_FIELD.xy) / FACE_FIELD.zw;
	vec2 rim = min(face, 1.0 - face);
	float is_face = is_fine ? smoothstep(0.0, 0.08, min(rim.x, rim.y)) : 0.0;
	vec3 close = vec3(0.5, 0.5, 0.0);
	vec3 folds = vec3(0.5, 0.5, 0.0);
	if (is_face > 0.0) {
		close = mix(close, texture(face_detail, face).rgb, is_face);
		folds = mix(folds, texture(face_age, face).rgb, is_face);
	}
	float tile = 1.0 - is_face * 0.75;
	vec3 stored = texture(skin_texture, UV).rgb * SKIN_GAIN;
	vec3 color = stored * skin_color * COLOR.rgb;
	color *= 1.0 + (detail.r - 0.5) * vec3(0.06, 0.12, 0.13);
	color *= 1.0 - detail.g * vec3(0.06, 0.11, 0.12) * tile;
	color *= 1.0 - close.b * vec3(0.16, 0.24, 0.26) * face_strength;
	color *= 1.0 - folds.b * vec3(0.22, 0.32, 0.34) * age;
	ALBEDO = min(color, vec3(0.95));
	vec2 relief = texture(skin_normal, UV).xy - 0.5;
	NORMAL_MAP = vec3(relief * wrinkle_strength + (pores.xy - 0.5) * pore_strength * tile
			+ (close.xy - 0.5) * face_strength + (folds.xy - 0.5) * age + 0.5, 1.0);
	// Lippen (röter als die übrige Haut) glänzen etwas mehr.
	float lips = smoothstep(0.25, 0.6, 1.0 - stored.g / max(stored.r, 0.001));
	// Stirn, Nase und Kinn sind etwas fettiger als die Wangen; in den Poren glänzt nichts.
	float oil = is_face * smoothstep(0.17, 0.03, abs(face.y - 0.47)) * (1.0 - smoothstep(0.78, 0.95, face.x));
	ROUGHNESS = mix(0.55 - oil * 0.07 - (detail.b - 0.5) * 0.25 + close.b * 0.25, 0.32, lips);
	SPECULAR = 0.42;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = is_fine ? 0.30 : 0.0;
#endif
	// Gegen das Licht schimmert die Haut rötlich durch. Mehr davon gibt auf der Wange einen harten Rand, wo der Schatten beginnt.
	BACKLIGHT = ALBEDO * vec3(0.022, 0.008, 0.005);
}
