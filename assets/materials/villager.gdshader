// Leute im Dorf: gemalte Textur (tools/blender/lib/person.py). Die Haut in den Konzeptbildern ist kräftig orange. Mit natürlichen
// Farben (Grafikprofil: natural_colors) wird sie zu einem echten Hautton, und die Kleider verlieren etwas Buntheit.
shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
/** So viel Orange verliert die Haut (0 = wie gemalt). */
uniform float skin_calm : hint_range(0.0, 1.0) = 0.65;
#include "res://assets/materials/natural_tones.gdshaderinc"

void vertex() {
	// Eckenfarben sind in sRGB gespeichert; Forward+ rechnet linear.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec3 stored = texture(albedo_texture, UV).rgb;
	vec3 painted = stored * COLOR.rgb;
	// Haut: warmer Ton von Gelborange bis Rotorange, nicht zu dunkel (sonst zählten braune Schuhe und Hosen mit).
	// Nur die Textur zählt: Halstücher und Hüte liegen auf dem weissen Feld und behalten ihre Eckenfarbe.
	float hue = (stored.g - stored.b) / max(stored.r - stored.b, 0.001);
	float vivid = (stored.r - stored.b) / max(stored.r, 0.001);
	float skin = smoothstep(0.10, 0.22, hue) * (1.0 - smoothstep(0.58, 0.72, hue)) * smoothstep(0.35, 0.55, vivid) * smoothstep(0.16, 0.34, stored.r);
	float grey = dot(painted, vec3(0.30, 0.59, 0.11));
	vec3 flesh = mix(painted, grey * vec3(1.30, 0.93, 0.76), skin_calm);
	vec3 calm = mix(natural_tones(painted), flesh, skin);
	ALBEDO = mix(painted, calm, natural_colors);
	ROUGHNESS = mix(0.9, 0.62, skin * natural_colors);
	SPECULAR = mix(0.5, 0.35, skin);
}
