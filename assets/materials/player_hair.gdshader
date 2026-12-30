// Haare der Spielfigur. Jede Strähne ist ein schmales Band aus vielen gemalten Haaren (player_hair.png); gegen die Spitze und den
// Rand hin fallen immer mehr einzelne Haare weg. So läuft die Strähne fein aus, statt wie ein Zacken aufzuhören.
// Eckenfarbe aus player_hair.py: Rot = Helligkeit, Grün = Weg vom Ansatz (0) zur Spitze (1), Blau = Abstand vom Rand (1 = Mitte).
// Die Haarfarbe setzt scripts/player/player_visual.gd.
shader_type spatial;
render_mode diffuse_burley, cull_disabled;

uniform sampler2D strand_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D strand_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 hair_color : source_color = vec3(0.36, 0.21, 0.11);
/** So stark fransen Spitzen und Ränder aus (0 = geschlossene Strähne). */
uniform float fray : hint_range(0.0, 1.0) = 0.85;
/** Unterschied zwischen einzelnen Haaren: heller und dunkler als die Haarfarbe. */
uniform float mixture : hint_range(0.0, 1.0) = 0.45;
/** Nur schwach: Den Glanz machen die einzelnen Haare darüber (human_strands.gdshader), sonst schimmert der Haaransatz grau. */
uniform float shine : hint_range(0.0, 1.0) = 0.015;

void fragment() {
	float light = texture(strand_texture, UV).r;
	// Feine Haare: dieselbe Textur enger gelegt, damit die Fransen dünn sind.
	float single = texture(strand_texture, UV * vec2(2.7, 0.35)).r;
	float tip = smoothstep(0.35, 1.0, COLOR.g);
	float edge = 1.0 - smoothstep(0.0, 0.55, COLOR.b);
	float thin = clamp(tip * 0.85 + edge * (0.25 + 0.65 * tip), 0.0, 1.0) * fray;
	float far = smoothstep(4.0, 14.0, length(VERTEX));      // von weitem zählt die Form, nicht das einzelne Haar
	ALPHA = clamp(0.5 + (smoothstep(0.42, 0.88, single) - thin * mix(1.0, 0.55, far)) * 3.0, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	float tone = 1.0 + (light - 0.62) * 2.2 * mixture;
	// Am Ansatz dunkler, an den Spitzen von der Sonne gebleicht.
	tone *= mix(0.72, 1.12, smoothstep(0.0, 0.8, COLOR.g));
	ALBEDO = clamp(hair_color * light * COLOR.r * tone, vec3(0.0), vec3(1.0));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL_MAP = texture(strand_normal, UV).xyz;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = mix(0.88, 0.70, light);
	SPECULAR = shine;
	BACKLIGHT = hair_color * 0.22 * (0.3 + 0.7 * COLOR.g);
}
