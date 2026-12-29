// Kleider der Spielfigur: gemalte Textur mit Falten-Relief, darüber als Kachel die einzelnen Fäden oder Maschen des Stoffs.
// So bleibt der Stoff auch ganz nah scharf, ohne dass die grosse Textur wachsen muss.
// Welches Stück aus welchem Stoff ist, steht in player_clothes_kind.png (KINDS in tools/textures/build_player_textures.py):
// Rot = Gewebe, Grün = Maschen, Blau = Glanz.
shader_type spatial;

/** Genauigkeit der Menschen (Grafikprofil, setzt Graphics). Unter 0.75 ohne Fäden und Maschen. */
global uniform float figure_detail;
uniform sampler2D clothes_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D clothes_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D clothes_kind : filter_linear_mipmap, repeat_disable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D knit_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float thread_strength : hint_range(0.0, 2.0) = 0.6;

group_uniforms dye;
/** Gewählte Stofffarbe (PlayerVisual). Deckkraft 0 = so, wie der Stoff gemalt ist. */
uniform vec4 dye_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
/** Mittlere Helligkeit des gemalten Stoffs (GarmentData.dye_tone): Falten und Nähte bleiben im Verhältnis dazu erhalten. */
uniform float dye_tone : hint_range(0.01, 1.0) = 0.2;

group_uniforms sway;
/** Auslenkung des Saums in Metern (ClothSway). Wie stark eine Stelle mitgeht: UV2.y (0 = Bund, 1 = Saum), UV2.x = Richtung. */
uniform vec3 sway = vec3(0.0);
/** Höhe der kleinen Wellen und so weit steht der Saum rundum ab, in Metern. */
uniform float flutter = 0.0;
uniform float flare = 0.0;
group_uniforms;

/** Umgefärbter Stoff (Deckkraft der Eckenfarbe 0): Das Bild gibt nur Helligkeit und Falten, die Farbe kommt aus der Ecke.
 * Gleicher Wert wie DYE_GAIN in make_npcs.py. */
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float DYE_GAIN = 2.26;
#else
const float DYE_GAIN = 6.0;
#endif
/** So oft wiederholt sich der Stoff über der Kleider-Textur (4096 × 2048). */
const vec2 THREAD_TILES = vec2(224.0, 112.0);
const vec2 KNIT_TILES = vec2(128.0, 64.0);

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
	float hang = UV2.y;
	if (hang > 0.001) {
		float angle = UV2.x * TAU;
		vec3 away = vec3(sin(angle), 0.0, -cos(angle));      // vom Körper weg; 0 = vorn (−Z)
		float loose = pow(hang, 1.4);
		vec3 move = sway * loose;
		float outward = dot(move, away);
		move -= away * min(outward, 0.0) * 0.85;             // zum Bein hin gibt der Stoff kaum nach
		float wave = 0.5 + 0.5 * sin(angle * 5.0 + hang * 4.0 - TIME * 5.0) * cos(angle * 2.0 + TIME * 1.7);
		move += away * (flutter * wave + flare) * loose;
		move.y += length(move) * 0.35 * hang;                // der Saum schwingt im Bogen, darum hebt er sich
		VERTEX += move;
		NORMAL = normalize(NORMAL + away.zyx * vec3(-1.0, 0.0, 1.0) * cos(angle * 5.0 + hang * 4.0 - TIME * 5.0) * flutter * 12.0 * loose);
	}
}

void fragment() {
	vec3 kind = texture(clothes_kind, UV).rgb;
	vec3 weave = vec3(0.5, 0.5, 1.0);
	vec3 knit = weave;
	if (figure_detail >= 0.75) {
		weave = texture(weave_normal, UV * THREAD_TILES).rgb;
		knit = texture(knit_normal, UV * KNIT_TILES).rgb;
	}
	vec2 thread = (weave.xy - 0.5) * kind.r + (knit.xy - 0.5) * kind.g;
	// Zwischen den Fäden ist es etwas dunkler.
	float gap = (1.0 - weave.z) * kind.r + (1.0 - knit.z) * kind.g;
	vec3 painted = texture(clothes_texture, UV).rgb;
	vec3 dyed = vec3(dot(painted, vec3(0.299, 0.587, 0.114)) * DYE_GAIN);
	vec3 cloth = mix(dyed, painted, COLOR.a);
	// Nur Stoff färben: Knöpfe und Innenseiten sind einfarbig gemalt und viel dunkler (Eckenfarbe).
	float shade = clamp(dot(painted, vec3(0.2126, 0.7152, 0.0722)) / dye_tone, 0.25, 1.9);
	cloth = mix(cloth, dye_color.rgb * shade, dye_color.a);
	ALBEDO = min(cloth * COLOR.rgb, vec3(0.9)) * (1.0 - gap * 0.5);
	NORMAL_MAP = vec3(texture(clothes_normal, UV).xy + thread * thread_strength, 1.0);
	ROUGHNESS = mix(0.92, 0.42, kind.b);
	SPECULAR = 0.35;
}
