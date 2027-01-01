// Haare der Menschen: fotografierte Strähnen auf dünnen Flächen, einzelne Haare laufen am Rand fein aus.
// Das Bild speichert die Helligkeit als Verhältnis zur Mitte, Haarfarbe = hair_color (Spielfigur,
// setzt scripts/player/player_visual.gd) mal Eckenfarbe (Dorfleute, make_npcs.py).
// Bilder: tools/textures/build_human_wear.py.
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
#include "res://assets/materials/texture_level.gdshaderinc"

/** Genauigkeit der Menschen (Grafikprofil, setzt Graphics). Ab 0.75 laufen die Haare weich aus. */
global uniform float figure_detail;
uniform sampler2D hair_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair_color : source_color = vec3(1.0);
uniform float hair_gain : hint_range(1.0, 4.0) = 3.0;
/** Unterschied zwischen hellen und dunklen Strähnen. */
uniform float contrast : hint_range(0.2, 2.0) = 0.9;
/** Ab dieser Deckkraft zählt ein Haar (kleiner = dichter). */
uniform float density : hint_range(0.02, 0.9) = 0.30;
uniform float shine : hint_range(0.0, 1.0) = 0.30;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec4 hair = texture(hair_texture, UV);
	vec3 tone = COLOR.rgb * hair_color;
	float light = pow(max(hair.r * hair_gain, 0.02), contrast);
	// Kleine Bilder der Textur mischen Haar und Luft: von weitem sonst kahl.
	float level = max(TEXTURE_LEVEL(hair_texture, UV), 0.0);
	float cover = clamp(hair.a * (1.0 + level * 0.22), 0.0, 1.0);
	float limit = density;
	if (figure_detail >= 0.75) {
		// Weicher Rand: Das Raster wechselt in jedem Bild, die Kantenglättung über mehrere Bilder (FSR 2) mittelt es.
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy + 5.588238 * floor(mod(TIME * 60.0, 32.0)), vec2(0.06711056, 0.00583715))));
		limit = mix(0.30, 0.38, grain);               // schmales Band, sonst wirkt das Haar durchsichtig
	}
	ALPHA = step(limit, cover);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = clamp(tone * light, vec3(0.0), vec3(0.9));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = mix(0.72, 0.48, clamp(light * 0.6, 0.0, 1.0));
	SPECULAR = shine;
	BACKLIGHT = tone * 0.18;
}
