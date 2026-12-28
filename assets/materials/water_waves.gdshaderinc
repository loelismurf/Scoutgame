// Gemeinsam für die Wasserfläche (water.gdshader) und den Blick unter Wasser (underwater.gdshader).
// Die Dünung ist eine Summe weniger Sinuswellen: Höhe und Steigung lassen sich genau ausrechnen, darum passen
// Netz, Glanz und die Wasserlinie vor der Kamera immer zusammen.

#include "res://assets/materials/world_pattern.gdshaderinc"

global uniform float wetness;           // Nässe der Welt (0–1, setzt der SkyController): bei Regen unruhiger

uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
/** Hell = Mitte einer Zelle, dunkel = Zellgrenze. Daraus entstehen Lichtnetz und Schaum. */
uniform sampler2D cells : filter_linear_mipmap, repeat_enable;

const float RAIN_SWELL = 1.8;

vec3 one_wave(vec2 place, vec2 direction, float len, float height, float speed) {
	float k = TAU / len;
	vec2 course = whole_waves(direction * k);
	float phase = dot(place, course) - TIME * speed * k;
	return vec3(sin(phase) * height, cos(phase) * height * course);
}

// x = Höhe in Metern, yz = Steigung nach x und z.
vec3 swell(vec2 place) {
	vec3 sum = one_wave(place, vec2(0.80, 0.60), 9.0, 0.028, 1.30);
	sum += one_wave(place, vec2(-0.35, 0.94), 5.7, 0.018, 1.05);
	sum += one_wave(place, vec2(0.98, -0.20), 3.4, 0.011, 0.85);
	sum += one_wave(place, vec2(-0.71, -0.70), 2.1, 0.006, 0.70);
	return sum * mix(1.0, RAIN_SWELL, wetness);
}

// Kleine Wellen: zwei Muster, vom grossen Seegang verzogen, damit sich nichts sichtbar wiederholt.
vec2 ripples(vec2 place, vec2 bend) {
	vec2 warped = place + bend * 6.0;
	vec2 first = texture(ripple_normal, warped * per_meter(6.1) + vec2(0.021, 0.013) * TIME).xy;
	vec2 second = texture(ripple_normal, warped.yx * per_meter(2.7) + vec2(-0.034, 0.047) * TIME).xy;
	return first + second - 1.0;
}

// Netz aus Licht, das die Wellen auf den Grund werfen (0–1). «coarse»: so viel gröber sind die Maschen.
float caustics(vec2 place, float coarse) {
	vec2 bend = vec2(sin(place.y * whole_wave(0.9 / coarse) + TIME * 0.7), cos(place.x * whole_wave(0.8 / coarse) - TIME * 0.6)) * 0.12 * coarse;
	float a = texture(cells, (place + bend) * per_meter(3.6 * coarse) + vec2(0.018, 0.011) * TIME).r;
	float b = texture(cells, (place.yx - bend) * per_meter(2.9 * coarse) - vec2(0.013, 0.021) * TIME).r;
	return pow(1.0 - min(a, b), 5.0);
}
