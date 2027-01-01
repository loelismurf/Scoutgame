// Einzelne Strähnen über Frisuren und als Bart (tools/blender/lib/human_strands.py). Bild: human_strands.png, 4 Reihen × 8 Felder,
// Wurzel unten. Haarfarbe = hair_color (Spielfigur) mal Eckenfarbe (je Strähne etwas anders).
shader_type spatial;
render_mode cull_disabled;

#include "res://assets/materials/human_hair_light.gdshaderinc"
#include "res://assets/materials/texture_level.gdshaderinc"

/** Genauigkeit der Menschen (Grafikprofil, setzt Graphics). Unter 0.75 fehlen die Strähnen: Die Frisur darunter genügt. */
global uniform float figure_detail;
uniform sampler2D strand_texture : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair_color : source_color = vec3(1.0);
/** Glanz der Haare. */
uniform float shine : hint_range(0.0, 2.0) = 0.55;
/** Ab dieser Entfernung (m) werden die Strähnen weggelassen. */
uniform float far_away : hint_range(2.0, 60.0) = 14.0;

varying vec3 strand;
varying float strand_shift;
varying flat float is_beard;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
	strand = MODELVIEW_NORMAL_MATRIX * BINORMAL;
	strand_shift = COLOR.g * 40.0;
	is_beard = 1.0 - UV.y > 0.5 && 1.0 - UV.y < 0.75 ? 1.0 : 0.0;
	float distance_to_eye = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	if (is_beard < 0.5 && (figure_detail < 0.75 || distance_to_eye > far_away)) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 hair = texture(strand_texture, UV);
	float level = max(TEXTURE_LEVEL(strand_texture, UV), 0.0);
	float along = fract((1.0 - UV.y) * 4.0);                       // 0 = Wurzel, 1 = Spitze
	float dense = UV.y > 0.75 ? 0.16 : 0.05;                       // feine Haare bleiben von weitem durchscheinend
	float cover = clamp(hair.a * (1.0 + level * dense), 0.0, 1.0) * smoothstep(0.0, UV.y > 0.75 ? 0.35 : 0.14, along);
	float limit = 0.33;
	if (figure_detail >= 0.75) {
		// Weicher Rand wie in human_hair: Das Raster wechselt in jedem Bild, die Kantenglättung mittelt es.
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy + 5.588238 * floor(mod(TIME * 60.0, 32.0)), vec2(0.06711056, 0.00583715))));
		limit = mix(0.34, 0.42, grain);               // schmales Band: Mit einem breiten wirken lange Haare durchsichtig und flimmern
	}
	ALPHA = step(limit, cover);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float light = mix(0.62, 1.45, smoothstep(0.25, 0.80, hair.r)) * mix(0.80, 1.08, smoothstep(0.0, 0.55, along));
	ALBEDO = clamp(COLOR.rgb * hair_color * light, vec3(0.0), vec3(0.9));
	ROUGHNESS = 0.65;                                              // für Himmel und Umgebung; das Sonnenlicht rechnet light()
	SPECULAR = 0.18;
}

void light() {
	float shift = fract(strand_shift) * 2.0 - 1.0;
	hair_light(NORMAL, LIGHT, VIEW, normalize(strand), shift, ALBEDO * 2.0, shine * mix(1.0, 0.5, is_beard), LIGHT_COLOR * ATTENUATION,
			DIFFUSE_LIGHT, SPECULAR_LIGHT);
}
