// Krawatte der Spielfigur: Das Muster kommt als Bild vom Editor (TiePattern.texture_of, gesetzt von PlayerVisual.tie_pattern),
// das Gewebe liegt als feine Kachel darüber. Die UV zeigen auf das ausgebreitete, dreieckige Tuch.
shader_type spatial;

/** Genauigkeit der Menschen (Grafikprofil, setzt Graphics). Unter 0.75 ohne Gewebe. */
global uniform float figure_detail;
uniform sampler2D tie_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float thread_strength : hint_range(0.0, 2.0) = 0.5;
const vec2 THREAD_TILES = vec2(110.0, 55.0);

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec3 weave = figure_detail >= 0.75 ? texture(weave_normal, UV * THREAD_TILES).rgb : vec3(0.5, 0.5, 1.0);
	ALBEDO = min(texture(tie_texture, UV).rgb * COLOR.rgb, vec3(0.9)) * (1.0 - (1.0 - weave.z) * 0.5);
	NORMAL_MAP = vec3(vec2(0.5) + (weave.xy - 0.5) * thread_strength, 1.0);
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
}
