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
/** So weich ist das Licht in den Falten (0 = jede Falte scharf). */
uniform float fold_softness : hint_range(0.0, 1.0) = 0.55;

group_uniforms legs;
/** Röcke hängen an der Hüfte und werden hier über die Beine gelegt (ClothDrape). Bewegung der Oberschenkel gegenüber der Hüfte. */
uniform mat4 left_leg = mat4(1.0);
uniform mat4 right_leg = mat4(1.0);
/** 1 = linkes Bein ganz vorn, −1 = rechtes. Vorn liegt der Stoff auf dem vorderen Bein, hinten am hinteren. */
uniform float left_ahead = 0.0;
/** Dasselbe für die Unterschenkel: Unter dem Knie hebt die Wade den Stoff hinten an. left_behind: 1 = linker Fuss ganz hinten. */
uniform mat4 left_shin = mat4(1.0);
uniform mat4 right_shin = mat4(1.0);
uniform float left_behind = 0.0;
/** So stark hebt die Wade den Stoff (1 = er klebt an ihr). */
uniform float calf_lift : hint_range(0.0, 1.0) = 0.45;
/** Ebene durch die Knie im Stehen: Richtung nach unten (xyz) und Lage (w). */
uniform vec4 knee_plane = vec4(0.0, -1.0, 0.0, 9.0);
/** Hüfte, Knie und Fuss, links und rechts, mit Dicke (w): Hier kommt kein Bein durch den Stoff. */
uniform vec4 leg_points[6];
/** 1 = Der Stoff hängt über gebeugte Knie (sitzen, knien). */
uniform float over_knees = 0.0;
/** So viel enger (Meter) sitzt der Bund, damit er nicht durch das Oberteil sticht. */
uniform float waist_tuck = 0.006;
/** Kurze Hose unter dem Rock: wird so viele Meter weiter hinten gezeichnet, damit sie nie durch den Rock sticht. */
uniform float drawn_behind = 0.0;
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

/** Innenseite eines Rocks: liegt immer im Schatten. */
varying float lining;

/** Schiebt einen Punkt aus dem Bein zwischen a und b heraus, möglichst vom Körper weg (away). thinner: Futter liegt tiefer. */
vec3 out_of_leg(vec3 point, vec4 a, vec4 b, vec3 away, float thinner) {
	vec3 along = b.xyz - a.xyz;
	float size = max(dot(along, along), 0.0001);
	float t = clamp(dot(point - a.xyz, along) / size, 0.0, 1.0);
	vec3 off = point - a.xyz - along * t;
	float thick = mix(a.w, b.w, t) - thinner;
	float inside = dot(off, off) - thick * thick;
	if (inside >= 0.0) {
		return vec3(0.0);
	}
	vec3 way = off + away * thick * 0.8;                 // auch tief im Bein nach aussen, sonst reisst der Saum
	way = normalize(way - along * dot(way, along) / size);
	float toward = dot(off, way);
	return way * (sqrt(toward * toward - inside) - toward);
}

void vertex() {
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
	lining = 0.0;
	float hang = UV2.y;
	if (hang > 0.001) {
		float angle = UV2.x * TAU;
		vec3 away = vec3(sin(angle), 0.0, -cos(angle));      // vom Körper weg; 0 = vorn (−Z)
		vec3 rest_away = away;
		lining = step(0.5, CUSTOM0.y);
		// Falten nur halb so stark schattieren: Sonst leuchtet jede Flanke, auf die die Sonne flach trifft, als heller Strich.
		NORMAL = normalize(mix(NORMAL, away * (1.0 - 2.0 * lining), fold_softness * min(hang * 4.0, 1.0) * (1.0 - over_knees)));
		float loose = pow(hang, 1.4);
		float follows = CUSTOM0.x;
		float left = clamp(0.5 - 0.55 * sin(angle) + 0.5 * cos(angle) * left_ahead, 0.0, 1.0);
		mat4 leg = left_leg * left + right_leg * (1.0 - left);
		float under_knee = smoothstep(-0.06, 0.24, dot(VERTEX, knee_plane.xyz) - knee_plane.w) * smoothstep(0.35, -0.45, cos(angle)) * calf_lift;
		float left_calf = clamp(0.5 - 0.55 * sin(angle) + 0.5 * left_behind, 0.0, 1.0);
		leg = leg * (1.0 - under_knee) + (left_shin * left_calf + right_shin * (1.0 - left_calf)) * under_knee;
		VERTEX = mix(VERTEX, (leg * vec4(VERTEX, 1.0)).xyz, follows);
		NORMAL = normalize(mix(NORMAL, mat3(leg) * NORMAL, follows));
		TANGENT = normalize(mix(TANGENT, mat3(leg) * TANGENT, follows));
		away = normalize(mix(away, mat3(leg) * away, follows));
		// Am Unterschenkel zeigt «vom Körper weg» beim Sitzen nach vorn statt nach oben.
		vec3 away_shin = normalize(mat3(left_shin * left + right_shin * (1.0 - left)) * rest_away);
		vec3 move = sway * loose;
		float outward = dot(move, away);
		move -= away * min(outward, 0.0) * 0.85;             // zum Bein hin gibt der Stoff kaum nach
		float wave = 0.5 + 0.5 * sin(angle * 5.0 + hang * 4.0 - TIME * 5.0) * cos(angle * 2.0 + TIME * 1.7);
		move += away * (flutter * wave + flare) * loose;
		move.y += length(move) * 0.35 * hang;                // der Saum schwingt im Bogen, darum hebt er sich
		VERTEX += move;
		if (leg_points[0].w > 0.0) {
			vec3 push = vec3(0.0);
			for (int i = 0; i < 6; i += 3) {
				push += out_of_leg(VERTEX + push, leg_points[i], leg_points[i + 1], away, lining * 0.012);
				push += out_of_leg(VERTEX + push, leg_points[i + 1], leg_points[i + 2], away_shin, lining * 0.012) * (1.0 - over_knees);
			}
			VERTEX += push * smoothstep(0.05, 0.25, hang);
		}
		NORMAL = normalize(NORMAL + away.zyx * vec3(-1.0, 0.0, 1.0) * cos(angle * 5.0 + hang * 4.0 - TIME * 5.0) * flutter * 12.0 * loose);
	}
	if (leg_points[0].w > 0.0) {
		VERTEX -= vec3(sin(UV2.x * TAU), 0.0, -cos(UV2.x * TAU)) * waist_tuck * (1.0 - smoothstep(0.0, 0.2, hang));
	}
	if (drawn_behind > 0.0) {
		// Entlang des Blicks verschoben: Am Bild ändert sich nichts, nur die Tiefe.
		VERTEX += normalize(VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz) * drawn_behind;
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
	if (lining > 0.5) {
		SPECULAR = 0.0;
		AO = 0.7;
		AO_LIGHT_AFFECT = 1.0;
	}
}
