// Haut der Spielfigur: Die Textur speichert die Haut als Verhältnis zur Hautfarbe, darum passt jeder Hautton.
// Maske: Rot = Augen behalten ihre eigene Farbe, Grün = Augenbrauen in Haarfarbe, Blau = Iris.
// Der Kopf hat eine eigene Textur je Gesicht. Hände, Arme, Ohren, Hals, Beine und Füsse (UV ab LIMB_UV) bekommen ihre Farbe
// aus den Eckenfarben des Modells (player_sculpt.py). Poren und Fältchen liegen als Kachel über allem.
// Texturen: tools/textures/build_player_textures.py. Farben und Gesicht setzt scripts/player/player_visual.gd.
shader_type spatial;

uniform sampler2D face_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D face_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
/** Kachel: Rot = Flecken, Grün = Poren, Blau = Glanz. */
uniform sampler2D skin_detail : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 skin_color : source_color = vec3(0.86, 0.63, 0.47);
uniform vec3 hair_color : source_color = vec3(0.36, 0.21, 0.11);
/** Augenfarbe; Deckkraft 0 = wie gemalt. */
uniform vec4 eye_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
/** Spalte und Zeile des Gesichts in der Textur (3 × 2 Felder). */
uniform vec2 face = vec2(0.0, 0.0);
/** Stärke der Hautporen im Relief. */
uniform float pore_strength : hint_range(0.0, 2.0) = 0.55;

/** Falten und Bartfläche (player_age.png): Rot/Grün = Relief, Blau = Schatten in den Falten, Deckkraft = Bart. Nur bei Dorfleuten. */
uniform sampler2D age_texture : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
/** Alter: 0 = glatt, 1 = tiefe Falten. */
uniform float age : hint_range(0.0, 1.0) = 0.0;
/** Bartschatten in Haarfarbe: 0 = rasiert, 1 = dicht (unter einem Bart). */
uniform float stubble : hint_range(0.0, 1.0) = 0.0;

/** 1,4 aus build_player_textures.py: Forward+ rechnet linear, der Compatibility-Renderer in sRGB. Brauen ebenso. */
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float GAIN = 1.4;
const float BROW_GAIN = 1.7;
const float IRIS_GAIN = 2.2;
const float DETAIL = 0.55;
#else
const float GAIN = 2.097;
const float BROW_GAIN = 3.2;
const float IRIS_GAIN = 5.0;
const float DETAIL = 1.0;
#endif
/** Grösse eines Gesichts in der Textur (1360 × 1024 von 4096 × 2048). */
const vec2 CELL = vec2(0.33203125, 0.5);
/** Poren am Kopf so dicht wie am übrigen Körper (SKIN_TILE in player_sculpt.py): Wiederholungen je Bogenmass und je Gesichtshöhe. */
const vec2 FACE_TILES = vec2(1.75, 5.0);
const float LIMB_UV = 3.0;
const float NAIL_UV = 7.5;
/** TONE_GAIN in player_sculpt.py. */
const float TONE_GAIN = 1.3;

varying flat float part;

void vertex() {
	part = UV.x < LIMB_UV ? 0.0 : (UV.x < NAIL_UV ? 1.0 : 2.0);
	if (part < 0.5 && UV.x < CELL.x && UV.y < CELL.y) {
		UV += face * CELL;
	}
}

void fragment() {
	vec2 tile = UV;
	if (part < 0.5) {
		// Vorn liegt mehr Auflösung (face_angle in player_shape.py); die Poren sollen trotzdem überall gleich gross sein.
		tile = UV / CELL - face;
		float turn = 2.0 * tile.x - 1.0;
		tile = vec2(PI * (0.35 * turn + 0.65 * turn * turn * turn), tile.y) * FACE_TILES;
	}
	vec3 detail = texture(skin_detail, tile).rgb;
	vec3 pores = texture(skin_normal, tile).rgb;
	vec3 color;
	float eye = 0.0;
	float wet = 0.0;
	float nail = 0.0;
	vec3 relief = vec3(0.5, 0.5, 1.0);
	if (part < 0.5) {
		vec3 stored = texture(face_texture, UV).rgb;
		vec3 mask = texture(face_mask, UV).rgb;
		// Am Lidrand mischt sich beides: Erst ab der Hälfte zählt ein Bildpunkt zum Auge, sonst entstünde ein grauer Saum.
		eye = smoothstep(0.35, 0.80, mask.r);
		wet = smoothstep(0.6, 1.0, mask.r);
		color = stored * GAIN * skin_color * COLOR.rgb;
		color = mix(color, stored, eye);
		color = mix(color, stored * BROW_GAIN * hair_color, mask.g);
		// Iris: Helligkeit der Malerei, damit Pupille und Rand dunkel bleiben.
		float iris_light = max(stored.r, max(stored.g, stored.b)) * IRIS_GAIN;
		color = mix(color, min(iris_light, 1.3) * eye_color.rgb, mask.b * eye_color.a);
		relief = texture(face_normal, UV).rgb;
		if (age + stubble > 0.0) {
			vec4 old = texture(age_texture, UV / CELL - face);
			color *= 1.0 - old.b * age * DETAIL * vec3(0.30, 0.48, 0.52);
			color = mix(color, hair_color * 0.55, old.a * stubble);
			relief.xy += (old.rg - 0.5) * age;
		}
	} else {
		color = COLOR.rgb * TONE_GAIN * skin_color;
		nail = part > 1.5 ? 1.0 : 0.0;
	}
	float skin = (1.0 - eye) * (1.0 - nail);
	// Flecken: mal rötlicher, mal heller. Poren: etwas dunkler und röter als die Haut.
	color *= mix(vec3(1.0), 1.0 + (detail.r - 0.5) * DETAIL * vec3(0.12, 0.24, 0.27), skin);
	color *= mix(vec3(1.0), 1.0 - detail.g * DETAIL * vec3(0.10, 0.17, 0.19), skin);
	ALBEDO = min(color, vec3(1.0));
	NORMAL_MAP = vec3(relief.xy + (pores.xy - 0.5) * pore_strength * skin, 1.0);
	ROUGHNESS = mix(mix(0.62 - (detail.b - 0.5) * 0.30, 0.30, nail), 0.07, wet);
	SPECULAR = mix(mix(0.42, 0.5, nail), 0.6, wet);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = 0.16 * skin;
#endif
	// Gegen das Licht schimmert die Haut rötlich durch, vor allem an den Ohren.
	BACKLIGHT = skin * skin_color * vec3(0.10, 0.030, 0.018);
}
