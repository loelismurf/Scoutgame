// Mähne, Schopf, Schweif und Behang: Jede Strähne ist ein Band, darin liegen feine Haare mit Lücken am Rand und an der Spitze.
//   UV     x = quer, y = von der Wurzel (0) zur Spitze (1)       UV2    Ort im Stehen (vorn, hoch)
//   COLOR  rot = Zufallszahl der Strähne, grün = 1: feine Haare mit Lücken, blau = Licht
shader_type spatial;
render_mode cull_disabled;

uniform vec3 mane_color : source_color = vec3(0.09, 0.063, 0.051);
// Behang an weissen Beinen ist weiss (Höhe in Metern, wie beim Fell).
uniform float socks : hint_range(0.0, 0.7) = 0.0;
uniform float dirt : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p) + 5000);
	uint mixed = cell.x * 374761393u + cell.y * 668265263u;
	mixed = (mixed ^ (mixed >> 13u)) * 1274126177u;
	return float((mixed ^ (mixed >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = fract(p);
	at = at * at * (3.0 - 2.0 * at);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), at.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), at.x), at.y);
}

void fragment() {
	float seed = floor(COLOR.r * 200.0 + 0.5);
	vec2 p = vec2(UV.x * 13.0 + seed * 23.0, UV.y * 3.0 + seed);
	float strands = noise(p) * 0.6 + noise(p * vec2(2.3, 1.6) + 17.0) * 0.4;
	float seen = 1.0 - smoothstep(0.4, 1.4, fwidth(p.x));
	float rim = smoothstep(0.55, 1.0, abs(UV.x - 0.5) * 2.0);
	float gaps = rim * 0.55 + smoothstep(0.45, 1.0, UV.y) * 0.72;
	ALPHA = COLOR.g > 0.5 ? smoothstep(-0.05, 0.05, mix(0.5, strands, max(seen, 0.35)) + 0.16 - gaps) : 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float lit = 1.0 + (strands - 0.5) * 1.1 * seen;
	vec3 hair = UV2.y < min(socks + 0.08, 0.27) && socks > 0.01 && COLOR.g > 0.5 ? vec3(0.74, 0.70, 0.64) : mane_color;
	vec3 color = hair * lit * (0.86 + 0.28 * COLOR.r) * mix(0.45, 1.12, COLOR.b);
	color = mix(color, color * vec3(1.35, 1.18, 1.0), smoothstep(0.5, 1.0, UV.y) * 0.6);     // Spitzen von der Sonne gebleicht
	ALBEDO = mix(color, vec3(0.13, 0.085, 0.05), dirt * 0.45 * noise(UV2 * 11.0));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = mix(0.62, 0.95, dirt);
	SPECULAR = 0.22;
	AO = COLOR.b;
}
