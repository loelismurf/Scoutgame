// Haut der Spielfigur: Die Textur speichert die Haut als Verhältnis zur Hautfarbe, darum passt jeder Hautton.
// Maske: Rot = Augen behalten ihre eigene Farbe, Grün = Augenbrauen in Haarfarbe.
// Texturen: tools/textures/build_player_textures.py. Farben und Gesicht setzt scripts/player/player_visual.gd.
shader_type spatial;

uniform sampler2D face_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 skin_color : source_color = vec3(0.86, 0.63, 0.47);
uniform vec3 hair_color : source_color = vec3(0.36, 0.21, 0.11);
/** Spalte und Zeile des Gesichts in der Textur (3 × 2 Felder). */
uniform vec2 face = vec2(0.0, 0.0);

/** 1,4 aus build_player_textures.py: Forward+ rechnet linear, der Compatibility-Renderer in sRGB. Brauen ebenso. */
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float GAIN = 1.4;
const float BROW_GAIN = 1.7;
#else
const float GAIN = 2.097;
const float BROW_GAIN = 3.2;
#endif
/** Grösse eines Gesichts in der Textur (680 × 512 von 2048 × 1024). */
const vec2 CELL = vec2(0.33203125, 0.5);

void vertex() {
	if (UV.x < CELL.x && UV.y < CELL.y) {
		UV += face * CELL;
	}
}

void fragment() {
	vec3 stored = texture(face_texture, UV).rgb;
	vec2 mask = texture(face_mask, UV).rg;
	vec3 color = min(stored * GAIN * skin_color, vec3(1.0));
	color = mix(color, stored, mask.r);
	color = mix(color, stored * BROW_GAIN * hair_color, mask.g);
	ALBEDO = color * COLOR.rgb;
	ROUGHNESS = mix(0.78, 0.35, mask.r);
	SPECULAR = 0.35;
}
